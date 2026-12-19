#!/usr/bin/env bats

# Unit tests for setup-browsers.sh logic and branches

@test "_install_firefox delegates to repo install on Fedora" {
  source /setup/scripts/apps/setup-browsers.sh
  get_distro_id() { echo "fedora"; }
  _install_firefox_repo() {
    echo "called repo install"
    return 0
  }
  run _install_firefox
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called repo install" ]]
}

@test "_install_firefox delegates to repo install on Arch Linux" {
  source /setup/scripts/apps/setup-browsers.sh
  get_distro_id() { echo "arch"; }
  _install_firefox_repo() {
    echo "called repo install"
    return 0
  }
  run _install_firefox
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called repo install" ]]
}

@test "_install_firefox delegates to repo install on Linux Mint and LMDE" {
  source /setup/scripts/apps/setup-browsers.sh
  _install_firefox_repo() {
    echo "called repo install"
    return 0
  }
  get_distro_id() { echo "linuxmint"; }
  run _install_firefox
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called repo install" ]]

  get_distro_id() { echo "lmde"; }
  run _install_firefox
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called repo install" ]]
}

@test "_install_firefox delegates to apt flow on Debian/APT" {
  source /setup/scripts/apps/setup-browsers.sh
  get_distro_id() { echo "debian"; }
  _install_firefox_apt() {
    echo "called apt install"
    return 0
  }
  run _install_firefox
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called apt install" ]]
}

@test "_install_firefox_apt calls add_debian_mozilla_repo and installs firefox" {
  source /setup/scripts/apps/setup-browsers.sh
  _remove_firefox_esr_apt() { return 0; }
  add_debian_mozilla_repo() {
    echo "called add_debian_mozilla_repo"
    return 0
  }
  install_packages() {
    echo "installing packages: $*"
    return 0
  }
  run _install_firefox_apt
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called add_debian_mozilla_repo" ]]
  [[ "$output" =~ "installing packages: firefox firefox-i18n-pt-br" ]]
}

@test "_install_firefox_repo installs firefox and firefox-i18n-pt-br on non-mint distros" {
  source /setup/scripts/apps/setup-browsers.sh
  get_distro_id() { echo "lmde"; }
  install_packages() {
    echo "installing packages: $*"
    return 0
  }
  run _install_firefox_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ "installing packages: firefox firefox-i18n-pt-br" ]]
}

@test "_install_firefox_repo installs firefox and firefox-locale-pt on Linux Mint" {
  source /setup/scripts/apps/setup-browsers.sh
  get_distro_id() { echo "linuxmint"; }
  install_packages() {
    echo "installing packages: $*"
    return 0
  }
  run _install_firefox_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ "installing packages: firefox firefox-locale-pt" ]]
}

@test "_install_firefox skips on openSUSE Tumbleweed" {
  source /setup/scripts/apps/setup-browsers.sh
  get_distro_id() { echo "opensuse-tumbleweed"; }
  run _install_firefox
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Firefox is default on openSUSE Tumbleweed, skipping installation." ]]
}

@test "_install_firefox delegates to openSUSE Leap installer on openSUSE Leap" {
  source /setup/scripts/apps/setup-browsers.sh
  get_distro_id() { echo "opensuse-leap"; }
  _install_firefox_opensuse_leap() {
    echo "called openSUSE Leap firefox install"
    return 0
  }
  run _install_firefox
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called openSUSE Leap firefox install" ]]
}

@test "_install_firefox_opensuse_leap calls add_opensuse_mozilla_repo and installs firefox" {
  source /setup/scripts/apps/setup-browsers.sh
  _remove_firefox_esr_opensuse() { return 0; }
  add_opensuse_mozilla_repo() {
    echo "called add_opensuse_mozilla_repo"
    return 0
  }
  install_packages() {
    echo "installing packages: $*"
    return 0
  }
  run _install_firefox_opensuse_leap
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called add_opensuse_mozilla_repo" ]]
  [[ "$output" =~ "installing packages: firefox firefox-i18n-pt-br" ]]
}

@test "_install_firefox fails when distribution is unsupported" {
  source /setup/scripts/apps/setup-browsers.sh
  get_distro_id() { echo "unknown-distro"; return 1; }
  run _install_firefox
  [ "$status" -eq 1 ]
  [[ "$output" =~ "Unsupported distribution" ]]
}

@test "_install_google_chrome configures repo and installs google-chrome on Debian, Linux Mint, and LMDE" {
  source /setup/scripts/apps/setup-browsers.sh
  add_debian_chrome_repo() {
    echo "called add_debian_chrome_repo"
    return 0
  }
  install_packages() {
    echo "installing package: $*"
    return 0
  }

  local target_distro
  for target_distro in debian linuxmint lmde; do
    get_distro_id() { echo "$target_distro"; }
    run _install_google_chrome
    [ "$status" -eq 0 ]
    [[ "$output" =~ "called add_debian_chrome_repo" ]]
    [[ "$output" =~ "installing package: google-chrome" ]]
  done
}

@test "_install_google_chrome configures repo and installs google-chrome on Fedora" {
  source /setup/scripts/apps/setup-browsers.sh
  get_distro_id() { echo "fedora"; }
  add_fedora_chrome_repo() {
    echo "called add_fedora_chrome_repo"
    return 0
  }
  install_packages() {
    echo "installing package: $*"
    return 0
  }
  run _install_google_chrome
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called add_fedora_chrome_repo" ]]
  [[ "$output" =~ "installing package: google-chrome" ]]
}

@test "_install_google_chrome configures repo and installs google-chrome on openSUSE" {
  source /setup/scripts/apps/setup-browsers.sh
  add_opensuse_chrome_repo() {
    echo "called add_opensuse_chrome_repo"
    return 0
  }
  install_packages() {
    echo "installing package: $*"
    return 0
  }

  get_distro_id() { echo "opensuse-tumbleweed"; }
  run _install_google_chrome
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called add_opensuse_chrome_repo" ]]
  [[ "$output" =~ "installing package: google-chrome" ]]

  get_distro_id() { echo "opensuse-leap"; }
  run _install_google_chrome
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called add_opensuse_chrome_repo" ]]
  [[ "$output" =~ "installing package: google-chrome" ]]
}

@test "_install_google_chrome installs google-chrome from AUR on Arch Linux" {
  source /setup/scripts/apps/setup-browsers.sh
  get_distro_id() { echo "arch"; }
  install_arch_aur_package() {
    echo "installing AUR package: $*"
    return 0
  }
  run _install_google_chrome
  [ "$status" -eq 0 ]
  [[ "$output" =~ "installing AUR package: google-chrome" ]]
}

@test "_install_google_chrome fails when distribution is unsupported" {
  source /setup/scripts/apps/setup-browsers.sh
  get_distro_id() { echo "unknown-distro"; return 1; }
  run _install_google_chrome
  [ "$status" -eq 1 ]
  [[ "$output" =~ "Unsupported distribution" ]]
}

@test "main executes successfully and calls both google chrome and firefox installers" {
  source /setup/scripts/apps/setup-browsers.sh
  _install_google_chrome() { echo "called google chrome install"; return 0; }
  _install_firefox() { echo "called firefox install"; return 0; }
  run main
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Setting up browsers..." ]]
  [[ "$output" =~ "called google chrome install" ]]
  [[ "$output" =~ "called firefox install" ]]
  [[ "$output" =~ "setup-browsers complete" ]]
}
