#!/bin/bash

# Debian-specific repository helper functions (sourced as utility, not executed directly)
source "$(dirname "${BASH_SOURCE[0]}")/../../_utils.sh" 2> /dev/null || source "scripts/_utils.sh" 2> /dev/null || true

get_debian_codename() {
  local codename
  codename="$(get_os_release_field DEBIAN_CODENAME)"
  if [ -z "$codename" ]; then
    codename="$(get_os_release_field VERSION_CODENAME)"
  fi
  if [ -n "$codename" ]; then
    echo "$codename"
    return 0
  fi

  if command -v lsb_release > /dev/null 2>&1; then
    lsb_release -cs 2> /dev/null && return 0
  fi

  # Fallback to trixie if detection fails
  echo "trixie"
}

is_debian_testing() {
  local codename="${1:-$(get_debian_codename)}"
  case "$codename" in
    forky | testing | sid | unstable)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

_is_debian_backports_configured() {
  local codename="${1:-$(get_debian_codename)}"
  local sources_list="/etc/apt/sources.list"
  local sources_d="/etc/apt/sources.list.d"

  if [ -f "$sources_list" ] && grep -Eq "^deb[[:space:]]+.*[[:space:]]+${codename}-backports[[:space:]]+" "$sources_list" 2> /dev/null; then
    return 0
  fi

  if [ -d "$sources_d" ] && grep -Erq "^deb[[:space:]]+.*[[:space:]]+${codename}-backports[[:space:]]+" "$sources_d" 2> /dev/null; then
    return 0
  fi

  return 1
}

add_debian_backports_repo() {
  if ! is_distro debian && ! is_distro lmde; then
    echo "Current distribution is not Debian/LMDE, skipping Debian backports."
    return 0
  fi

  local codename
  codename="$(get_debian_codename)"

  if is_debian_testing "$codename"; then
    echo "Debian testing/unstable ($codename) does not use backports, skipping."
    return 0
  fi

  local backports_file="/etc/apt/sources.list.d/backports.list"

  if _is_debian_backports_configured "$codename"; then
    echo "Debian backports repository (${codename}-backports) is already configured, skipping."
    return 0
  fi

  echo "Configuring Debian backports repository for codename '${codename}'..."
  sudo mkdir -p /etc/apt/sources.list.d
  sudo tee "$backports_file" > /dev/null << EOF
deb http://deb.debian.org/debian ${codename}-backports main contrib non-free non-free-firmware
EOF

  echo "Updating APT package cache..."
  sudo apt update -qq
}

add_debian_vscode_repo() {
  local keyring_path="${APT_VSCODE_KEYRING:-/usr/share/keyrings/microsoft.gpg}"
  local sources_path="${APT_VSCODE_SOURCES:-/etc/apt/sources.list.d/vscode.sources}"
  local legacy_list_path="${APT_VSCODE_LEGACY_LIST:-/etc/apt/sources.list.d/vscode.list}"
  local gpg_key_url="https://packages.microsoft.com/keys/microsoft.asc"

  if [ -f "$sources_path" ] && [ -f "$keyring_path" ]; then
    echo "Visual Studio Code repository already configured on Debian, skipping."
    return 0
  fi

  echo "Configuring Visual Studio Code repository for APT..."
  sudo install -d -m 0755 "$(dirname "$keyring_path")" "$(dirname "$sources_path")"

  if ! command -v gpg > /dev/null 2>&1; then
    echo "Installing gnupg for GPG keyring management..."
    sudo apt update -qq || true
    install_packages gnupg 2> /dev/null || true
  fi

  local gpg_key
  gpg_key="$(fetch_url_required "$gpg_key_url")" || return 1
  echo "$gpg_key" | gpg --dearmor | sudo tee "$keyring_path" > /dev/null

  cat << EOF_SOURCES | sudo tee "$sources_path" > /dev/null
Types: deb
URIs: https://packages.microsoft.com/repos/code
Suites: stable
Components: main
Architectures: amd64 arm64 armhf
Signed-By: $keyring_path
EOF_SOURCES

  if [ -f "$legacy_list_path" ]; then
    sudo rm -f "$legacy_list_path"
  fi

  # Prevent the code package postinst from prompting or adding a duplicate legacy .list file
  if command -v debconf-set-selections > /dev/null 2>&1; then
    echo "code code/add-microsoft-repo boolean false" | sudo debconf-set-selections 2> /dev/null || true
  fi

  sudo apt update -qq
}

add_debian_chrome_repo() {
  local keyring_path="${APT_CHROME_KEYRING:-/usr/share/keyrings/google-chrome.gpg}"
  local sources_path="${APT_CHROME_SOURCES:-/etc/apt/sources.list.d/google-chrome.sources}"
  local legacy_list_path="${APT_CHROME_LEGACY_LIST:-/etc/apt/sources.list.d/google-chrome.list}"
  local default_conf_path="${APT_CHROME_DEFAULT:-/etc/default/google-chrome}"
  local gpg_key_url="https://dl.google.com/linux/linux_signing_key.pub"

  if [ -f "$sources_path" ] && [ -f "$keyring_path" ]; then
    echo "Google Chrome repository already configured on Debian, skipping."
    return 0
  fi

  echo "Configuring Google Chrome repository for APT..."
  sudo install -d -m 0755 "$(dirname "$keyring_path")" "$(dirname "$sources_path")" "$(dirname "$default_conf_path")"

  if ! command -v gpg > /dev/null 2>&1; then
    echo "Installing gnupg for GPG keyring management..."
    sudo apt update -qq || true
    install_packages gnupg 2> /dev/null || true
  fi

  local gpg_key
  gpg_key="$(fetch_url_required "$gpg_key_url")" || return 1
  echo "$gpg_key" | gpg --dearmor | sudo tee "$keyring_path" > /dev/null

  cat << EOF_SOURCES | sudo tee "$sources_path" > /dev/null
Types: deb
URIs: https://dl.google.com/linux/chrome/deb/
Suites: stable
Components: main
Architectures: amd64
Signed-By: $keyring_path
EOF_SOURCES

  if [ -f "$legacy_list_path" ]; then
    sudo rm -f "$legacy_list_path"
  fi

  # Prevent google-chrome-stable postinst from creating a duplicate legacy .list file
  cat << 'EOF_DEFAULT' | sudo tee "$default_conf_path" > /dev/null
repo_add_once="false"
repo_reenable_on_distupgrade="true"
EOF_DEFAULT

  sudo apt update -qq
}

add_debian_mozilla_repo() {
  if ! is_distro debian; then
    echo "Current distribution is not Debian, skipping Debian Mozilla repo."
    return 0
  fi

  local keyring_path="${APT_MOZILLA_KEYRING:-/etc/apt/keyrings/packages.mozilla.org.asc}"
  local sources_path="${APT_MOZILLA_SOURCES:-/etc/apt/sources.list.d/mozilla.sources}"
  local preferences_path="${APT_MOZILLA_PREFERENCES:-/etc/apt/preferences.d/mozilla}"
  local repo_url="https://packages.mozilla.org/apt"

  if [ -f "$sources_path" ] && [ -f "$keyring_path" ]; then
    echo "Mozilla repository already configured, skipping."
    return 0
  fi

  echo "Configuring Mozilla repository for APT..."
  sudo install -d -m 0755 "$(dirname "$keyring_path")" "$(dirname "$sources_path")"

  local signing_key
  signing_key="$(fetch_url_required "${repo_url}/repo-signing-key.gpg")" || return 1
  echo "$signing_key" | sudo tee "$keyring_path" > /dev/null

  cat << EOF_SOURCES | sudo tee "$sources_path" > /dev/null
Types: deb
URIs: ${repo_url}
Suites: mozilla
Components: main
Signed-By: $keyring_path
EOF_SOURCES

  echo "Setting APT pinning priority for Mozilla repository..."
  sudo install -d -m 0755 "$(dirname "$preferences_path")"
  cat << EOF_PIN | sudo tee "$preferences_path" > /dev/null
Package: *
Pin: origin packages.mozilla.org
Pin-Priority: 1000
EOF_PIN

  sudo apt update -qq
}

add_debian_nonfree_repo() {
  if ! is_distro debian && ! is_distro lmde; then
    echo "Current distribution is not Debian/LMDE, skipping Debian non-free repo."
    return 0
  fi

  local sources_list="${APT_SOURCES_LIST:-/etc/apt/sources.list}"
  local debian_sources="${APT_DEBIAN_SOURCES:-/etc/apt/sources.list.d/debian.sources}"

  echo "Ensuring Debian contrib, non-free, and non-free-firmware components are accessible..."
  if [ -f "$debian_sources" ]; then
    if ! grep -Eq "^Components:.*contrib" "$debian_sources" 2> /dev/null || ! grep -Eq "^Components:.*non-free-firmware" "$debian_sources" 2> /dev/null; then
      local component
      for component in contrib non-free non-free-firmware; do
        sudo sed -i "/^Components:/ { /[[:space:]]${component}\([[:space:]]\|\$\)/! s/\$/ ${component}/ }" "$debian_sources" 2> /dev/null || true
      done
      sudo apt update -qq 2> /dev/null || true
    fi
  elif [ -f "$sources_list" ]; then
    if ! grep -Eq "^deb[[:space:]]+.*contrib" "$sources_list" 2> /dev/null || ! grep -Eq "^deb[[:space:]]+.*non-free-firmware" "$sources_list" 2> /dev/null; then
      local component
      for component in contrib non-free non-free-firmware; do
        sudo sed -i "/^deb[[:space:]]/ { /[[:space:]]${component}\([[:space:]]\|\$\)/! s/\$/ ${component}/ }" "$sources_list" 2> /dev/null || true
      done
      sudo apt update -qq 2> /dev/null || true
    fi
  fi
}
