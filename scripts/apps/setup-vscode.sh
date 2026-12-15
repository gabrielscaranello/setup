#!/bin/bash

set -euo pipefail

# Follow project conventions: source utility helpers and use private functions
source "scripts/_utils.sh" 2> /dev/null || true

_install_vscode() {
  local distro
  distro="$(require_supported_distro)" || return 1

  case "$distro" in
    debian | linuxmint | lmde)
      declare -F add_debian_vscode_repo > /dev/null 2>&1 || source "scripts/system/debian/_repositories.sh" 2> /dev/null || true
      add_debian_vscode_repo
      echo "Installing Visual Studio Code..."
      install_packages vscode
      ;;
    fedora)
      declare -F add_fedora_vscode_repo > /dev/null 2>&1 || source "scripts/system/fedora/_repositories.sh" 2> /dev/null || true
      add_fedora_vscode_repo
      echo "Installing Visual Studio Code..."
      install_packages vscode
      ;;
    opensuse*)
      declare -F add_opensuse_vscode_repo > /dev/null 2>&1 || source "scripts/system/opensuse/_repositories.sh" 2> /dev/null || true
      add_opensuse_vscode_repo
      echo "Installing Visual Studio Code..."
      install_packages vscode
      ;;
    arch)
      declare -F install_arch_aur_package > /dev/null 2>&1 || source "scripts/system/arch/_repositories.sh" 2> /dev/null || true
      echo "Installing Visual Studio Code from AUR..."
      install_arch_aur_package visual-studio-code-bin
      ;;
  esac

  if command -v update-desktop-database > /dev/null 2>&1; then
    sudo update-desktop-database /usr/share/applications 2> /dev/null || true
  fi
}

main() {
  echo "Setting up Visual Studio Code..."
  _install_vscode
  echo "setup-vscode complete"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
