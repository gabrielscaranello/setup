# Specification: Debian Repositories Configuration (`scripts/system/debian/_repositories.sh`)

## Purpose

Provides helper functions to detect Debian version codenames and idempotently configure official Debian Backports and third-party upstream repositories (such as Mozilla, Google Chrome, and Visual Studio Code).

---

## Requirements

### Requirement: Codename Detection

The helper SHALL resolve the Debian release codename from `/etc/os-release` (`DEBIAN_CODENAME` or `VERSION_CODENAME`) or `lsb_release`, defaulting to `trixie` if undetected.

### Requirement: Idempotent Backports Configuration

The function `add_debian_backports_repo` SHALL check `/etc/apt/sources.list` and `/etc/apt/sources.list.d/` for existing backports configurations before creating `/etc/apt/sources.list.d/backports.list`.

#### Scenario: Debian testing or unstable release

- **GIVEN** Debian codename is `forky`, `testing`, `sid`, or `unstable`
- **WHEN** `add_debian_backports_repo` is called
- **THEN** it SHALL skip backports repository configuration and return 0

#### Scenario: Backports already present

- **GIVEN** APT sources already contain `<codename>-backports`
- **WHEN** `add_debian_backports_repo` is called
- **THEN** it SHALL skip repository creation and return 0

#### Scenario: Adding Backports on stable release

- **GIVEN** a Debian stable release (e.g. `trixie`, `bookworm`) with no backports repository configured
- **WHEN** `add_debian_backports_repo` is called
- **THEN** `/etc/apt/sources.list.d/backports.list` SHALL be written with `main contrib non-free non-free-firmware` components
- **AND** `sudo apt update -qq` SHALL be executed

### Requirement: Idempotent Visual Studio Code APT Repository Configuration

The function `add_debian_vscode_repo` SHALL configure Microsoft's official Visual Studio Code APT repository deb822 source and GPG keyring on Debian, Linux Mint, and LMDE if not already present.

#### Scenario: Visual Studio Code repository already configured

- **GIVEN** `/etc/apt/sources.list.d/vscode.sources` and `/usr/share/keyrings/microsoft.gpg` exist
- **WHEN** `add_debian_vscode_repo` is called
- **THEN** it SHALL output a skip message and return 0 without repeating downloads

#### Scenario: Adding Visual Studio Code repository

- **GIVEN** Visual Studio Code repository is not yet configured
- **WHEN** `add_debian_vscode_repo` is called
- **THEN** it SHALL download the GPG key from `https://packages.microsoft.com/keys/microsoft.asc` and dearmor to `/usr/share/keyrings/microsoft.gpg`
- **AND** write `/etc/apt/sources.list.d/vscode.sources`
- **AND** remove any legacy `/etc/apt/sources.list.d/vscode.list` and pre-seed `code code/add-microsoft-repo boolean false` when `debconf-set-selections` is available
- **AND** execute `sudo apt update -qq`

### Requirement: Idempotent Mozilla APT Repository Configuration

The function `add_debian_mozilla_repo` SHALL configure the official Mozilla APT repository deb822 source, GPG keyring, and pinning priority 1000 if not already present.

#### Scenario: Mozilla repository already configured

- **GIVEN** `/etc/apt/sources.list.d/mozilla.sources` and `/etc/apt/keyrings/packages.mozilla.org.asc` exist
- **WHEN** `add_debian_mozilla_repo` is called
- **THEN** it SHALL output a skip message and return 0 without repeating configuration

#### Scenario: Adding Mozilla repository

- **GIVEN** Mozilla repository is not yet configured
- **WHEN** `add_debian_mozilla_repo` is called
- **THEN** it SHALL download the signing key to `/etc/apt/keyrings/packages.mozilla.org.asc`
- **AND** write `/etc/apt/sources.list.d/mozilla.sources`
- **AND** write APT pinning configuration to `/etc/apt/preferences.d/mozilla`
- **AND** execute `sudo apt update -qq`

### Requirement: Idempotent Google Chrome APT Repository Configuration

The function `add_debian_chrome_repo` SHALL configure the official Google Chrome APT repository deb822 source and GPG keyring on Debian, Linux Mint, and LMDE if not already present.

#### Scenario: Google Chrome repository already configured

- **GIVEN** `/etc/apt/sources.list.d/google-chrome.sources` and `/usr/share/keyrings/google-chrome.gpg` exist
- **WHEN** `add_debian_chrome_repo` is called
- **THEN** it SHALL output a skip message and return 0 without repeating downloads

#### Scenario: Adding Google Chrome repository

- **GIVEN** Google Chrome repository is not yet configured
- **WHEN** `add_debian_chrome_repo` is called
- **THEN** it SHALL download the GPG key from `https://dl.google.com/linux/linux_signing_key.pub` and dearmor to `/usr/share/keyrings/google-chrome.gpg`
- **AND** write `/etc/apt/sources.list.d/google-chrome.sources` pointing to `https://dl.google.com/linux/chrome/deb/`
- **AND** remove any legacy `/etc/apt/sources.list.d/google-chrome.list` to prevent APT `Signed-By` conflicts
- **AND** write `/etc/default/google-chrome` with `repo_add_once="false"` so package postinst does not create duplicate repository files
- **AND** execute `sudo apt update -qq`
