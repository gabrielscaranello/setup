# ✨ Contributing — Script pattern & expectations

Thank you for contributing!  
This guide explains the canonical pattern for scripts in `scripts/*.sh` and the expected workflow for PRs and validations.

## 🧭 Overview

This file is the reference for contributors, maintainers, and tools (linters, AIs). It defines script patterns, integration testing practices, and PR expectations.

## 📁 Repository Architecture & Layout

```
.
├── main.sh                        # Master CLI entrypoint forwarder (calls runners/main.sh)
├── Makefile                       # Convenience runner (make help, make test, etc.)
├── AGENTS.md                      # Authoritative AI instructions and rules
├── GEMINI.md                      # Pointer to AGENTS.md for Gemini/AI assistants
├── CONTRIBUTING.md                # Developer contribution guide & architecture
├── README.md / README-pt-br.md    # User documentation (EN / PT-BR)
├── runners/                       # Distro-specific orchestration pipelines
│   ├── _modules.sh                # Declarative module registry & CLI descriptions
│   ├── _utils.sh                  # Runner helper (run_pipeline, shared step lists)
│   ├── arch.sh                    # Arch Linux setup pipeline
│   ├── debian.sh                  # Debian setup pipeline
│   ├── fedora.sh                  # Fedora setup pipeline
│   ├── linuxmint.sh               # Linux Mint setup pipeline
│   ├── lmde.sh                    # LMDE setup pipeline
│   ├── opensuse.sh                # openSUSE (Leap & Tumbleweed) setup pipeline
│   ├── wsl.sh                     # WSL (Debian) development setup pipeline
│   └── main.sh                    # Central CLI dispatcher and module runner
├── scripts/                       # Modular setup scripts (organized by domain)
│   ├── _utils.sh                  # Core entrypoint sourcing scripts/utils/*.sh
│   ├── packages.conf              # Declarative cross-distro package mappings
│   ├── utils/                     # Modular core utilities (_packages, _system, _desktop, _download, _terminal)
│   ├── apps/                      # Application setup scripts
│   ├── desktop/                   # Desktop environment & theming setup scripts
│   ├── security/                  # Security setup scripts
│   ├── system/                    # System & OS setup scripts
│   │   ├── _debloat_packages.sh   # Declarative bloatware package catalog per distro
│   │   ├── _gpu_utils.sh          # Shared GPU utilities (hardware detection & repositories)
│   │   ├── _grub_btrfs.sh         # Shared GRUB Btrfs snapshot menu integration
│   │   ├── arch/                  # Arch-specific setup & repo scripts
│   │   ├── debian/                # Debian-specific setup & repo scripts
│   │   ├── fedora/                # Fedora-specific repo scripts
│   │   ├── linuxmint/             # Linux Mint-specific repo scripts
│   │   └── opensuse/              # openSUSE-specific setup, repo & Snapper scripts
│   ├── terminal/                  # Terminal tools & fonts setup scripts
│   └── toolchain/                 # Dev runtimes & toolchains
└── tests/                         # Test suite
    ├── docker/                    # Base Dockerfiles per distro (archlinux, debian, fedora, linuxmint, lmde, opensuse, tumbleweed)
    ├── integration/               # Integration tests per domain/feature
    ├── unit/                      # Fast Bats unit tests per domain/feature
    └── run-tests.sh               # Master test orchestrator
```

## 📜 Script template and rules

- Start with shebang and strict mode:

```bash
#!/bin/bash
set -euo pipefail
```

- Source helpers (near the top):

```bash
source "scripts/_utils.sh" 2> /dev/null || true
```

- Private functions: prefix with `_` (e.g., `_install_node`). Public functions have no prefix (e.g., `install_packages` from `_utils.sh`). Keep functions small and idempotent.
- **Rule for One-Line Functions**: Do not create trivial one-line proxy functions if called in only one place. Inline the helper or command directly. Only keep one-line functions if reused across multiple locations.
- **Common Helpers**: Reuse abstractions from `scripts/_utils.sh` (`install_packages`, `install_packages_from_repo`, `swap_packages`, `remove_packages`, `upgrade_system`, `lock_packages`, `get_distro_id`, `get_os_release_field`, `update_grub_config`, `require_supported_distro`, `is_distro`, `is_wsl`, `get_desktop_environment`, `save_desktop_environment`, `prompt_desktop_environment`, `ensure_desktop_environment`, `resolve_desktop_app`, `get_root_filesystem`, `get_repo_root`, `get_shell_profile`, `get_gpu_vendor`, `enable_cron_service`, `install_flatpak_app`, `download_file`, `fetch_url`, `fetch_url_required`, `fetch_github_latest_version`, `is_version_up_to_date`, `install_github_binary`, `write_ini_key`, `is_package_installed`, `ensure_xdg_terminal_exec`).
- **Distribution Repository & Hardware Helpers**: Reuse distro repository and hardware utilities:
  - GPU Utilities (`scripts/system/_gpu_utils.sh`): `has_nvidia_gpu`, `has_amd_gpu`, `has_intel_gpu`, `has_hybrid_gpu`, `configure_gpu_repositories`.
  - Shared System Helpers: `scripts/system/_grub_btrfs.sh` (`configure_grub_btrfs`), `scripts/system/_debloat_packages.sh`.
  - Arch Linux (`scripts/system/arch/_repositories.sh`): `add_arch_multilib_repo`, `install_arch_aur_package`.
  - Debian (`scripts/system/debian/_repositories.sh`): `get_debian_codename`, `is_debian_testing`, `add_debian_backports_repo`, `add_debian_vscode_repo`, `add_debian_chrome_repo`, `add_debian_mozilla_repo`, `add_debian_nonfree_repo`.
  - Linux Mint (`scripts/system/linuxmint/_repositories.sh`): `get_linuxmint_base_codename`.
  - Fedora (`scripts/system/fedora/_repositories.sh`): `add_fedora_docker_repo`, `add_fedora_vscode_repo`, `add_fedora_rpmfusion_repo`, `add_fedora_chrome_repo`.
  - openSUSE (`scripts/system/opensuse/_repositories.sh` & `_snapper.sh`): `get_opensuse_version`, `add_opensuse_packman_repo`, `add_opensuse_nonfree_repo`, `add_opensuse_nvidia_repo`, `add_opensuse_vscode_repo`, `add_opensuse_chrome_repo`, `add_opensuse_mozilla_repo`, `add_opensuse_kernel_backports_repo`, `configure_opensuse_snapper`.
- **Desktop Environment Handling**: Use `get_desktop_environment` to guard DE-specific steps (GNOME, KDE Plasma, Cinnamon). When the DE is not recognized (`unknown`), do nothing for DE-specific tasks.
- **SOLID Design Principles**: All scripts and helpers must adhere to SOLID principles:
  - **S (Single Responsibility)**: Small, cohesive private functions (`_`) where each function has one reason to change (decouple detection, repos, installation, 32-bit compatibility, service management).
  - **O (Open/Closed)**: Open for extension via `packages.conf`, declarative module maps (`runners/_modules.sh`), and clean dispatchers (`case "$(get_distro_id)" in ...`) without modifying core logic.
  - **L (Liskov Substitution)**: Consistent contract across distro functions (`_install_arch_*`, `_install_fedora_*`, `_install_debian_*`, `_install_opensuse_*`) with matching signatures, exit codes, and flag handling.
  - **I (Interface Segregation)**: Granular, focused repository and utility helpers instead of monolithic all-in-one functions.
  - **D (Dependency Inversion)**: Rely on `scripts/_utils.sh` abstractions (`install_packages`, `install_packages_from_repo`, `swap_packages`, `remove_packages`, `upgrade_system`, `lock_packages`, `download_file`, `get_distro_id`) rather than invoking raw package managers directly.

- Entrypoint: expose `main()` and finalize with an execution guard:

```bash
main "$@"
```

or (when loaded in test suites):

```bash
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
```

- Target distributions:
  - **Debian 13 (Trixie)** (`apt`)
  - **Linux Mint 27 (Adrien)** (`apt`)
  - **LMDE 7 (Gigi)** (`apt`)
  - **Fedora 45** (`dnf`)
  - **Arch Linux** (`pacman` / Rolling)
  - **openSUSE Leap & Tumbleweed** (`zypper`)
- Branch by distribution ID via `get_distro_id` from `_utils.sh` — do not hard-code.

- Use `mktemp -d` for isolated temporary build directories and ensure explicit cleanup (`rm -rf "$tmp_dir"`) on both success and failure.

## ✅ Idempotence, Code Quality & Formatting

- Scripts must be able to rerun without side effects.
- Clear logging and friendly error messages.
- Code style and static analysis are enforced via **Husky**, **lint-staged**, **Prettier**, and **ShellCheck**:
  - Run linters: `make lint` (or `yarn lint:sh` and `yarn lint:bats`)
  - Run auto-formatter: `make format` (or `yarn format`)
  - Pre-commit Git hooks automatically format and lint staged `.sh`, `.bats`, `.md`, and `.json` files.
  - Commit messages are automatically validated against the [Conventional Commits](https://www.conventionalcommits.org/) standard via `git-commit-msg-linter`.

## 📦 Package Mappings (`scripts/packages.conf`)

Cross-distribution package discrepancies must be registered in `scripts/packages.conf`:

- **Format**: `GENERIC_NAME | DEBIAN | FEDORA | ARCH | OPENSUSE`
- **Exclusivity**: Only add entries when package names differ across distributions or when unsupported (`-`) on a distro. Identical names are resolved automatically by fallback and should NOT be listed.
- **Formatting**: Must maintain alphabetical order by generic name, preserve table column alignment, and ensure at least one space before and after every `|` separator.

## 🔁 Script dependencies

if a script depends on another (e.g., neovim depends on nvm), document or install the dependency programmatically.

## 🧪 Integration Tests

Tests live under `tests/` and use [bats-core](https://github.com/bats-core/bats-core). Each test runs inside Docker to guarantee a clean, distro-specific environment across all supported distributions (Arch Linux, Debian, Linux Mint, LMDE, Fedora, openSUSE Leap & Tumbleweed).

### Directory structure pattern

```
tests/
├── docker/                        # Generic base Dockerfiles per distro (archlinux, debian, fedora, linuxmint, lmde, opensuse, tumbleweed)
│   ├── <distro>.Dockerfile
│   └── ...
├── unit/                          # Fast unit tests (mocked, testing internal functions)
│   ├── <feature>.bats
│   └── ...
├── integration/                   # Cross-distro integration tests (E2E in containers)
│   ├── <feature>.bats
│   └── ...
└── run-tests.sh                   # Master test orchestrator
```

### Conventions & Guidelines

- **Base images** (`tests/docker/*.Dockerfile`): Install OS tools, bats-core, kcov, create a non-root user matching the host username (`$USER`) with passwordless `sudo`, and configure `/setup`.
- **Unit tests** (`tests/unit/<feature>.bats`):
  - Test pure logic, branching, error traps, and mock calls without triggering real installations or network requests.
  - Run quickly via `make test-unit`.
- **Integration tests** (`tests/integration/<feature>.bats`):
  - Use `setup_file()` to run the script once per test file in a clean container.
  - Shared across all supported distributions (Arch Linux, Debian, Linux Mint, LMDE, Fedora, openSUSE Leap & Tumbleweed) to avoid duplication.
  - Implement tests (`@test`) verifying that required binaries, packages, configs, or outputs exist.
  - Always include an idempotency check (running the script a second time should exit with status 0).
- **Running tests**:
  - Run all tests: `make test` (or `./tests/run-tests.sh`)
  - Run unit tests only: `make test-unit` (or `./tests/run-tests.sh --unit`)
  - Run integration tests only: `make test-integration` (or `./tests/run-tests.sh --integration`)
  - Target a specific distro: `make test DISTRO=debian` (or `./tests/run-tests.sh --distro=debian`)
  - Filter specific tests: `make test FILTER=nvm` (or `./tests/run-tests.sh --filter=nvm`)
- **Code coverage**: Run `make test-coverage` (or `./tests/run-tests.sh --coverage`) to generate unified code coverage reports in `coverage/` using `kcov`.

## 🧾 Documentation and Pull Requests

Changes that add or modify scripts MUST include:

- The scripts/file added
- Corresponding integration and unit tests under `tests/integration/` and `tests/unit/`
- A Makefile target when useful (e.g., `make neovim`)
- Update to main.sh if the `make all` flow should run it
- ShellCheck output in CI or PR body

> [!IMPORTANT]
> **Protected Core Governance Files**: `AGENTS.md`, `CONTRIBUTING.md`, and `.agents/skills/**` require explicit prior user approval before any modification. See [AGENTS.md](AGENTS.md) for the full governance rules.

Minor edits (typos/formatting) may omit AGENTS.md — document the reason in the PR.

## 📋 PR checklist (use as template)

- [ ] Code added to scripts/
- [ ] scripts/packages.conf updated (if cross-distro package mappings needed)
- [ ] Makefile updated (when applicable)
- [ ] Makefile target added (when applicable)
- [ ] README.md and README-pt-br.md updated (when applicable)
- [ ] AGENTS.md updated (when applicable)
- [ ] Commit messages follow strictly the [Conventional Commits v1.0.0](https://www.conventionalcommits.org/en/v1.0.0/) specification
- [ ] make lint and make format OK
- [ ] Basic manual test documented in PR

## 🧩 Quick script example

```bash
#!/bin/bash
set -euo pipefail
source "scripts/_utils.sh" 2> /dev/null || true

_do_something() {
  echo "Installing foo..."
  install_packages foo
}

main() {
  _do_something
}

main "$@"
```

## ❓ Questions

Open an issue or tag reviewers when the change affects orchestration or public behavior.

---

Made with ❤️ — thank you for helping keep this project consistent!
