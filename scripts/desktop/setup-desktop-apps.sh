#!/bin/bash
set -euo pipefail

source "scripts/_utils.sh" 2> /dev/null || true

_should_skip_package_install() {
  if [ "${DESKTOP_APPS_SKIP_PACKAGE_INSTALL:-0}" = "1" ]; then
    echo "DESKTOP_APPS_SKIP_PACKAGE_INSTALL is active. Skipping package installation step."
    return 0
  fi
  return 1
}

_install_plasma_apps() {
  echo "Installing KDE Plasma desktop applications..."
  _should_skip_package_install && return 0
  install_packages \
    dolphin dolphin-plugins \
    ark gwenview okular \
    kalk plasma-systemmonitor filelight \
    partitionmanager ghostwriter \
    kde-gtk-config kdeconnect kweather \
    vlc
}

_install_gnome_apps() {
  echo "Installing GNOME desktop applications..."
  _should_skip_package_install && return 0
  install_packages \
    nautilus sushi \
    file-roller loupe papers \
    gnome-calculator gnome-system-monitor baobab \
    gnome-disk-utility gnome-text-editor \
    gnome-tweaks gnome-weather \
    extension-manager \
    vlc

  local distro
  distro="$(get_distro_id 2> /dev/null || echo "unknown")"
  case "$distro" in
    debian | fedora)
      echo "Installing Extension Manager via Flatpak on $distro..."
      install_flatpak_app "com.mattjakeman.ExtensionManager" "Extension Manager"
      ;;
  esac
}

_install_cinnamon_apps() {
  echo "Installing Cinnamon desktop applications..."
  _should_skip_package_install && return 0

  local distro
  distro="$(get_distro_id 2> /dev/null || echo "unknown")"

  case "$distro" in
    linuxmint)
      # Linux Mint 27 ships native Unfold (archive manager) and Superlight (system/storage monitor)
      install_packages \
        gnome-calculator gnome-disk-utility \
        vlc
      ;;
    *)
      install_packages \
        file-roller nemo-fileroller \
        gnome-calculator gnome-disk-utility baobab \
        vlc
      ;;
  esac
}

main() {
  local de
  if [ -t 0 ]; then
    de="$(ensure_desktop_environment "Selecione o Desktop Environment para instalar os aplicativos:")"
  else
    de="$(get_desktop_environment)"
    if [ "$de" != "unknown" ]; then
      save_desktop_environment "$de"
    fi
  fi

  case "$de" in
    plasma)
      echo "Configuring applications for KDE Plasma..."
      _install_plasma_apps
      ;;
    gnome)
      echo "Configuring applications for GNOME..."
      _install_gnome_apps
      ;;
    cinnamon)
      echo "Configuring applications for Cinnamon..."
      _install_cinnamon_apps
      ;;
    *)
      echo "Desktop environment not recognized ($de), skipping desktop applications setup."
      return 0
      ;;
  esac

  echo "setup-desktop-apps complete"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
