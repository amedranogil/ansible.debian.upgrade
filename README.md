# Debian and Ubuntu Single-Step Upgrade (Ansible)

This repository contains Ansible roles and playbooks to perform **single-step major upgrades** for Debian and Ubuntu hosts.

## What It Does

- Auto-detects current distribution major version from Ansible facts.
- Enforces single-step upgrades only:
  - Debian: `N -> N+1`
  - Ubuntu (LTS cadence): `N -> N+2` (for example `20 -> 22`)
- Supports max-version guards:
  - `debian_upgrade_max_version`
  - `ubuntu_upgrade_max_version`
  - If host version is already at or above the configured value, host is skipped.
- Updates apt sources from current codename to target codename.
- Runs the upgrade sequence:
  1. `apt update`
  2. `apt upgrade`
  3. `apt full-upgrade`
  4. Switch apt sources to next codename
  5. `apt update`
  6. `apt upgrade --without-new-pkgs`
  7. `apt full-upgrade`
  8. `apt autoremove`
- Temporarily disables third-party repositories in `/etc/apt/sources.list.d` during the upgrade and restores them afterward.
- Reboots host after successful upgrade.

## Structure

- `playbooks/debian_upgrade.yml`: Debian playbook entrypoint.
- `playbooks/ubuntu_upgrade.yml`: Ubuntu playbook entrypoint.
- `roles/debian_upgrade/defaults/main.yml`: Debian variables, guards, release map.
- `roles/ubuntu_upgrade/defaults/main.yml`: Ubuntu variables, guards, release map.
- `roles/*_upgrade/tasks/*.yml`: workflow steps.

## Usage

1. Update `inventory/hosts` with your targets.
2. Optionally override variables (for example via inventory/group vars or `-e`).
3. Run for Debian targets:

```bash
ansible-playbook playbooks/debian_upgrade.yml
```

Run for Ubuntu targets:

```bash
ansible-playbook playbooks/ubuntu_upgrade.yml
```

## Planning Utility: Inventory OS Table

Use this utility to quickly list all hosts and detected OS release details from an inventory file:

```bash
./scripts/inventory_os_table.sh inventory/hosts
```

It uses `ansible` facts plus `jq` and prints a table with:
- host
- distro
- version
- major version
- codename

This is useful as a pre-upgrade planning and post-upgrade verification snapshot.

## Key Variables

- Debian role:
  - `debian_upgrade_max_version` (default: `13`)
  - `debian_upgrade_min_supported_version` (default: `10`)
  - `debian_upgrade_always_reboot` (default: `true`)
  - `debian_upgrade_disable_third_party_repos` (default: `true`)
  - `debian_upgrade_backup_sources` (default: `true`)

- Ubuntu role:
  - `ubuntu_upgrade_max_version` (default: `26`)
  - `ubuntu_upgrade_min_supported_version` (default: `20`)
  - `ubuntu_upgrade_always_reboot` (default: `true`)
  - `ubuntu_upgrade_disable_third_party_repos` (default: `true`)
  - `ubuntu_upgrade_backup_sources` (default: `true`)

## Release Map Maintenance

Debian codename/version mapping is kept in:
- `roles/debian_upgrade/defaults/main.yml`

Ubuntu codename/version mapping is kept in:
- `roles/ubuntu_upgrade/defaults/main.yml`

To support future Debian releases, update:
- `debian_upgrade_version_to_codename`
- `debian_upgrade_next_version`

To support future Ubuntu releases, update:
- `ubuntu_upgrade_version_to_codename`
- `ubuntu_upgrade_next_version`

This role intentionally avoids runtime internet lookups for release metadata to keep behavior deterministic.

## Important Notes

- Plan maintenance windows and keep backups/snapshots before running major upgrades.
- Do not skip major versions with this role.
- Test first on disposable or non-production hosts.
