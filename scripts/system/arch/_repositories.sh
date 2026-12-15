#!/bin/bash

# Arch Linux-specific repository helper functions (sourced as utility, not executed directly)
source "$(dirname "${BASH_SOURCE[0]}")/../../_utils.sh" 2> /dev/null || source "scripts/_utils.sh" 2> /dev/null || true

add_arch_multilib_repo() {
  local conf="${PACMAN_CONF:-/etc/pacman.conf}"
  if [ ! -f "$conf" ]; then
    return 0
  fi

  if grep -q "^\[multilib\]" "$conf" 2> /dev/null; then
    return 0
  fi

  echo "Enabling multilib repository in $conf..."
  if grep -q "^#[[:space:]]*\[multilib\]" "$conf" 2> /dev/null; then
    sudo sed -i '/^#[[:space:]]*\[multilib\]/{s/^#[[:space:]]*//;n;s/^#[[:space:]]*//}' "$conf"
  else
    cat << 'EOF' | sudo tee -a "$conf" > /dev/null

[multilib]
Include = /etc/pacman.d/mirrorlist
EOF
  fi

  # Sync and upgrade together: syncing alone (-Sy) causes unsupported partial upgrades on Arch
  echo "Updating pacman database and upgrading packages..."
  sudo pacman -Syu --noconfirm
}

install_arch_aur_package() {
  local pkg="${1:-}"
  if [ -z "$pkg" ]; then
    echo "Package name is required for AUR installation." >&2
    return 1
  fi

  if pacman -Q "$pkg" > /dev/null 2>&1; then
    echo "$pkg is already installed from AUR, skipping."
    return 0
  fi

  if command -v yay > /dev/null 2>&1; then
    echo "Installing $pkg from AUR via yay..."
    yay -S --needed --noconfirm "$pkg"
    return $?
  fi

  if command -v paru > /dev/null 2>&1; then
    echo "Installing $pkg from AUR via paru..."
    paru -S --needed --noconfirm "$pkg"
    return $?
  fi

  if [ "$(id -u)" -eq 0 ]; then
    echo "Cannot build AUR package $pkg with makepkg as root." >&2
    return 1
  fi

  echo "Installing $pkg from AUR via makepkg..."
  install_packages build-tools git

  local build_dir
  build_dir="$(mktemp -d)"
  local rc=0
  if git clone --depth 1 "https://aur.archlinux.org/${pkg}.git" "${build_dir}/${pkg}"; then
    (cd "${build_dir}/${pkg}" && makepkg -si --noconfirm) || rc=$?
  else
    rc=1
  fi
  rm -rf "$build_dir"
  return "$rc"
}
