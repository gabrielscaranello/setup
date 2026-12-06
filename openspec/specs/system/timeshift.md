# Specification: Timeshift Snapshot Provisioning & Boot Integration (`scripts/system/setup-timeshift.sh`)

## Purpose

Installs and configures desktop backup snapshots and bootloader integration. On Debian, Fedora, and Arch Linux, configures Timeshift with dynamic template rendering based on filesystem type (Btrfs vs. RSYNC), `grub-btrfs` / `grub-btrfsd` bootloader integration on Btrfs, and cron scheduler enablement. On openSUSE, leverages the native distribution snapshot tooling via Snapper (`snapper`, `snapper-zypp-plugin`, `grub2-snapper-plugin`), systemd timers, and GRUB snapshot boot integration.

---

## Requirements

### Requirement: Snapshot Package Installation

The script SHALL install snapshot management packages appropriate for the active distribution:

- On Debian, Fedora, and Arch Linux: SHALL install `timeshift` and `xhost` via `install_packages timeshift xhost`.
- On openSUSE (`opensuse`): SHALL install native snapshot tooling `snapper`, `snapper-zypp-plugin`, `grub2-snapper-plugin`, and `btrfs-progs` via `install_packages`.

#### Scenario: Installing package on Debian, Fedora, or Arch

- **GIVEN** a supported distribution running Debian, Fedora, or Arch Linux
- **WHEN** snapshot package installation executes
- **THEN** `timeshift` and `xhost` packages SHALL be installed

#### Scenario: Installing package on openSUSE

- **GIVEN** an openSUSE distribution (`is_distro opensuse`)
- **WHEN** snapshot package installation executes
- **THEN** `snapper`, `snapper-zypp-plugin`, `grub2-snapper-plugin`, and `btrfs-progs` packages SHALL be installed

---

### Requirement: Dynamic Template Rendering & Deployment

The script SHALL inspect the root partition (`/`) filesystem type using `get_root_filesystem` and write the rendered configuration to `/etc/timeshift/timeshift.json`:

- **Btrfs root filesystem**: SHALL deploy `config/timeshift-btrfs.json`.
- **Non-Btrfs (ext4/etc) root filesystem**: SHALL inspect `~/.config/user-dirs.dirs` for `XDG_DOCUMENTS_DIR` (defaulting to `Documents` if unset) and render `config/timeshift-rsync.json` by replacing `:home:` with `$HOME` and `:documents_dir:` with the resolved documents directory name.
- **RSYNC Exclusions**: When rendering `config/timeshift-rsync.json`, the exclude rules SHALL precede hidden home directory inclusions (`+ :home:/.**`) and ignore GNOME Boxes virtual machine image directories for both native (`:home:/.local/share/gnome-boxes/images/***`) and Flatpak (`:home:/.var/app/org.gnome.Boxes/data/gnome-boxes/images/***`) installations.
- **Backup Device Preservation**: If `/etc/timeshift/timeshift.json` already exists and has a configured `backup_device_uuid` and `parent_device_uuid`, deployment SHALL preserve these device identifiers while updating the rest of the configuration.

#### Scenario: Deploying configuration on Btrfs

- **GIVEN** root partition formatted with Btrfs
- **WHEN** configuration deployment executes
- **THEN** `/etc/timeshift/timeshift.json` SHALL match `config/timeshift-btrfs.json`

#### Scenario: Deploying configuration on ext4

- **GIVEN** root partition formatted with ext4 and user documents directory resolved
- **WHEN** configuration deployment executes
- **THEN** `/etc/timeshift/timeshift.json` SHALL contain RSYNC snapshot settings with the user's home path substituted
- **AND** exclude `$HOME/.local/share/gnome-boxes/images/***` and `$HOME/.var/app/org.gnome.Boxes/data/gnome-boxes/images/***` before hidden home directory inclusions
- **AND** preserve existing backup device UUID if previously configured

---

### Requirement: `grub-btrfs` Installation & Bootloader Integration (Btrfs Only)

When the root filesystem is `btrfs`, the script SHALL configure GRUB bootloader snapshot integration based on `get_distro_id`:

- **Dependencies**: SHALL install `btrfs-progs`, `gawk`, and `inotify-tools`.
- **Arch Linux (`arch`)**: SHALL install `grub-btrfs` directly via package manager (`install_packages`).
- **Fedora (`fedora`) & Debian (`debian`)**: SHALL clone `https://github.com/Antynea/grub-btrfs.git` to `/tmp/grub-btrfs`, configure Fedora-specific GRUB paths (`GRUB_BTRFS_MKCONFIG=/sbin/grub2-mkconfig`, `GRUB_BTRFS_GRUB_DIRNAME="/boot/grub2"`, `GRUB_BTRFS_SCRIPT_CHECK=grub2-script-check`) when running on `fedora`, run `make install`, clean up `/tmp/grub-btrfs`, and execute `systemctl daemon-reload`.

#### Scenario: Running on Btrfs on Arch Linux

- **GIVEN** Arch Linux with Btrfs root (`get_distro_id` returns `arch`)
- **WHEN** boot integration executes
- **THEN** `grub-btrfs` package is installed from repository

#### Scenario: Running on Btrfs on Fedora or Debian

- **GIVEN** Fedora or Debian with Btrfs root (`get_distro_id` returns `fedora` or `debian`)
- **WHEN** boot integration executes
- **THEN** `grub-btrfs` is built and installed from upstream Git repository with paths tailored to the active distribution

#### Scenario: Running on non-Btrfs (ext4) filesystem

- **GIVEN** non-Btrfs root filesystem
- **WHEN** boot integration executes
- **THEN** `grub-btrfs` installation and daemon setup SHALL be completely bypassed

---

### Requirement: `grub-btrfsd` Service Configuration & GRUB Menu Regeneration

When on a Btrfs filesystem with systemd:

- **Service Patch**: SHALL locate `grub-btrfsd.service` via `systemctl show -p FragmentPath grub-btrfsd.service` and patch `ExecStart` to `/usr/bin/grub-btrfsd --syslog --timeshift-auto`.
- **Service Enablement**: SHALL reload systemd daemon and enable/start `grub-btrfsd.service` (`systemctl enable --now grub-btrfsd.service`).
- **GRUB Menu Update**: If `/etc/grub.d/41_snapshots-btrfs` is executable, it SHALL execute it and regenerate GRUB configuration using the first available tool: `grub2-mkconfig -o /boot/grub2/grub.cfg`, `grub-mkconfig -o /boot/grub/grub.cfg`, or `update-grub`.

#### Scenario: Enabling daemon and updating GRUB

- **GIVEN** `grub-btrfsd.service` exists on a Btrfs system
- **WHEN** service setup executes
- **THEN** service file has `--syslog --timeshift-auto` flags and service is enabled and started
- **AND** GRUB snapshot menu is regenerated

---

### Requirement: Initial Baseline Snapshot

The script SHALL create an initial baseline snapshot if `timeshift` binary is present: `sudo timeshift --create --comments "Initial setup snapshot" --tags D --scripted`.

#### Scenario: Creating baseline snapshot

- **GIVEN** Timeshift configuration deployed
- **WHEN** setup finishes
- **THEN** an initial on-demand daily snapshot is created non-interactively

---

### Requirement: Cron Scheduler Service Enablement

The script SHALL enable the system cron daemon (`cron.service` on Debian, `crond.service` on Fedora, `cronie.service` on Arch Linux) via `_enable_cron_service` when `systemctl` is available, ensuring automated scheduled snapshot jobs execute as expected.

#### Scenario: Enabling cron service for Timeshift

- **GIVEN** system running systemd on Debian, Fedora, or Arch Linux
- **WHEN** `_enable_cron_service` executes
- **THEN** `cron.service` (Debian), `crond.service` (Fedora), or `cronie.service` (Arch Linux) SHALL be enabled

---

### Requirement: openSUSE Native Snapper Configuration & Bootloader Integration

When running on openSUSE (`is_distro opensuse`):

- **Configuration**: If the root filesystem is `btrfs` and the root snapper config does not exist, the script SHALL create it via `sudo snapper --no-dbus create-config /`.
- **Systemd Timers**: When `systemctl` is available, the script SHALL enable and start `snapper-timeline.timer`, `snapper-cleanup.timer`, and `snapper-boot.timer`.
- **GRUB Integration**: When on `btrfs` and `/etc/default/grub` exists, the script SHALL configure `SUSE_BTRFS_SNAPSHOT_BOOTING="true"` in `/etc/default/grub` and regenerate GRUB configuration if `grub2-mkconfig` is available.
- **Initial Snapshot**: If `snapper` is available and a `root` config exists, the script SHALL create a baseline single snapshot via `sudo snapper --no-dbus create --type single --description "Initial setup snapshot" --cleanup-algorithm number`.

#### Scenario: Configuring Snapper on openSUSE with Btrfs

- **GIVEN** openSUSE with Btrfs root filesystem
- **WHEN** Snapper configuration executes
- **THEN** root config is created if missing, systemd timers are enabled, GRUB snapshot booting is configured, and an initial baseline snapshot is created

#### Scenario: Configuring Snapper on openSUSE non-Btrfs / container

- **GIVEN** openSUSE on non-Btrfs or container environment
- **WHEN** Snapper configuration executes
- **THEN** package installation and timer enablement succeed gracefully without failure
