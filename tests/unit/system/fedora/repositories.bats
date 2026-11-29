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

@test "add_fedora_vscodium_repo skips when repo file exists" {
  local test_dir="/tmp/test-fedora-vscodium-repo"
  mkdir -p "$test_dir"
  touch "$test_dir/vscodium.repo"

  FEDORA_ETC_REPOS_DIR="$test_dir" FEDORA_USR_REPOS_DIR="/nonexistent" run add_fedora_vscodium_repo
  rm -rf "$test_dir"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "already configured" ]]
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
