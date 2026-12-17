#!/bin/bash

# Fedora-specific repository helper functions (sourced as utility, not executed directly)

_fedora_repo_exists() {
  local repo_name="$1"
  local etc_dir="${FEDORA_ETC_REPOS_DIR:-/etc/yum.repos.d}"
  local usr_dir="${FEDORA_USR_REPOS_DIR:-/usr/share/dnf5/repos.d}"
  [ -f "${etc_dir}/${repo_name}" ] || [ -f "${usr_dir}/${repo_name}" ]
}

add_fedora_docker_repo() {
  if _fedora_repo_exists "docker-ce.repo"; then
    echo "Docker CE repository already configured on Fedora, skipping."
    return 0
  fi

  echo "Configuring Docker CE repository for Fedora..."
  sudo dnf config-manager addrepo --from-repofile https://download.docker.com/linux/fedora/docker-ce.repo
}

add_fedora_vscode_repo() {
  local etc_dir="${FEDORA_ETC_REPOS_DIR:-/etc/yum.repos.d}"
  local repo_path="${etc_dir}/vscode.repo"

  if _fedora_repo_exists "vscode.repo"; then
    echo "Visual Studio Code repository already configured on Fedora, skipping."
    return 0
  fi

  echo "Configuring Visual Studio Code repository for DNF..."
  sudo install -d -m 0755 "$etc_dir"
  sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc 2> /dev/null || true
  cat << 'EOF_REPO' | sudo tee "$repo_path" > /dev/null
[code]
name=Visual Studio Code
baseurl=https://packages.microsoft.com/yumrepos/vscode
enabled=1
autorefresh=1
type=rpm-md
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc
EOF_REPO
}

add_fedora_rpmfusion_repo() {
  if _fedora_repo_exists "rpmfusion-free.repo" && _fedora_repo_exists "rpmfusion-nonfree.repo"; then
    echo "RPM Fusion repositories already configured on Fedora, skipping."
    return 0
  fi

  echo "Configuring RPM Fusion repositories for Fedora..."
  local fedora_version
  fedora_version="$(rpm -E %fedora 2> /dev/null || echo "rawhide")"
  # Release packages are verified with the RPM Fusion GPG keys shipped by Fedora (distro-gpg-keys)
  sudo dnf install -y \
    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${fedora_version}.noarch.rpm" \
    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${fedora_version}.noarch.rpm"
}

add_fedora_chrome_repo() {
  local etc_dir="${FEDORA_ETC_REPOS_DIR:-/etc/yum.repos.d}"
  local usr_dir="${FEDORA_USR_REPOS_DIR:-/usr/share/dnf5/repos.d}"
  local repo_path="${etc_dir}/google-chrome.repo"

  if { [ -f "${etc_dir}/google-chrome.repo" ] && grep -Eq "^enabled[[:space:]]*=[[:space:]]*1" "${etc_dir}/google-chrome.repo" 2> /dev/null; } \
    || { [ -f "${usr_dir}/google-chrome.repo" ] && grep -Eq "^enabled[[:space:]]*=[[:space:]]*1" "${usr_dir}/google-chrome.repo" 2> /dev/null; }; then
    echo "Google Chrome repository already configured on Fedora, skipping."
    return 0
  fi

  echo "Configuring Google Chrome repository for DNF..."
  sudo install -d -m 0755 "$etc_dir"
  cat << 'EOF_REPO' | sudo tee "$repo_path" > /dev/null
[google-chrome]
name=google-chrome
baseurl=https://dl.google.com/linux/chrome/rpm/stable/x86_64
enabled=1
gpgcheck=1
gpgkey=https://dl.google.com/linux/linux_signing_key.pub
EOF_REPO
}
