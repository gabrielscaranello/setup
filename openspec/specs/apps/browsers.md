# Specification: Web Browsers (`scripts/apps/setup-browsers.sh`)

## Purpose

Installs Google Chrome and official Mozilla Firefox browsers across all supported distributions, removing legacy ESR variants and configuring official Mozilla repositories on Debian and openSUSE Leap, installing vanilla Firefox natively on Arch Linux, Fedora, Linux Mint, and LMDE (while skipping Firefox on openSUSE Tumbleweed where it is default), and installing Google Chrome from Google's official repositories on Debian, Linux Mint, LMDE, Fedora, and openSUSE, and from the AUR on Arch Linux.

---

## Requirements

### Requirement: Google Chrome Distribution Packaging Strategy

The script SHALL determine the installation mechanism for Google Chrome based on the target distribution (`get_distro_id`):

- **Debian (`debian`), Linux Mint (`linuxmint`), LMDE (`lmde`)**: SHALL configure the official Google Chrome APT repository (`add_debian_chrome_repo`) and install `google-chrome` (`google-chrome-stable`) via `install_packages google-chrome`.
- **Fedora (`fedora`)**: SHALL configure the official Google Chrome DNF repository (`add_fedora_chrome_repo`) and install `google-chrome` (`google-chrome-stable`) via `install_packages google-chrome`.
- **openSUSE (`opensuse-leap`, `opensuse-tumbleweed`, `opensuse`)**: SHALL configure the official Google Chrome Zypper repository (`add_opensuse_chrome_repo`) and install `google-chrome` (`google-chrome-stable`) via `install_packages google-chrome`.
- **Arch Linux (`arch`)**: SHALL install `google-chrome` from the Arch User Repository (AUR) via `install_arch_aur_package google-chrome` (using `yay` or `paru` if available, otherwise cloning from `https://aur.archlinux.org/google-chrome.git` and building/installing with `makepkg -si --noconfirm`).
- **Unsupported Distros / Derivatives**: SHALL exit with code 1 and output an error message to `stderr`.

#### Scenario: Running on Debian, Linux Mint, or LMDE

- **GIVEN** a Debian, Linux Mint, or LMDE system (`get_distro_id` returns `debian`, `linuxmint`, or `lmde`)
- **WHEN** `scripts/apps/setup-browsers.sh` runs
- **THEN** `add_debian_chrome_repo` SHALL configure the official Google Chrome APT repository with signing keyring
- **AND** `google-chrome` (`google-chrome-stable`) SHALL be installed via `install_packages`

#### Scenario: Running on Fedora

- **GIVEN** a Fedora system (`get_distro_id` returns `fedora`)
- **WHEN** `scripts/apps/setup-browsers.sh` runs
- **THEN** `add_fedora_chrome_repo` SHALL configure the official Google Chrome DNF repository
- **AND** `google-chrome` (`google-chrome-stable`) SHALL be installed via `install_packages`

#### Scenario: Running on openSUSE

- **GIVEN** an openSUSE Leap or Tumbleweed system (`get_distro_id` returns `opensuse`, `opensuse-leap`, or `opensuse-tumbleweed`)
- **WHEN** `scripts/apps/setup-browsers.sh` runs
- **THEN** `add_opensuse_chrome_repo` SHALL configure the official Google Chrome Zypper repository
- **AND** `google-chrome` (`google-chrome-stable`) SHALL be installed via `install_packages`

#### Scenario: Running on Arch Linux

- **GIVEN** an Arch Linux system (`get_distro_id` returns `arch`)
- **WHEN** `scripts/apps/setup-browsers.sh` runs
- **THEN** `install_arch_aur_package google-chrome` SHALL install Google Chrome from AUR idempotently

---

### Requirement: Firefox Distribution Packaging Strategy

The script SHALL install modern Firefox using distribution-native packaging on Arch Linux, Fedora, Linux Mint, and LMDE (without adding external Mozilla repositories), official Mozilla APT repository on Debian, and Mozilla OBS repository on openSUSE Leap, while skipping Firefox installation on openSUSE Tumbleweed where it is already the default browser:

- **Arch Linux (`arch`), Fedora (`fedora`), & LMDE (`lmde`)**: SHALL install `firefox` and `firefox-i18n-pt-br` directly from distribution repositories.
- **Linux Mint (`linuxmint`)**: SHALL install `firefox` and `firefox-locale-pt` directly from Linux Mint's native repository (`packages.linuxmint.com`, with fallback to `firefox`) without configuring an external Mozilla repository.
- **Debian (`debian`)**: SHALL purge `firefox-esr`, configure the official `packages.mozilla.org` APT repository with keyring and pinning priority 1000, and install `firefox` and `firefox-i18n-pt-br`.
- **openSUSE Tumbleweed (`opensuse-tumbleweed`)**: SHALL skip Firefox installation with an informational message because Firefox is default.
- **openSUSE Leap (`opensuse-leap`, `opensuse`)**: SHALL remove `firefox-esr` / `MozillaFirefox-esr` if present, configure the official openSUSE Mozilla repository (`add_opensuse_mozilla_repo`), and install `firefox` and `firefox-i18n-pt-br` (`MozillaFirefox` and `MozillaFirefox-translations-common`).

#### Scenario: Running on Linux Mint

- **GIVEN** a Linux Mint system (`get_distro_id` returns `linuxmint`)
- **WHEN** `scripts/apps/setup-browsers.sh` runs
- **THEN** `firefox` and `firefox-locale-pt` SHALL be installed directly from Linux Mint's native repository via `install_packages`
- **AND** `add_debian_mozilla_repo` SHALL NOT be invoked

#### Scenario: Running on Fedora, Arch Linux, or LMDE

- **GIVEN** a Fedora, Arch Linux, or LMDE system (`get_distro_id` returns `fedora`, `arch`, or `lmde`)
- **WHEN** `scripts/apps/setup-browsers.sh` runs
- **THEN** `firefox` and `firefox-i18n-pt-br` SHALL be installed directly via `install_packages`
- **AND** `add_debian_mozilla_repo` SHALL NOT be invoked

#### Scenario: Running on openSUSE Tumbleweed

- **GIVEN** an openSUSE Tumbleweed system (`get_distro_id` returns `opensuse-tumbleweed`)
- **WHEN** `scripts/apps/setup-browsers.sh` runs
- **THEN** Firefox installation SHALL be skipped

#### Scenario: Running on openSUSE Leap

- **GIVEN** an openSUSE Leap system (`get_distro_id` returns `opensuse-leap` or `opensuse`)
- **WHEN** `scripts/apps/setup-browsers.sh` runs
- **THEN** `firefox-esr` SHALL be removed if present
- **AND** `add_opensuse_mozilla_repo` SHALL configure the Mozilla repository
- **AND** `firefox` and `firefox-i18n-pt-br` SHALL be installed

#### Scenario: Running on Debian

- **GIVEN** a Debian system (`get_distro_id` returns `debian`)
- **WHEN** `scripts/apps/setup-browsers.sh` runs
- **THEN** `firefox-esr` and `firefox-esr-l10n-pt-br` SHALL be removed if present
- **AND** Mozilla signing key SHALL be downloaded to `/etc/apt/keyrings/packages.mozilla.org.asc`
- **AND** `/etc/apt/sources.list.d/mozilla.sources` SHALL be created pointing to `https://packages.mozilla.org/apt`
- **AND** APT pinning priority 1000 SHALL be applied in `/etc/apt/preferences.d/mozilla`
- **AND** `firefox` and `firefox-i18n-pt-br` SHALL be installed from Mozilla APT
- **AND** subsequent runs SHALL skip Mozilla repository configuration idempotently

#### Scenario: Running on an unsupported distribution

- **GIVEN** an unsupported distribution or derivative (`get_distro_id` returns an unsupported ID or fails)
- **WHEN** `scripts/apps/setup-browsers.sh` runs
- **THEN** it SHALL exit with code 1 and display an error message
