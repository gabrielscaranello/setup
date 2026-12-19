# 🤖 AI Agent Guidelines & Context — Desktop Setup

This file is the authoritative source of truth for AI assistants, coding agents, and maintainers regarding operational rules, AI constraints, and mandatory synchronization policies.

For script conventions, repository layout, developer contribution guides, and integration test specifications, refer directly to:
👉 **[CONTRIBUTING.md](CONTRIBUTING.md)**

---

## 📌 Project Overview

This repository provides automated, modular, and idempotent bash setup scripts for configuring a Linux desktop development environment across supported distributions:

- **Debian 13 (Trixie)** (`apt`)
- **Linux Mint 27 (Adrien)** (`apt`)
- **LMDE 7 (Gigi)** (`apt`)
- **Fedora 45** (`dnf`)
- **Arch Linux** (`pacman` / Rolling release)
- **openSUSE Leap & Tumbleweed** (`zypper`)

---

## 📐 Architecture, Conventions & Coding Standards

### 1. Modern Tooling & Package Management

- Use `apt` (never legacy `apt-get`) on Debian.
- Always use `install_packages <generic_pkg>` (and related helpers in `scripts/utils/_packages.sh`) to automatically resolve distribution package differences via `packages.conf`.

### 2. Common Reusable Utilities (`scripts/_utils.sh` & `scripts/utils/*.sh`)

Common operations must reuse helper functions from `scripts/_utils.sh` (which sources `scripts/utils/_packages.sh`, `_system.sh`, `_desktop.sh`, `_download.sh`, and `_terminal.sh`):

- `install_packages <generic_pkg>...`: Resolves packages across distributions via `packages.conf` and installs them idempotently.
- `install_packages_from_repo <repo> <native_pkg>...`: Installs native packages targeting a specific repository suite (`apt -t` on Debian or `zypper --from` on openSUSE).
- `swap_packages <old_pkg> <new_pkg>`: Replaces a conflicting package atomically (`dnf swap --allowerasing` on Fedora with fallback install).
- `remove_packages <pkg>...`: Removes installed packages idempotently across distributions.
- `upgrade_system`: Refreshes repository metadata and upgrades installed system packages across distributions.
- `lock_packages <pkg>...`: Locks/holds packages to prevent unintended upgrades on openSUSE (`zypper addlock`; no-op elsewhere).
- `is_package_installed <pkg>`: Checks whether a native package is installed across package managers.
- `get_distro_id`: Returns current distribution identifier (`debian`, `linuxmint`, `lmde`, `fedora`, `arch`, `opensuse`, or `unknown`).
- `require_supported_distro`: Validates that current system is supported (`debian`, `linuxmint`, `lmde`, `fedora`, `arch`, `opensuse`) and prints distro ID; exits 1 otherwise.
- `is_distro <distro>`: Checks whether current system matches target distribution.
- `is_wsl`: Detects whether the current system is running inside Windows Subsystem for Linux (WSL).
- `get_desktop_environment`: Returns current desktop environment (`gnome`, `plasma`, `cinnamon`, or `unknown`).
- `save_desktop_environment <de>`: Persists target desktop environment choice to `~/.config/setup/desktop-environment`.
- `prompt_desktop_environment [prompt] [default]`: Interactively prompts user for desktop environment selection in headless/terminal sessions.
- `ensure_desktop_environment [prompt]`: Resolves, prompts when necessary, and persists desktop environment selection.
- `resolve_desktop_app <candidates...>`: Inspects standard XDG and Flatpak directories to resolve the first matching `.desktop` entry.
- `get_root_filesystem`: Returns root partition filesystem type (`btrfs`, `ext4`, etc.).
- `get_repo_root`: Resolves absolute path to root of setup repository.
- `write_ini_key <file> <section> <key> <val>`: Updates or creates a key=value pair inside a given section in an INI or desktop file.
- `get_shell_profile`: Returns user profile path (`~/.zshrc`, `~/.bashrc`, or `~/.profile`).
- `get_os_release_field <KEY>`: Reads a field from os-release (honors `OS_RELEASE_PATH`, falls back to `/usr/lib/os-release`).
- `update_grub_config`: Regenerates the GRUB configuration with `grub2-mkconfig`, `grub-mkconfig` or `update-grub`, whichever is available.
- `get_gpu_vendor`: Returns detected physical GPU vendor (`nvidia`, `amd`, `intel`, or `unknown`).
- `enable_cron_service [service_name]`: Enables and starts the distribution cron service (`cron` on Debian/Mint/LMDE/openSUSE, `crond` on Fedora, `cronie` on Arch).
- `ensure_xdg_terminal_exec`: Deploys `xdg-terminal-exec`, symlinks `x-terminal-emulator` / `gnome-terminal`, and configures environment PATH.
- `install_flatpak_app <app_id> [app_name]`: Idempotently configures Flatpak and installs Flathub applications.
- `download_file <url> <dest>`: Downloads file with transparent `curl` / `wget` fallback.
- `fetch_url <url>`: Fetches remote content directly with `curl` / `wget` fallback (never fails; returns empty output on error).
- `fetch_url_required <url>`: Like `fetch_url`, but prints an error and returns non-zero on empty/failed downloads. Use it when content feeds a pipe (GPG keys, installer scripts).
- `fetch_github_latest_version <owner/repo>`: Resolves latest release tag from GitHub with resilient fallback against API rate limits.
- `is_version_up_to_date <local_ver> <remote_ver>`: Compares local and remote version strings idempotently.
- `install_github_binary <name> <repo> <version> <file_name> <bin_name>`: Downloads, extracts, and installs a GitHub tarball binary to `/usr/local/bin`.

### 3. Distribution-Specific Repository & Hardware Utilities

Third-party repository configurations and hardware primitives must reside in their respective helper modules:

- **Shared GPU Utilities (`scripts/system/_gpu_utils.sh`)**:
  - `has_nvidia_gpu`, `has_amd_gpu`, `has_intel_gpu`, `has_hybrid_gpu`: Resilient hardware detection via `lspci`.
  - `configure_gpu_repositories`: Idempotently configures non-free, multilib, RPM Fusion, or openSUSE Packman/NVIDIA repositories needed for GPU graphics drivers.
- **Shared System Helpers**:
  - `scripts/system/_grub_btrfs.sh`: `configure_grub_btrfs` for Btrfs snapshot boot menu integration.
  - `scripts/system/_debloat_packages.sh`: Declarative per-distribution bloatware package lists.
- **Arch Linux (`scripts/system/arch/_repositories.sh`)**:
  - `add_arch_multilib_repo`: Idempotently enables the multilib repository in `/etc/pacman.conf` and updates the pacman database.
  - `install_arch_aur_package`: Idempotently installs an AUR package via `yay`, `paru`, or `git clone` + `makepkg -si --noconfirm`.
- **Debian (`scripts/system/debian/_repositories.sh`)**:
  - `get_debian_codename`: Resolves Debian release codename (`trixie`, `bookworm`, etc.).
  - `is_debian_testing`: Checks whether current Debian release is a testing or unstable codename.
  - `add_debian_backports_repo`: Idempotently configures Debian Backports.
  - `add_debian_vscode_repo`: Idempotently imports GPG key and adds Microsoft Visual Studio Code APT source (Debian, Linux Mint, LMDE).
  - `add_debian_chrome_repo`: Idempotently imports GPG key and adds official Google Chrome APT source (Debian, Linux Mint, LMDE).
  - `add_debian_mozilla_repo`: Idempotently imports Mozilla GPG key, adds source, and sets APT pinning priority.
  - `add_debian_nonfree_repo`: Idempotently enables contrib, non-free, and non-free-firmware components.
- **Linux Mint (`scripts/system/linuxmint/_repositories.sh`)**:
  - `get_linuxmint_base_codename`: Resolves upstream Ubuntu base codename (`resolute`, etc.) from os-release.
- **Fedora (`scripts/system/fedora/_repositories.sh`)**:
  - `add_fedora_docker_repo`: Idempotently adds Docker CE DNF repository.
  - `add_fedora_vscode_repo`: Idempotently adds Microsoft Visual Studio Code DNF repository.
  - `add_fedora_rpmfusion_repo`: Idempotently adds RPM Fusion Free and Non-Free DNF repositories.
  - `add_fedora_chrome_repo`: Idempotently adds and enables the official Google Chrome DNF repository.
- **openSUSE (`scripts/system/opensuse/_repositories.sh` & `_snapper.sh`)**:
  - `get_opensuse_version`: Resolves openSUSE version (`tumbleweed` or Leap version ID).
  - `add_opensuse_packman_repo`: Idempotently adds the Packman Essentials repository (auto-detecting Leap `$releasever` or Tumbleweed).
  - `add_opensuse_nonfree_repo`: Idempotently ensures openSUSE Non-OSS repository is enabled.
  - `add_opensuse_nvidia_repo`: Idempotently adds the official NVIDIA repository for openSUSE Leap & Tumbleweed.
  - `add_opensuse_vscode_repo`: Idempotently adds Microsoft Visual Studio Code RPM repository.
  - `add_opensuse_chrome_repo`: Idempotently adds the official Google Chrome RPM repository.
  - `add_opensuse_mozilla_repo`: Idempotently adds the Mozilla repository.
  - `add_opensuse_kernel_backports_repo`: Idempotently adds the Kernel:stable backports repository on Leap.
  - `configure_opensuse_snapper`: Idempotently configures Snapper timeline and Btrfs snapshot retention.

### 4. Rule for One-Line Functions

- **Do NOT create trivial one-line wrapper functions** if they are called in only one place and simply proxy a call. Inline the command/helper directly at the call site.
- **Exception**: One-line functions are permitted if they are called from multiple locations or provide meaningful semantic reuse.

### 5. Desktop Environment (DE) Handling Policy

- Whenever a script or configuration step depends on a specific Desktop Environment (GNOME, KDE Plasma, Cinnamon), it must detect the active environment using `get_desktop_environment`.
- **Default to doing nothing**: When the Desktop Environment is not recognized (`unknown` or unsupported), the script must **NOT** execute environment-specific actions or guess configurations. Agnóstic/generic configurations (like standard XDG specifications) may still proceed.

### 6. SOLID Principles in Bash Scripts & Helpers

All setup scripts, helpers, and orchestrators must strictly adhere to the **SOLID** design principles adapted for Bash:

- **S — Single Responsibility Principle (SRP)**:
  - Each script must focus on one explicit setup domain, tool, or subsystem.
  - Each internal function must have one, and only one, reason to change. Separate distinct concerns (hardware/environment detection, repository configuration, package installation, 32-bit/multilib compatibility, and service configuration) into dedicated private functions (`_`). Avoid monolithic functions that mix detection, downloading, compiling, configuration, and service enablement.
- **O — Open/Closed Principle (OCP)**:
  - Scripts and runners must be open for extension, but closed for modification.
  - Distribution variations and new tools should be added through declarative configuration (`scripts/packages.conf`) and extensible dispatch mechanisms (`case "$(get_distro_id)" in ...`), avoiding modifications to core installer functions.
- **L — Liskov Substitution Principle (LSP)**:
  - Distribution-specific helper and installation functions (`_install_arch_*`, `_install_fedora_*`, `_install_debian_*`) must adhere to a consistent contract: identical expected inputs, standard return codes (0 for success or expected graceful skip, non-zero for fatal failure), idempotency, and honoring execution control flags (such as `*_SKIP_PACKAGE_INSTALL` or `*_FORCE_*`).
- **I — Interface Segregation Principle (ISP)**:
  - Avoid monolithic interfaces. Distro helper modules (e.g., `_repositories.sh`) should expose fine-grained, dedicated functions for individual repositories rather than huge, all-in-one setup functions. Sourced modules must only expose utilities relevant to their domain.
- **D — Dependency Inversion Principle (DIP)**:
  - High-level setup scripts and orchestrators must depend upon abstractions provided by `scripts/_utils.sh` (`install_packages`, `download_file`, `get_desktop_environment`, `get_distro_id`, `packages.conf`) rather than binding directly to low-level package manager primitives (`apt`, `dnf`, `pacman`).

---

## ❌ NEVER DO — Common AI Agent Mistakes (Read First)

The following violations are the most frequent causes of broken scripts and corrupted developer environments. Treat each one as a hard rule with no exceptions.

### 1. Never Run Setup Scripts on the Host Machine

All script **execution, testing, debugging, and validation** must happen inside the **correct Docker containers** — never on the developer's host system.

```bash
# ✅ CORRECT — unit tests: safe on host (mocked, no real installs)
make test-unit
./tests/run-tests.sh --unit --filter=<feature>

# ✅ CORRECT — integration tests: MUST run inside Docker
make test-integration
./tests/run-tests.sh --integration --filter=<feature>
./tests/run-tests.sh --integration --distro=debian --filter=<feature>

# ✅ CORRECT — manual debugging inside a distro container
docker run --rm -it -v "$(pwd)":/setup setup-test-debian bash
docker run --rm -it -v "$(pwd)":/setup setup-test-fedora bash
docker run --rm -it -v "$(pwd)":/setup setup-test-archlinux bash

# ❌ NEVER — executes on the developer's workstation, may corrupt their system
bash scripts/toolchain/setup-docker.sh
sudo bash scripts/system/setup-nvidia.sh
./scripts/apps/setup-browsers.sh
```

Running setup scripts on the host can **permanently modify** the developer's system, install unwanted packages, overwrite personal configuration files, or corrupt the desktop environment.

### 2. Never Call Raw Package Managers Directly

Always use `install_packages` from `scripts/_utils.sh`. It resolves cross-distro package name differences via `packages.conf` automatically.

```bash
# ✅ CORRECT
install_packages ripgrep fd neovim

# ❌ NEVER
sudo apt install -y ripgrep fd-find neovim
sudo dnf install -y ripgrep fd-find neovim
sudo pacman -S --needed --noconfirm ripgrep fd neovim
```

### 3. Never Assume a Desktop Environment is Active

Always use `get_desktop_environment` before any DE-specific action. If the result is `unknown`, do nothing.

```bash
# ✅ CORRECT
de="$(get_desktop_environment)"
case "$de" in
  gnome) gsettings set ... ;;
  plasma) plasma-apply-colorscheme ... ;;
  cinnamon) gsettings set org.cinnamon.desktop.interface ... ;;
  *) echo "Unknown DE, skipping." ;;
esac

# ❌ NEVER — silently fails or corrupts config on non-GNOME systems
gsettings set org.gnome.desktop.interface color-scheme prefer-dark
```

### 4. Never Create Trivial One-Line Wrapper Functions

If a function is called only once and only proxies a single other call, inline it directly.

```bash
# ✅ CORRECT
install_packages docker docker-compose-plugin

# ❌ NEVER
_install_docker_packages() { install_packages docker docker-compose-plugin; }
_install_docker_packages
```

### 5. Never Add Identical Package Names to `packages.conf`

Only add entries when package names **differ** across Debian / Fedora / Arch / openSUSE, or when a package is **unsupported** (`-`) on a specific distro.

```
# ✅ CORRECT — names differ across distros, must be in packages.conf
fd-find | fd-find | fd-find | fd | fd

# ❌ NEVER — identical everywhere, NOT added to packages.conf
# ripgrep | ripgrep | ripgrep | ripgrep | ripgrep
```

---

## 🚫 AI Operational Rules & Commit Policy

- **Autonomous File Edits & Protected Core Files**: AI agents have full permission to create and modify codebase files, scripts, configurations, tests, OpenSpec specs, and documentation autonomously **without requesting confirmation**, with the strict exception of **Protected Core Governance Files**:
  - `AGENTS.md`
  - `CONTRIBUTING.md`
  - `.agents/skills/**`
    Modifying any of these three protected files/directories strictly requires explicit prior approval from the human developer.
- **Commit Policy & Standards (Conventional Commits v1.0.0)**: AI assistants and agents may execute `git commit` **only when explicitly requested or authorized by the human developer**. All commit messages must strictly adhere to the [Conventional Commits v1.0.0 specification](https://www.conventionalcommits.org/en/v1.0.0/) (`<type>[optional scope]: <description>`, followed by optional body and footers). Autonomous or unsolicited commits and `git push` operations remain strictly prohibited without explicit developer approval.
- **Developer Oversight**: Commits performed by AI agents must strictly reflect the requested changes, follow clean semantic messages conforming to Conventional Commits, and leave push/remote operations under developer discretion unless explicitly instructed.
- **Mandatory Lint & Test Execution**: After creating or modifying any executable script (`scripts/*.sh`), orchestration script (`main.sh`), configuration, or Bats test (`tests/**/*.bats`), AI agents must **ALWAYS** run and fix:
  1. Linters and formatters: `make lint` (or `yarn lint:sh` and `yarn lint:bats`) and format with `make format` (or `yarn format`).
  2. The unit test suite (`make test-unit` or `./tests/run-tests.sh --unit`).
  3. The relevant integration tests if containers/Docker are available (`./tests/run-tests.sh --integration --filter=<feature>`).
- **Doc-Only Optimization**: If changes are strictly limited to documentation or markdown files (`*.md`, `README*.md`, `CONTRIBUTING.md`, `AGENTS.md`) with no changes to code, configurations, or tests, AI agents must **NOT** execute the test or lint suites.

---

## 📋 Mandatory Documentation, OpenSpec & Package Mapping Rules

Whenever a new script is added or an existing script/flow is modified under `scripts/`, `main.sh`, or `Makefile`:

1. **[OpenSpec](openspec/)**: Follow Spec-Driven Development (SDD). Ensure the corresponding capability spec under `openspec/specs/<domain>/<feature>.md` is created or updated with requirements and GIVEN/WHEN/THEN scenarios BEFORE implementing or modifying code.
2. **[runners/\_modules.sh](runners/_modules.sh) & [runners/main.sh](runners/main.sh)**: Register the new module in `runners/_modules.sh` (`MODULES` declarative array) and in the appropriate pipeline array in `runners/_utils.sh` or distro runners. The module registry in `runners/_modules.sh` rendered by `show_help()` in `runners/main.sh` is the single source of truth for available setup commands.
3. **[scripts/packages.conf](scripts/packages.conf)** (Package Mappings):
   - Only add entries to `packages.conf` when the package name differs across distributions (`debian`, `fedora`, `arch`, `opensuse`) or is unsupported (`-`) in a specific distro. Packages with identical names across all distros are resolved automatically by fallback and must NOT be added.
   - Maintain alphabetical order by generic package name.
   - Maintain column alignment (`GENERIC_NAME | DEBIAN | FEDORA | ARCH | OPENSUSE`) and strictly ensure at least one blank space before and after every `|` separator.

---

## 🛠️ Validation & Commands

- **Run full setup**: `make all` (or `./main.sh all` / `./main.sh`)
- **Run individual targets**: `make <module>` (e.g. `make neovim`, `make docker`, `make firewall` or `./main.sh <module>`)
- **Show available targets & modules**: `make help` (or `./main.sh help`)
- **Run linters**: `make lint` (or `yarn lint:sh` and `yarn lint:bats`)
- **Run auto-formatter**: `make format` (or `yarn format`)
- **Run all tests**: `make test`
- **Run unit tests only**: `make test-unit`
- **Run integration tests**: `make test-integration`
- **Run coverage reports**: `make test-coverage`
- **Clean build artifacts**: `make clean`

---

## 📖 Deep-Dive References & Upstream Sources

- **[CONTRIBUTING.md](CONTRIBUTING.md)**: Architecture, script patterns, coding standards, test guidelines, and PR checklist.
- **[README.md](README.md)**: Canonical user-facing documentation and quick start.
- **[README-pt-br.md](README-pt-br.md)**: Documentação em português.

### 📚 Author's Reference Repositories (Implementation Inspiration)

When implementing new features or migrating legacy configurations, AI agents should consult the author's previous distribution setup repositories (using `search_web`, `read_url_content`, or raw GitHub URLs) to understand exact packages, commands, PPAs, or desktop configurations used previously:

- **Arch Linux**: [gabrielscaranello/arch-setup](https://github.com/gabrielscaranello/arch-setup)
- **Debian**: [gabrielscaranello/debian](https://github.com/gabrielscaranello/debian)
- **Fedora**: [gabrielscaranello/fedora-setup](https://github.com/gabrielscaranello/fedora-setup)
- **Linux Mint**: [gabrielscaranello/mint-setup](https://github.com/gabrielscaranello/mint-setup)
- **openSUSE**: [gabrielscaranello/opensuse](https://github.com/gabrielscaranello/opensuse)
- **Zorin OS**: [gabrielscaranello/zorin-setup](https://github.com/gabrielscaranello/zorin-setup)
- **Dotfiles**: [gabrielscaranello/dotfiles](https://github.com/gabrielscaranello/dotfiles)

> [!TIP]
> When porting features from these reference repos, always adapt them to follow this project's modular conventions (`scripts/_utils.sh`, `packages.conf`, idempotency, and unit/integration tests).
