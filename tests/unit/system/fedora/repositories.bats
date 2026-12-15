#!/usr/bin/env bats
# shellcheck disable=SC2218

# Unit tests for scripts/system/fedora/_repositories.sh utility functions

setup() {
  source /setup/scripts/system/fedora/_repositories.sh
}

@test "add_fedora_docker_repo skips when repo file exists in /etc/yum.repos.d" {
  local test_dir="/tmp/test-fedora-docker-repo-etc"
  mkdir -p "$test_dir"
  touch "$test_dir/docker-ce.repo"

  FEDORA_ETC_REPOS_DIR="$test_dir" FEDORA_USR_REPOS_DIR="/nonexistent" run add_fedora_docker_repo
  rm -rf "$test_dir"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "already configured" ]]
}

@test "add_fedora_docker_repo skips when repo file exists in /usr/share/dnf5/repos.d" {
  local test_dir="/tmp/test-fedora-docker-repo-usr"
  mkdir -p "$test_dir"
  touch "$test_dir/docker-ce.repo"

  FEDORA_ETC_REPOS_DIR="/nonexistent" FEDORA_USR_REPOS_DIR="$test_dir" run add_fedora_docker_repo
  rm -rf "$test_dir"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "already configured" ]]
}

@test "add_fedora_vscode_repo skips when repo file exists" {
  local test_dir="/tmp/test-fedora-vscode-repo-$$"
  mkdir -p "$test_dir"
  touch "$test_dir/vscode.repo"

  FEDORA_ETC_REPOS_DIR="$test_dir" FEDORA_USR_REPOS_DIR="/nonexistent" run add_fedora_vscode_repo
  rm -rf "$test_dir"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "already configured" ]]
}

@test "add_fedora_vscode_repo configures repo file when missing" {
  local test_dir="/tmp/test-fedora-vscode-write-$$"
  mkdir -p "$test_dir"
  sudo() { "$@"; }
  rpm() { return 0; }

  FEDORA_ETC_REPOS_DIR="$test_dir" FEDORA_USR_REPOS_DIR="/nonexistent" run add_fedora_vscode_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Configuring Visual Studio Code repository for DNF" ]]
  grep -q "https://packages.microsoft.com/yumrepos/vscode" "$test_dir/vscode.repo"
  rm -rf "$test_dir"
}

@test "add_fedora_rpmfusion_repo skips when repo files exist in /etc/yum.repos.d" {
  local test_dir="/tmp/test-fedora-rpmfusion-repo-etc"
  mkdir -p "$test_dir"
  touch "$test_dir/rpmfusion-free.repo" "$test_dir/rpmfusion-nonfree.repo"

  FEDORA_ETC_REPOS_DIR="$test_dir" FEDORA_USR_REPOS_DIR="/nonexistent" run add_fedora_rpmfusion_repo
  rm -rf "$test_dir"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "already configured" ]]
}

@test "add_fedora_rpmfusion_repo skips when repo files exist in /usr/share/dnf5/repos.d (Fedora 45+)" {
  local test_dir="/tmp/test-fedora-rpmfusion-repo-usr"
  mkdir -p "$test_dir"
  touch "$test_dir/rpmfusion-free.repo" "$test_dir/rpmfusion-nonfree.repo"

  FEDORA_ETC_REPOS_DIR="/nonexistent" FEDORA_USR_REPOS_DIR="$test_dir" run add_fedora_rpmfusion_repo
  rm -rf "$test_dir"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "already configured" ]]
}

@test "add_fedora_rpmfusion_repo installs release rpms when missing" {
  sudo() {
    return 0
  }
  rpm() {
    echo "45"
  }

  FEDORA_ETC_REPOS_DIR="/nonexistent" FEDORA_USR_REPOS_DIR="/nonexistent" run add_fedora_rpmfusion_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Configuring RPM Fusion repositories for Fedora" ]]
}

@test "add_fedora_chrome_repo skips when enabled repo file exists in /etc/yum.repos.d" {
  local test_dir="/tmp/test-fedora-chrome-repo-etc-$$"
  mkdir -p "$test_dir"
  printf '[google-chrome]\nenabled=1\n' > "$test_dir/google-chrome.repo"

  FEDORA_ETC_REPOS_DIR="$test_dir" FEDORA_USR_REPOS_DIR="/nonexistent" run add_fedora_chrome_repo
  rm -rf "$test_dir"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "already configured" ]]
}

@test "add_fedora_chrome_repo writes enabled repo file when missing or disabled" {
  local test_dir="/tmp/test-fedora-chrome-repo-write-$$"
  mkdir -p "$test_dir"
  printf '[google-chrome]\nenabled=0\n' > "$test_dir/google-chrome.repo"
  sudo() { "$@"; }

  FEDORA_ETC_REPOS_DIR="$test_dir" FEDORA_USR_REPOS_DIR="/nonexistent" run add_fedora_chrome_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Configuring Google Chrome repository for DNF" ]]
  grep -q "^enabled=1$" "$test_dir/google-chrome.repo"
  grep -q "https://dl.google.com/linux/chrome/rpm/stable/x86_64" "$test_dir/google-chrome.repo"
  rm -rf "$test_dir"
}
