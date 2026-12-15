#!/usr/bin/env bats
# shellcheck disable=SC2218

# Unit tests for scripts/system/arch/_repositories.sh utility functions

setup() {
  source /setup/scripts/system/arch/_repositories.sh
}

@test "add_arch_multilib_repo skips when pacman.conf does not exist" {
  export PACMAN_CONF="/tmp/nonexistent-pacman-$$.conf"
  run add_arch_multilib_repo
  [ "$status" -eq 0 ]
}

@test "add_arch_multilib_repo skips when [multilib] is already enabled" {
  export PACMAN_CONF="/tmp/pacman-multilib-$$.conf"
  cat << 'EOF' > "$PACMAN_CONF"
[core]
Include = /etc/pacman.d/mirrorlist

[multilib]
Include = /etc/pacman.d/mirrorlist
EOF
  run add_arch_multilib_repo
  rm -f "$PACMAN_CONF"
  [ "$status" -eq 0 ]
  [[ ! "$output" =~ "Enabling multilib repository" ]]
}

@test "add_arch_multilib_repo uncomments [multilib] and updates pacman database" {
  export PACMAN_CONF="/tmp/pacman-commented-$$.conf"
  cat << 'EOF' > "$PACMAN_CONF"
[core]
Include = /etc/pacman.d/mirrorlist

#[multilib]
#Include = /etc/pacman.d/mirrorlist
EOF
  sudo() {
    "$@"
  }
  pacman() {
    echo "called pacman with: $*"
    return 0
  }
  run add_arch_multilib_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Enabling multilib repository" ]]
  [[ "$output" =~ "called pacman with: -Syu --noconfirm" ]]
  grep -q "^\[multilib\]" "$PACMAN_CONF"
  grep -q "^Include = /etc/pacman.d/mirrorlist" "$PACMAN_CONF"
  rm -f "$PACMAN_CONF"
}

@test "add_arch_multilib_repo appends [multilib] when section is missing from pacman.conf" {
  export PACMAN_CONF="/tmp/pacman-missing-$$.conf"
  cat << 'EOF' > "$PACMAN_CONF"
[core]
Include = /etc/pacman.d/mirrorlist
EOF
  sudo() {
    "$@"
  }
  pacman() {
    echo "called pacman with: $*"
    return 0
  }
  run add_arch_multilib_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Enabling multilib repository" ]]
  [[ "$output" =~ "called pacman with: -Syu --noconfirm" ]]
  grep -q "^\[multilib\]" "$PACMAN_CONF"
  grep -q "^Include = /etc/pacman.d/mirrorlist" "$PACMAN_CONF"
  rm -f "$PACMAN_CONF"
}

@test "install_arch_aur_package fails when package name is missing" {
  run install_arch_aur_package
  [ "$status" -eq 1 ]
  [[ "$output" =~ "Package name is required" ]]
}

@test "install_arch_aur_package skips when package is already installed" {
  pacman() {
    if [ "$1" = "-Q" ] && [ "$2" = "google-chrome" ]; then
      return 0
    fi
    return 1
  }

  run install_arch_aur_package google-chrome
  [ "$status" -eq 0 ]
  [[ "$output" =~ "already installed from AUR, skipping" ]]
}

@test "install_arch_aur_package uses yay when available" {
  pacman() { return 1; }
  command() {
    if [ "$1" = "-v" ] && [ "$2" = "yay" ]; then return 0; fi
    if [ "$1" = "-v" ] && [ "$2" = "paru" ]; then return 1; fi
    builtin command "$@"
  }
  yay() {
    echo "called yay: $*"
    return 0
  }

  run install_arch_aur_package google-chrome
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called yay: -S --needed --noconfirm google-chrome" ]]
}

@test "install_arch_aur_package uses paru when yay is absent and paru is available" {
  pacman() { return 1; }
  command() {
    if [ "$1" = "-v" ] && [ "$2" = "yay" ]; then return 1; fi
    if [ "$1" = "-v" ] && [ "$2" = "paru" ]; then return 0; fi
    builtin command "$@"
  }
  paru() {
    echo "called paru: $*"
    return 0
  }

  run install_arch_aur_package google-chrome
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called paru: -S --needed --noconfirm google-chrome" ]]
}

@test "install_arch_aur_package fails when running as root without AUR helper" {
  pacman() { return 1; }
  command() {
    if [ "$1" = "-v" ] && { [ "$2" = "yay" ] || [ "$2" = "paru" ]; }; then return 1; fi
    builtin command "$@"
  }
  id() { echo "0"; }

  run install_arch_aur_package google-chrome
  [ "$status" -eq 1 ]
  [[ "$output" =~ "Cannot build AUR package google-chrome with makepkg as root" ]]
}

@test "install_arch_aur_package builds from AUR via git clone and makepkg when no helper exists" {
  pacman() { return 1; }
  command() {
    if [ "$1" = "-v" ] && { [ "$2" = "yay" ] || [ "$2" = "paru" ]; }; then return 1; fi
    builtin command "$@"
  }
  id() { echo "1000"; }
  install_packages() {
    echo "installed deps: $*"
    return 0
  }
  git() {
    echo "git $*"
    mkdir -p "$5"
    return 0
  }
  makepkg() {
    echo "makepkg $*"
    return 0
  }

  run install_arch_aur_package google-chrome
  [ "$status" -eq 0 ]
  [[ "$output" =~ "installed deps: build-tools git" ]]
  [[ "$output" =~ "https://aur.archlinux.org/google-chrome.git" ]]
  [[ "$output" =~ "makepkg -si --noconfirm" ]]
}
