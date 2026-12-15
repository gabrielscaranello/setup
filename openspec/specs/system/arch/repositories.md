# Specification: Arch Linux Repositories Configuration (`scripts/system/arch/_repositories.sh`)

## Purpose

Provides repository helper utilities for Arch Linux, including idempotent enablement of the official `[multilib]` repository in `/etc/pacman.conf` and database synchronization.

---

## Requirements

### Requirement: Idempotent Multilib Repository Configuration

The function `add_arch_multilib_repo` SHALL ensure that the `[multilib]` section is active and uncommented in the Pacman configuration file (`/etc/pacman.conf` or `$PACMAN_CONF`).

#### Scenario: Pacman configuration file missing

- **GIVEN** the pacman configuration file does not exist
- **WHEN** `add_arch_multilib_repo` is called
- **THEN** it SHALL return 0 gracefully without errors

#### Scenario: Multilib already enabled

- **GIVEN** `/etc/pacman.conf` already contains an active `^[multilib]` section
- **WHEN** `add_arch_multilib_repo` is called
- **THEN** it SHALL skip configuration and return 0

#### Scenario: Multilib section commented out

- **GIVEN** `/etc/pacman.conf` contains a commented `#[multilib]` section
- **WHEN** `add_arch_multilib_repo` is called
- **THEN** it SHALL uncomment the `[multilib]` header and the immediate `Include` directive
- **AND** it SHALL synchronize the pacman package database together with a full upgrade via `sudo pacman -Syu --noconfirm` (partial upgrades are never performed)

#### Scenario: Multilib section completely missing

- **GIVEN** `/etc/pacman.conf` has no `[multilib]` section
- **WHEN** `add_arch_multilib_repo` is called
- **THEN** it SHALL append the `[multilib]` block with `Include = /etc/pacman.d/mirrorlist`
- **AND** it SHALL synchronize the pacman package database together with a full upgrade via `sudo pacman -Syu --noconfirm` (partial upgrades are never performed)

### Requirement: Idempotent AUR Package Installation

The function `install_arch_aur_package` SHALL install packages from the Arch User Repository (AUR) idempotently on Arch Linux.

#### Scenario: Package already installed

- **GIVEN** the target package is already installed according to `pacman -Q <pkg>`
- **WHEN** `install_arch_aur_package <pkg>` is called
- **THEN** it SHALL skip installation and return 0

#### Scenario: AUR helper available (`yay` or `paru`)

- **GIVEN** `yay` or `paru` is installed in `PATH` and the target package is not installed
- **WHEN** `install_arch_aur_package <pkg>` is called
- **THEN** it SHALL install `<pkg>` using `yay -S --needed --noconfirm <pkg>` or `paru -S --needed --noconfirm <pkg>`

#### Scenario: Building from AUR via `makepkg` without an AUR helper

- **GIVEN** neither `yay` nor `paru` is installed and the current user is non-root
- **WHEN** `install_arch_aur_package <pkg>` is called
- **THEN** it SHALL ensure `build-tools` (`base-devel`) and `git` are installed
- **AND** it SHALL clone `https://aur.archlinux.org/<pkg>.git` into a temporary directory, execute `makepkg -si --noconfirm`, and clean up the temporary directory

#### Scenario: Running as root without an AUR helper

- **GIVEN** neither `yay` nor `paru` is installed and the current user is root (`id -u` equals `0`)
- **WHEN** `install_arch_aur_package <pkg>` is called
- **THEN** it SHALL output an error message to `stderr` and return 1
