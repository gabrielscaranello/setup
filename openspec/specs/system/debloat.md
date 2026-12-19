# Specification: System Packages Debloat & Cleanup (`scripts/system/setup-debloat.sh`)

## Purpose

Removes unused default packages, redundant applications, legacy utilities, and distro bloatware on **Debian 13**, **Fedora 45**, **openSUSE Leap 16.1 / Tumbleweed**, **Linux Mint 27 ("Adrien")**, and **LMDE 7**, tailored specifically to the active Desktop Environment (**GNOME**, **KDE Plasma**, or **Cinnamon**).

On **Arch Linux**, this module gracefully bypasses package removal because Arch installations are user-composed and inherently minimal.

---

## Requirements

### Requirement: Distribution Support and Arch Linux Graceful Bypass

The script SHALL detect the current distribution using `get_distro_id`:

- On **Debian, Linux Mint (`linuxmint`), and LMDE (`lmde`)**: SHALL execute APT-tailored debloat operations using `apt purge -y` and `apt autoremove --purge -y`.
- On **Fedora**: SHALL execute Fedora-tailored debloat operations using `dnf remove -y` and `dnf autoremove -y`.
- On **openSUSE** (`opensuse-leap`, `opensuse-tumbleweed`, `opensuse`): SHALL execute Zypper-tailored debloat operations using `zypper --non-interactive remove -u`, and SHALL lock removed packages using `zypper --non-interactive addlock` to prevent them from being reinstalled during `zypper install-new-recommends` or pattern updates.
- On **Arch Linux**: SHALL print an informational message indicating debloat is unnecessary on minimal Arch systems and exit cleanly with code 0.
- On **Unknown / Unsupported Distros**: SHALL print an error to stderr and exit with code 1.

#### Scenario: Running on Arch Linux

- **GIVEN** current distribution is `arch`
- **WHEN** `scripts/system/setup-debloat.sh` executes
- **THEN** it SHALL exit 0 without invoking any package manager commands

---

### Requirement: Common Unused Packages Removal

The script SHALL remove cross-desktop unused packages on supported distros (Debian, Linux Mint, LMDE, Fedora, openSUSE):

- **Office**: `libreoffice-core` (Debian & Fedora), `libreoffice-common` (Debian), `libreoffice` (openSUSE).
- **Terminal Fallback**: `xterm` (replaced by Kitty).
- **Text Editor**: `kate` (replaced by Ghostwriter / Neovim / VS Code).
- **CD/DVD Burning**: `brasero`.
- **Desktop Backup**: `deja-dup` (replaced by Timeshift).
- **BitTorrent**: `transmission-common`, `transmission` (openSUSE).

#### Scenario: Removing common packages on Debian, Fedora, or openSUSE

- **GIVEN** standard desktop installation on Debian, Fedora, or openSUSE
- **WHEN** common debloat executes
- **THEN** LibreOffice, xterm, kate, brasero, deja-dup, and transmission SHALL be purged/removed

---

### Requirement: Distribution-Specific Removals

- **Debian / Linux Mint / LMDE**: SHALL purge `gimp` from APT to prevent conflicts with the newer Flatpak build installed via `setup-gimp.sh`.
- **Fedora**: SHALL remove `mediawriter` across all desktop environments, `gnome-shell-extension-background-logo` (Fedora desktop watermark) on GNOME, and Fedora-specific KDE Plasma package names (`dragon`, `elisa-player`, `kwalletmanager5`, `qrca`) on Plasma.
- **openSUSE**: SHALL remove distro-specific bloat and patterns:
  - Common: `opensuse-welcome`, `opensuse-welcome-launcher`, `patterns-desktop-multimedia`, `patterns-office-office`, `vim`, `lftp`, and `gimp` (on Leap, to prevent duplicate launchers alongside Flatpak).
  - KDE Plasma: `feh`, `icewm`, `patterns-kde-kde_games`, `patterns-kde-kde_multimedia`, `patterns-kde-kde_office`, `patterns-kde-kde_pim`, `patterns-kde-kde_utilities`.
  - GNOME: `dconf-editor`, `gnome-console`, `gnome-packagekit`, `patterns-gnome-gnome_games`, `patterns-gnome-gnome_multimedia`, `patterns-gnome-gnome_office`, `patterns-gnome-gnome_utilities`, `system-config-printer`, `vinagre`.
  - Lock: All removed packages and patterns SHALL be locked via `zypper --non-interactive addlock`.

---

### Requirement: GNOME Desktop Environment Debloat

When the detected Desktop Environment is `gnome`, the script SHALL remove redundant GNOME pre-installed software:

- **Audio & Video**: `totem`, `gnome-music`, `rhythmbox`, `decibels` (Fedora).
- **Camera & Photos**: `cheese`, `gnome-snapshot` (Debian) / `snapshot` (Fedora), `gnome-photos`, `shotwell`.
- **Terminals**: `gnome-terminal`, `ptyxis` (replaced by Kitty).
- **Tools, Communication & PIM**:
  - `evolution`
  - `gnome-boxes`
  - `gnome-characters`
  - `gnome-connections`
  - `gnome-maps`
  - `gnome-sound-recorder`
  - `gnome-tour`
  - `simple-scan`
  - `gedit`
  - `remmina`
  - `polari`
- **Preservation Guard**: `gnome-weather` SHALL be preserved and NOT removed.

#### Scenario: Running debloat under GNOME

- **GIVEN** active desktop environment is `gnome`
- **WHEN** `scripts/system/setup-debloat.sh` executes
- **THEN** legacy media players, cameras, terminals, and demo utilities SHALL be removed
- **AND** `gnome-weather` SHALL remain untouched

---

### Requirement: KDE Plasma Desktop Environment Debloat

When the detected Desktop Environment is `plasma`, the script SHALL remove redundant KDE pre-installed software:

- **Audio & Video**: `dragonplayer` (Debian/openSUSE) / `dragon` (Fedora), `juk`, `elisa` (Debian/openSUSE) / `elisa-player` (Fedora), `kamoso`, `kolourpaint`.
- **Games**: `kmahjongg`, `kmines`, `kpat`.
- **Terminal**: `konsole` (replaced by Kitty).
- **Web Browser**: `konqueror` (replaced by Firefox / Google Chrome).
- **KDE PIM, Security & Messaging**: `akregator`, `akonadi-import-wizard`, `kaddressbook`, `kdepim`, `kdepim-runtime`, `kleopatra`, `kmail`, `kontact`, `korganizer`, `konversation`, `neochat`.
- **Remote Desktop & Utilities**:
  - `kamera`
  - `kcalc`
  - `kcharselect`
  - `kdebugsettings`
  - `kfind`
  - `kjournald`
  - `kmag`, `kmousetool`, `kmouth`
  - `kontrast`
  - `krdc`, `krfb`
  - `kuiviewer`
  - `kwalletmanager` (Debian/openSUSE) / `kwalletmanager5` (Fedora)
  - `kwrite`
  - `qrca` (Fedora only)
  - `sweeper`
  - `skanlite`, `skanpage`

> [!IMPORTANT]
> `drkonqi` (on Debian) and `qrca` (on openSUSE / KDE Plasma 6) are core dependencies of KDE Plasma workspace packages (e.g. `plasma-workspace` or `patterns-kde-kde_plasma`). They MUST NOT be purged via `apt` or `zypper` to avoid cascading removals that destroy the entire desktop environment (on Fedora, `qrca` has no reverse dependencies and may be safely removed via `dnf`). Where retained, their desktop launchers (`org.kde.drkonqi.coredump.gui`, `org.kde.qrca`, `qrca`) are hidden from application menus via `setup-hide-apps.sh`.

#### Scenario: Running debloat under KDE Plasma

- **GIVEN** active desktop environment is `plasma`
- **WHEN** `scripts/system/setup-debloat.sh` executes
- **THEN** Dragon player, Juk, Konsole, Konqueror, KDE PIM, and legacy KDE accessibility tools SHALL be removed

---

### Requirement: Cinnamon Desktop Environment Debloat

When the detected Desktop Environment is `cinnamon`, the script SHALL remove redundant Cinnamon and Linux Mint pre-installed software:

- **Audio & Video**: `celluloid`, `hypnotix*`, `rhythmbox` (replaced by VLC).
- **Terminals**: `velocitty` (Linux Mint 27 default terminal), `gnome-terminal` (LMDE 7 / legacy Mint) — replaced by Kitty.
- **Communication & Chat**: `mintchat`, `thunderbird*` (replaced by Telegram / Discord).
- **Redundant Utilities**: `sticky`, `thingy`, `simple-scan`. (Self-built `neovim` SHALL NOT be purged so re-runs remain idempotent.)
- **Preservation Guard (Linux Mint 27 XApps)**: `xepub`, `clockenstein-*`, `superlight`, and `unfold` SHALL be preserved and NOT removed.

#### Scenario: Running debloat under Cinnamon

- **GIVEN** active desktop environment is `cinnamon`
- **WHEN** `scripts/system/setup-debloat.sh` executes
- **THEN** Celluloid, Velocitty, GNOME Terminal, Hypnotix, Mintchat, Rhythmbox, Sticky, Thingy, Thunderbird, and Simple Scan SHALL be removed
- **AND** `xepub`, `clockenstein-*`, `superlight`, `unfold`, and self-built `neovim` SHALL remain untouched

---

### Requirement: Idempotency and Test Execution Override

The script SHALL:

- Filter candidate removal packages to only those currently installed, or safely ignore non-installed packages without triggering script failure (`set -e`).
- Clean up orphaned dependencies via autoremove (`apt autoremove --purge -y` on Debian, `dnf autoremove -y` on Fedora).
- Honor `DEBLOAT_SKIP_PACKAGE_REMOVAL=1` to allow dry-run and non-destructive unit testing.

#### Scenario: Idempotency on second run

- **GIVEN** all debloat packages have already been removed from the system
- **WHEN** `scripts/system/setup-debloat.sh` executes again
- **THEN** it SHALL exit 0 without error or attempting invalid removals

---

## Scenarios

### Scenario: Full Debloat on Debian GNOME

- **GIVEN** Debian 13 with GNOME
- **WHEN** `scripts/system/setup-debloat.sh` runs
- **THEN** common bloat, debian `gimp`, and GNOME bloatware SHALL be purged via `apt purge`

### Scenario: Full Debloat on Fedora KDE Plasma

- **GIVEN** Fedora 45 with KDE Plasma
- **WHEN** `scripts/system/setup-debloat.sh` runs
- **THEN** common bloat and KDE Plasma bloatware (including `dragon`, `akregator`, `kmail`, `kontact`, `korganizer`) SHALL be removed via `dnf remove`
