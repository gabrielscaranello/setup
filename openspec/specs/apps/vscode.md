# Specification: Visual Studio Code (`scripts/apps/setup-vscode.sh`)

## Purpose

Installs Microsoft Visual Studio Code (`code`) across all supported distributions, configuring Microsoft's official upstream repositories with GPG verification on Debian, Linux Mint, LMDE, Fedora, and openSUSE, and installing `visual-studio-code-bin` from the Arch User Repository (AUR) on Arch Linux.

---

## Requirements

### Requirement: Cross-Distro Installation Strategy

The script SHALL validate the system distribution via `require_supported_distro` and install Visual Studio Code according to distribution packaging conventions:

- **Debian (`debian`), Linux Mint (`linuxmint`), LMDE (`lmde`)**: SHALL configure Microsoft's official APT repository (`add_debian_vscode_repo`), pre-seed `debconf` to avoid duplicate repository creation, and install `vscode` (`code`) via `install_packages vscode`.
- **Fedora (`fedora`)**: SHALL configure Microsoft's official DNF repository (`add_fedora_vscode_repo`) at `/etc/yum.repos.d/vscode.repo` with GPG verification and install `vscode` (`code`) via `install_packages vscode`.
- **openSUSE (`opensuse-leap`, `opensuse-tumbleweed`, `opensuse`)**: SHALL configure Microsoft's official Zypper repository (`add_opensuse_vscode_repo`) at `/etc/zypp/repos.d/vscode.repo` with GPG verification and install `vscode` (`code`) via `install_packages vscode`.
- **Arch Linux (`arch`)**: SHALL install `visual-studio-code-bin` from the AUR via `install_arch_aur_package visual-studio-code-bin`.
- **Unsupported Distros**: SHALL exit with code 1 and output an error message to `stderr`.

### Requirement: Desktop Integration

The installer SHALL refresh the system desktop database via `update-desktop-database` when available so `com.microsoft.VSCode.desktop` is immediately discoverable by desktop launchers.

---

## Scenarios

### Scenario: Running on Debian, Linux Mint, or LMDE

- **GIVEN** a Debian, Linux Mint, or LMDE system
- **WHEN** `scripts/apps/setup-vscode.sh` is executed
- **THEN** `add_debian_vscode_repo` SHALL download and dearmor Microsoft's GPG key to `/usr/share/keyrings/microsoft.gpg`
- **AND** write `/etc/apt/sources.list.d/vscode.sources` pointing to `https://packages.microsoft.com/repos/code`
- **AND** update APT index and install `code` via `install_packages vscode`

### Scenario: Running on Fedora

- **GIVEN** a Fedora system
- **WHEN** `scripts/apps/setup-vscode.sh` is executed
- **THEN** `add_fedora_vscode_repo` SHALL write `/etc/yum.repos.d/vscode.repo` with baseurl `https://packages.microsoft.com/yumrepos/vscode` and GPG key `https://packages.microsoft.com/keys/microsoft.asc`
- **AND** install `code` via `install_packages vscode`

### Scenario: Running on openSUSE

- **GIVEN** an openSUSE Leap or Tumbleweed system
- **WHEN** `scripts/apps/setup-vscode.sh` is executed
- **THEN** `add_opensuse_vscode_repo` SHALL configure `/etc/zypp/repos.d/vscode.repo`
- **AND** install `code` via `install_packages vscode`

### Scenario: Running on Arch Linux

- **GIVEN** an Arch Linux system
- **WHEN** `scripts/apps/setup-vscode.sh` is executed
- **THEN** `install_arch_aur_package visual-studio-code-bin` SHALL install Visual Studio Code from the AUR idempotently

### Scenario: Unsupported distribution

- **GIVEN** an unsupported Linux distribution
- **WHEN** `scripts/apps/setup-vscode.sh` is executed
- **THEN** it SHALL exit with code 1 and display an error message
