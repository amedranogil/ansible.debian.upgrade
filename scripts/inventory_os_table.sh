#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <inventory.yml|inventory.ini>" >&2
  exit 1
fi

inventory_file="$1"

if [[ ! -f "$inventory_file" ]]; then
  echo "Inventory file not found: $inventory_file" >&2
  exit 1
fi

for cmd in ansible jq mktemp; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing required command: $cmd" >&2
    exit 1
  fi
done

facts_dir="$(mktemp -d)"
trap 'rm -rf "$facts_dir"' EXIT

ansible -i "$inventory_file" all \
  -m ansible.builtin.setup \
  -a 'gather_subset=min filter=ansible_distribution*' \
  --tree "$facts_dir" \
  >/dev/null

{
  printf "HOST\tDISTRO\tVERSION\tMAJOR\tCODENAME\n"

  shopt -s nullglob
  for f in "$facts_dir"/*; do
    jq -r --arg host "$(basename "$f")" '
      [
        $host,
        (.ansible_facts.ansible_distribution // "unknown"),
        (.ansible_facts.ansible_distribution_version // "unknown"),
        (.ansible_facts.ansible_distribution_major_version // "unknown"),
        (.ansible_facts.ansible_distribution_release // "unknown")
      ] | @tsv
    ' "$f"
  done
} | column -t -s $'\t'
