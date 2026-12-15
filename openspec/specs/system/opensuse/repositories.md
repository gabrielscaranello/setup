# Specification: openSUSE Repositories Configuration (`scripts/system/opensuse/_repositories.sh`)

## Purpose

Provides helper functions to idempotently configure repositories on openSUSE (such as Packman Essentials, Non-OSS, Visual Studio Code, and Google Chrome).

---

## Requirements

### Requirement: openSUSE Version Resolution

The function `get_opensuse_version` SHALL resolve the openSUSE version string from `/etc/os-release` (defaulting to `16.0` on Leap or `tumbleweed`).

#### Scenario: Resolving openSUSE Leap version

- **GIVEN** `/etc/os-release` contains `VERSION_ID="16.0"`
- **WHEN** `get_opensuse_version` is called
- **THEN** it SHALL return `16.0`

#### Scenario: Resolving openSUSE Tumbleweed

- **GIVEN** `/etc/os-release` contains `ID="opensuse-tumbleweed"`
- **WHEN** `get_opensuse_version` is called
- **THEN** it SHALL return `tumbleweed`

---

### Requirement: Idempotent Packman Essentials Repository Configuration

The function `add_opensuse_packman_repo` SHALL configure the Packman Essentials repository with priority 90 if not already configured.

#### Scenario: Packman repository already configured

- **GIVEN** `packman-essentials` repository exists in zypper
- **WHEN** `add_opensuse_packman_repo` is called
- **THEN** it SHALL skip repository creation and return 0

#### Scenario: Adding Packman repository

- **GIVEN** `packman-essentials` repository does not exist in zypper
- **WHEN** `add_opensuse_packman_repo` is called
- **THEN** it SHALL add the Packman Essentials repository with priority 90 and autorefresh enabled

---

### Requirement: Idempotent Non-OSS Repository Configuration

The function `add_opensuse_nonfree_repo` SHALL enable the Non-OSS repository if it is currently disabled.

#### Scenario: Non-OSS repository already enabled

- **GIVEN** `repo-non-oss` (or `openSUSE:repo-non-oss`) is enabled
- **WHEN** `add_opensuse_nonfree_repo` is called
- **THEN** it SHALL return 0 without error

#### Scenario: Enabling Non-OSS repository

- **GIVEN** `openSUSE:repo-non-oss` exists and is disabled
- **WHEN** `add_opensuse_nonfree_repo` is called
- **THEN** it SHALL enable the repository via `zypper mr -e`

---

### Requirement: Idempotent Visual Studio Code Zypper Repository Configuration

The function `add_opensuse_vscode_repo` SHALL configure Microsoft's official Visual Studio Code zypper repository at `/etc/zypp/repos.d/vscode.repo` if not present.

#### Scenario: Visual Studio Code repository already configured

- **GIVEN** `/etc/zypp/repos.d/vscode.repo` exists or repo alias `vscode` / `code` is present
- **WHEN** `add_opensuse_vscode_repo` is called
- **THEN** it SHALL skip repository creation and return 0

#### Scenario: Adding Visual Studio Code repository

- **GIVEN** Visual Studio Code repository is not present
- **WHEN** `add_opensuse_vscode_repo` is called
- **THEN** it SHALL import Microsoft's GPG key and add the repository via `zypper addrepo`

---

### Requirement: Idempotent NVIDIA Repository Configuration

The function `add_opensuse_nvidia_repo` SHALL configure the official NVIDIA repository for openSUSE Leap, while skipping external driver repositories on openSUSE Tumbleweed (as Tumbleweed relies on native upstream kernel graphics stack).

#### Scenario: NVIDIA repository on openSUSE Tumbleweed

- **GIVEN** openSUSE Tumbleweed distribution (`get_opensuse_version` returns `tumbleweed`)
- **WHEN** `add_opensuse_nvidia_repo` is called
- **THEN** it SHALL output an informative message and return 0 without adding external proprietary repositories

#### Scenario: NVIDIA repository on openSUSE Leap

- **GIVEN** openSUSE Leap distribution
- **WHEN** `add_opensuse_nvidia_repo` is called
- **THEN** it SHALL install `openSUSE-repos-Leap-NVIDIA` or add `https://download.nvidia.com/opensuse/leap/${version}` and refresh repositories

---

### Requirement: Idempotent Mozilla Repository Configuration

The function `add_opensuse_mozilla_repo` SHALL configure the official openSUSE Mozilla OBS repository with priority 90 if not already present.

#### Scenario: Mozilla repository already configured

- **GIVEN** `/etc/zypp/repos.d/mozilla.repo` exists or repo alias `mozilla` is present
- **WHEN** `add_opensuse_mozilla_repo` is called
- **THEN** it SHALL skip repository creation and return 0

#### Scenario: Adding Mozilla repository on openSUSE Leap

- **GIVEN** openSUSE Leap distribution
- **WHEN** `add_opensuse_mozilla_repo` is called
- **THEN** it SHALL add `https://download.opensuse.org/repositories/mozilla/16.0/mozilla.repo` with priority 90, enable autorefresh, and auto-import GPG keys

---

### Requirement: Idempotent Google Chrome Zypper Repository Configuration

The function `add_opensuse_chrome_repo` SHALL configure the official Google Chrome zypper repository at `/etc/zypp/repos.d/google-chrome.repo` if not present.

#### Scenario: Google Chrome repository already configured

- **GIVEN** `/etc/zypp/repos.d/google-chrome.repo` exists or repo alias `google-chrome` is present
- **WHEN** `add_opensuse_chrome_repo` is called
- **THEN** it SHALL skip repository creation and return 0

#### Scenario: Adding Google Chrome repository

- **GIVEN** Google Chrome repository is not present
- **WHEN** `add_opensuse_chrome_repo` is called
- **THEN** it SHALL import Google's RPM signing key, add `https://dl.google.com/linux/chrome/rpm/stable/x86_64` as `google-chrome` via `zypper addrepo`, and refresh the repository
