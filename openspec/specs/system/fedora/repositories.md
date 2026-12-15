# Specification: Fedora Repositories Configuration (`scripts/system/fedora/_repositories.sh`)

## Purpose

Provides helper functions to idempotently configure third-party upstream repositories on Fedora (such as Docker CE, Visual Studio Code, RPM Fusion, and Google Chrome).

---

## Requirements

### Requirement: Idempotent Docker CE DNF Repository Configuration

The function `add_fedora_docker_repo` SHALL configure the official Docker CE repository via DNF config-manager if `docker-ce.repo` does not exist in `/etc/yum.repos.d/` or `/usr/share/dnf5/repos.d/`.

#### Scenario: Docker CE repository already configured

- **GIVEN** `docker-ce.repo` exists in `/etc/yum.repos.d/` or `/usr/share/dnf5/repos.d/`
- **WHEN** `add_fedora_docker_repo` is called
- **THEN** it SHALL skip repository creation and return 0

#### Scenario: Adding Docker CE repository

- **GIVEN** `docker-ce.repo` does not exist in `/etc/yum.repos.d/` or `/usr/share/dnf5/repos.d/`
- **WHEN** `add_fedora_docker_repo` is called
- **THEN** it SHALL execute `sudo dnf config-manager addrepo --from-repofile https://download.docker.com/linux/fedora/docker-ce.repo`

### Requirement: Idempotent Visual Studio Code DNF Repository Configuration

The function `add_fedora_vscode_repo` SHALL configure Microsoft's official Visual Studio Code repository at `/etc/yum.repos.d/vscode.repo` if `vscode.repo` is not present in `/etc/yum.repos.d/` or `/usr/share/dnf5/repos.d/`.

#### Scenario: Visual Studio Code repository already configured

- **GIVEN** `vscode.repo` exists in `/etc/yum.repos.d/` or `/usr/share/dnf5/repos.d/`
- **WHEN** `add_fedora_vscode_repo` is called
- **THEN** it SHALL skip repository creation and return 0

#### Scenario: Adding Visual Studio Code repository

- **GIVEN** `vscode.repo` does not exist in `/etc/yum.repos.d/` or `/usr/share/dnf5/repos.d/`
- **WHEN** `add_fedora_vscode_repo` is called
- **THEN** it SHALL import Microsoft's signing key and write `/etc/yum.repos.d/vscode.repo` with GPG verification enabled

### Requirement: Idempotent RPM Fusion Repositories Configuration

The function `add_fedora_rpmfusion_repo` SHALL configure RPM Fusion free and non-free repositories if `rpmfusion-free.repo` and `rpmfusion-nonfree.repo` are not present in either `/usr/share/dnf5/repos.d/` (Fedora 45+ relocated RPM repo configs) or `/etc/yum.repos.d/` (Fedora <= 44).

#### Scenario: RPM Fusion repositories already configured

- **GIVEN** `rpmfusion-free.repo` and `rpmfusion-nonfree.repo` exist in `/usr/share/dnf5/repos.d/` or `/etc/yum.repos.d/`
- **WHEN** `add_fedora_rpmfusion_repo` is called
- **THEN** it SHALL skip repository installation and return 0

#### Scenario: Adding RPM Fusion repositories

- **GIVEN** RPM Fusion repositories are not yet configured
- **WHEN** `add_fedora_rpmfusion_repo` is called
- **THEN** it SHALL install RPM Fusion free and nonfree release packages for current Fedora version via DNF

### Requirement: Idempotent Google Chrome DNF Repository Configuration

The function `add_fedora_chrome_repo` SHALL configure an enabled official Google Chrome DNF repository at `/etc/yum.repos.d/google-chrome.repo` if an enabled `google-chrome.repo` is not already present in `/etc/yum.repos.d/` or `/usr/share/dnf5/repos.d/`.

#### Scenario: Google Chrome repository already enabled

- **GIVEN** `google-chrome.repo` exists in `/etc/yum.repos.d/` or `/usr/share/dnf5/repos.d/` with `enabled=1`
- **WHEN** `add_fedora_chrome_repo` is called
- **THEN** it SHALL skip repository creation and return 0

#### Scenario: Adding or enabling Google Chrome repository

- **GIVEN** `google-chrome.repo` is missing or disabled (`enabled=0`)
- **WHEN** `add_fedora_chrome_repo` is called
- **THEN** it SHALL write `/etc/yum.repos.d/google-chrome.repo` pointing to `https://dl.google.com/linux/chrome/rpm/stable/x86_64` with `enabled=1` and GPG verification enabled
