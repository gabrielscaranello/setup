#!/usr/bin/env bats
# shellcheck disable=SC2218,SC2030,SC2031,SC2317

# Unit tests for setup-debloat.sh logic and distro/DE branches

setup() {
  source /setup/scripts/system/setup-debloat.sh
}

@test "_filter_installed_debian filters packages matching dpkg install status" {
  dpkg() {
    if [ "$2" = "installed-pkg" ]; then
      echo "Status: install ok installed"
      return 0
    fi
    return 1
  }

  run _filter_installed_debian "installed-pkg" "missing-pkg"
  [ "$status" -eq 0 ]
  [ "$output" = "installed-pkg" ]
}

@test "_filter_installed_debian expands wildcard patterns using dpkg-query" {
  dpkg-query() {
    if [[ "$*" =~ "wildcard-pkg*" ]]; then
      echo "wildcard-pkg-1 install ok installed"
      echo "wildcard-pkg-2 install ok installed"
      return 0
    fi
    return 1
  }

  run _filter_installed_debian "wildcard-pkg*"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "wildcard-pkg-1" ]]
  [[ "$output" =~ "wildcard-pkg-2" ]]
}

@test "_filter_installed_fedora filters packages matching rpm -q" {
  get_distro_id() { echo "fedora"; }
  rpm() {
    if [ "$2" = "installed-pkg" ]; then
      return 0
    fi
    return 1
  }

  run _filter_installed_fedora "installed-pkg" "missing-pkg"
  [ "$status" -eq 0 ]
  [ "$output" = "installed-pkg" ]
}

@test "_debloat_debian skips when DEBLOAT_SKIP_PACKAGE_REMOVAL is set" {
  get_desktop_environment() { echo "gnome"; }
  DEBLOAT_SKIP_PACKAGE_REMOVAL=1 run _debloat_debian
  [ "$status" -eq 0 ]
  [[ "$output" =~ "DEBLOAT_SKIP_PACKAGE_REMOVAL is active" ]]
}

@test "_debloat_debian purges packages on GNOME when installed" {
  get_desktop_environment() { echo "gnome"; }
  _filter_installed_debian() {
    echo "totem libreoffice-core gimp"
  }
  sudo() {
    echo "sudo $*"
    return 0
  }

  run _debloat_debian
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Purging unused Debian packages: totem libreoffice-core gimp" ]]
  [[ "$output" =~ "sudo apt purge -y totem libreoffice-core gimp" ]]
  [[ "$output" =~ "sudo apt autoremove --purge -y" ]]
}

@test "_debloat_debian purges packages on KDE Plasma when installed" {
  get_desktop_environment() { echo "plasma"; }
  _filter_installed_debian() {
    local args="$*"
    [[ "$args" =~ "akregator" ]]
    [[ "$args" =~ "kmail" ]]
    [[ "$args" =~ "korganizer" ]]
    [[ "$args" =~ "kontact" ]]
    [[ "$args" =~ "kdepim" ]]
    [[ "$args" =~ "elisa" ]]
    [[ "$args" =~ "kmahjongg" ]]
    [[ "$args" =~ "kleopatra" ]]
    [[ "$args" =~ "kaddressbook" ]]
    [[ "$args" =~ "kwrite" ]]
    [[ "$args" =~ "skanpage" ]]
    [[ ! "$args" =~ "qrca" ]]
    echo "dragonplayer juk konsole akregator kmail korganizer kontact"
  }
  sudo() {
    echo "sudo $*"
    return 0
  }

  run _debloat_debian
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Purging unused Debian packages: dragonplayer juk konsole akregator kmail korganizer kontact" ]]
  [[ "$output" =~ "sudo apt purge -y dragonplayer juk konsole akregator kmail korganizer kontact" ]]
}

@test "_debloat_debian purges packages on Cinnamon including velocitty and preserves Mint 27 XApps" {
  get_desktop_environment() { echo "cinnamon"; }
  _filter_installed_debian() {
    local args="$*"
    [[ "$args" =~ "rhythmbox" ]]
    [[ "$args" =~ "celluloid" ]]
    [[ "$args" =~ "hypnotix" ]]
    [[ "$args" =~ "mintchat" ]]
    [[ "$args" =~ "gnome-terminal" ]]
    [[ "$args" =~ "velocitty" ]]
    [[ ! "$args" =~ "neovim" ]]
    [[ ! "$args" =~ "xepub" ]]
    [[ ! "$args" =~ "clockenstein" ]]
    [[ ! "$args" =~ "superlight" ]]
    [[ ! "$args" =~ "unfold" ]]
    echo "rhythmbox celluloid hypnotix mintchat velocitty"
  }
  sudo() {
    echo "sudo $*"
    return 0
  }

  run _debloat_debian
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Purging unused Debian packages: rhythmbox celluloid hypnotix mintchat velocitty" ]]
  [[ "$output" =~ "sudo apt purge -y rhythmbox celluloid hypnotix mintchat velocitty" ]]
  [[ "$output" =~ "sudo apt autoremove --purge -y" ]]
}

@test "_debloat_debian handles no installed packages gracefully" {
  get_desktop_environment() { echo "gnome"; }
  _filter_installed_debian() {
    echo ""
  }

  run _debloat_debian
  [ "$status" -eq 0 ]
  [[ "$output" =~ "No unused Debian packages found to remove." ]]
}

@test "_debloat_fedora skips when DEBLOAT_SKIP_PACKAGE_REMOVAL is set" {
  get_desktop_environment() { echo "gnome"; }
  DEBLOAT_SKIP_PACKAGE_REMOVAL=1 run _debloat_fedora
  [ "$status" -eq 0 ]
  [[ "$output" =~ "DEBLOAT_SKIP_PACKAGE_REMOVAL is active" ]]
}

@test "_debloat_fedora removes packages on GNOME when installed" {
  _get_package_manager() { echo "dnf"; }
  get_desktop_environment() { echo "gnome"; }
  _filter_installed_fedora() {
    echo "totem decibels mediawriter"
  }
  sudo() {
    echo "sudo $*"
    return 0
  }

  run _debloat_fedora
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Removing unused Fedora packages: totem decibels mediawriter" ]]
  [[ "$output" =~ "sudo dnf remove -y totem decibels mediawriter" ]]
  [[ "$output" =~ "sudo dnf autoremove -y" ]]
}

@test "_debloat_fedora removes packages on KDE Plasma when installed" {
  _get_package_manager() { echo "dnf"; }
  get_desktop_environment() { echo "plasma"; }
  _filter_installed_fedora() {
    local args="$*"
    [[ "$args" =~ "akregator" ]]
    [[ "$args" =~ "kmail" ]]
    [[ "$args" =~ "korganizer" ]]
    [[ "$args" =~ "kontact" ]]
    [[ "$args" =~ "kdepim" ]]
    [[ "$args" =~ "kmahjongg" ]]
    [[ "$args" =~ "kmines" ]]
    [[ "$args" =~ "kpat" ]]
    [[ "$args" =~ "neochat" ]]
    [[ "$args" =~ "kamoso" ]]
    [[ "$args" =~ "elisa-player" ]]
    [[ "$args" =~ "kolourpaint" ]]
    [[ "$args" =~ "kaddressbook" ]]
    [[ "$args" =~ "qrca" ]]
    [[ "$args" =~ "krdc" ]]
    [[ "$args" =~ "krfb" ]]
    [[ "$args" =~ "akonadi-import-wizard" ]]
    [[ "$args" =~ "kcharselect" ]]
    [[ "$args" =~ "kjournald" ]]
    [[ "$args" =~ "kdebugsettings" ]]
    [[ "$args" =~ "kwalletmanager5" ]]
    [[ "$args" =~ "kleopatra" ]]
    [[ "$args" =~ "kwrite" ]]
    [[ "$args" =~ "mediawriter" ]]
    [[ "$args" =~ "skanpage" ]]
    echo "dragon juk konsole akregator kmail korganizer kontact"
  }
  sudo() {
    echo "sudo $*"
    return 0
  }

  run _debloat_fedora
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Removing unused Fedora packages: dragon juk konsole akregator kmail korganizer kontact" ]]
  [[ "$output" =~ "sudo dnf remove -y dragon juk konsole akregator kmail korganizer kontact" ]]
}

@test "_debloat_fedora handles no installed packages gracefully" {
  get_desktop_environment() { echo "gnome"; }
  _filter_installed_fedora() {
    echo ""
  }

  run _debloat_fedora
  [ "$status" -eq 0 ]
  [[ "$output" =~ "No unused Fedora packages found to remove." ]]
}

@test "_filter_installed_opensuse filters packages matching rpm -q" {
  get_distro_id() { echo "opensuse-tumbleweed"; }
  rpm() {
    if [ "$2" = "installed-pkg" ]; then
      return 0
    fi
    return 1
  }

  run _filter_installed_opensuse "installed-pkg" "missing-pkg"
  [ "$status" -eq 0 ]
  [ "$output" = "installed-pkg" ]
}

@test "_debloat_opensuse skips when DEBLOAT_SKIP_PACKAGE_REMOVAL is set" {
  get_desktop_environment() { echo "gnome"; }
  DEBLOAT_SKIP_PACKAGE_REMOVAL=1 run _debloat_opensuse
  [ "$status" -eq 0 ]
  [[ "$output" =~ "DEBLOAT_SKIP_PACKAGE_REMOVAL is active" ]]
}

@test "_debloat_opensuse removes and locks packages on GNOME when installed" {
  _get_package_manager() { echo "zypper"; }
  get_desktop_environment() { echo "gnome"; }
  _filter_installed_opensuse() {
    local args="$*"
    [[ "$args" =~ "dconf-editor" ]]
    [[ "$args" =~ "gnome-console" ]]
    [[ "$args" =~ "gnome-packagekit" ]]
    [[ "$args" =~ "patterns-gnome-gnome_games" ]]
    [[ "$args" =~ "patterns-desktop-multimedia" ]]
    [[ "$args" =~ "patterns-office-office" ]]
    [[ "$args" =~ "opensuse-welcome" ]]
    [[ "$args" =~ "opensuse-welcome-launcher" ]]
    [[ "$args" =~ "vim" ]]
    [[ "$args" =~ "lftp" ]]
    [[ "$args" =~ "gimp" ]]
    echo "totem libreoffice transmission dconf-editor gnome-console"
  }
  sudo() {
    echo "sudo $*"
    return 0
  }

  run _debloat_opensuse
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Removing unused openSUSE packages: totem libreoffice transmission dconf-editor gnome-console" ]]
  [[ "$output" =~ "sudo zypper --non-interactive remove -u totem libreoffice transmission dconf-editor gnome-console" ]]
  [[ "$output" =~ "Locking removed openSUSE packages to prevent reinstallation: totem libreoffice transmission dconf-editor gnome-console" ]]
  [[ "$output" =~ "sudo zypper --non-interactive addlock totem libreoffice transmission dconf-editor gnome-console" ]]
}

@test "_debloat_opensuse removes and locks packages on KDE Plasma when installed" {
  _get_package_manager() { echo "zypper"; }
  get_desktop_environment() { echo "plasma"; }
  _filter_installed_opensuse() {
    local args="$*"
    [[ "$args" =~ "akregator" ]]
    [[ "$args" =~ "kmail" ]]
    [[ "$args" =~ "korganizer" ]]
    [[ "$args" =~ "kontact" ]]
    [[ "$args" =~ "kdepim" ]]
    [[ "$args" =~ "elisa" ]]
    [[ "$args" =~ "kmahjongg" ]]
    [[ "$args" =~ "kleopatra" ]]
    [[ "$args" =~ "kwrite" ]]
    [[ "$args" =~ "skanpage" ]]
    [[ ! "$args" =~ "qrca" ]]
    [[ "$args" =~ "feh" ]]
    [[ "$args" =~ "icewm" ]]
    [[ "$args" =~ "patterns-kde-kde_games" ]]
    [[ "$args" =~ "patterns-kde-kde_multimedia" ]]
    [[ "$args" =~ "patterns-kde-kde_office" ]]
    [[ "$args" =~ "patterns-kde-kde_pim" ]]
    [[ "$args" =~ "patterns-kde-kde_utilities" ]]
    [[ "$args" =~ "patterns-desktop-multimedia" ]]
    [[ "$args" =~ "patterns-office-office" ]]
    [[ "$args" =~ "opensuse-welcome" ]]
    [[ "$args" =~ "opensuse-welcome-launcher" ]]
    [[ "$args" =~ "vim" ]]
    [[ "$args" =~ "lftp" ]]
    [[ "$args" =~ "gimp" ]]
    echo "dragonplayer juk konsole akregator kmail korganizer kontact feh icewm patterns-kde-kde_games"
  }
  sudo() {
    echo "sudo $*"
    return 0
  }

  run _debloat_opensuse
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Removing unused openSUSE packages: dragonplayer juk konsole akregator kmail korganizer kontact feh icewm patterns-kde-kde_games" ]]
  [[ "$output" =~ "sudo zypper --non-interactive remove -u dragonplayer juk konsole akregator kmail korganizer kontact feh icewm patterns-kde-kde_games" ]]
  [[ "$output" =~ "Locking removed openSUSE packages to prevent reinstallation: dragonplayer juk konsole akregator kmail korganizer kontact feh icewm patterns-kde-kde_games" ]]
  [[ "$output" =~ "sudo zypper --non-interactive addlock dragonplayer juk konsole akregator kmail korganizer kontact feh icewm patterns-kde-kde_games" ]]
}

@test "_debloat_opensuse handles no installed packages gracefully" {
  get_desktop_environment() { echo "gnome"; }
  _filter_installed_opensuse() {
    echo ""
  }

  run _debloat_opensuse
  [ "$status" -eq 0 ]
  [[ "$output" =~ "No unused openSUSE packages found to remove." ]]
}

@test "main delegates to _debloat_debian on debian" {
  get_distro_id() { echo "debian"; }
  _debloat_debian() { echo "called debloat debian"; return 0; }

  run main
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called debloat debian" ]]
  [[ "$output" =~ "setup-debloat complete" ]]
}

@test "main delegates to _debloat_debian on linuxmint" {
  get_distro_id() { echo "linuxmint"; }
  _debloat_debian() { echo "called debloat debian"; return 0; }

  run main
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called debloat debian" ]]
  [[ "$output" =~ "setup-debloat complete" ]]
}

@test "main delegates to _debloat_debian on lmde" {
  get_distro_id() { echo "lmde"; }
  _debloat_debian() { echo "called debloat debian"; return 0; }

  run main
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called debloat debian" ]]
  [[ "$output" =~ "setup-debloat complete" ]]
}

@test "main delegates to _debloat_fedora on fedora" {
  get_distro_id() { echo "fedora"; }
  _debloat_fedora() { echo "called debloat fedora"; return 0; }

  run main
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called debloat fedora" ]]
  [[ "$output" =~ "setup-debloat complete" ]]
}

@test "main delegates to _debloat_opensuse on opensuse-leap and opensuse-tumbleweed" {
  get_distro_id() { echo "opensuse-leap"; }
  _debloat_opensuse() { echo "called debloat opensuse"; return 0; }

  run main
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called debloat opensuse" ]]
  [[ "$output" =~ "setup-debloat complete" ]]

  get_distro_id() { echo "opensuse-tumbleweed"; }
  run main
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called debloat opensuse" ]]
  [[ "$output" =~ "setup-debloat complete" ]]
}

@test "main cleanly bypasses debloat on arch" {
  get_distro_id() { echo "arch"; }

  run main
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Arch Linux is minimal by default; debloat is not needed." ]]
  [[ "$output" =~ "setup-debloat complete" ]]
}

@test "main fails on unsupported distribution" {
  get_distro_id() { echo "unknown_distro"; }

  run main
  [ "$status" -eq 1 ]
  [[ "$output" =~ "Unsupported distribution for debloat: unknown_distro" ]]
}
