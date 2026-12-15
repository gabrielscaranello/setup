#!/usr/bin/env bats

# Unit tests for setup-vscode.sh logic and branches

setup() {
  source /setup/scripts/apps/setup-vscode.sh
}

@test "_install_vscode fails when distribution is unsupported" {
  get_distro_id() { echo "unknown-distro"; return 1; }
  run _install_vscode
  [ "$status" -eq 1 ]
  [[ "$output" =~ "Unsupported distribution" ]]
}

@test "_install_vscode on arch installs visual-studio-code-bin from AUR" {
  get_distro_id() { echo "arch"; }
  install_arch_aur_package() {
    echo "installed AUR package: $*"
    return 0
  }
  run _install_vscode
  [ "$status" -eq 0 ]
  [[ "$output" =~ "installed AUR package: visual-studio-code-bin" ]]
}

@test "_install_vscode on fedora adds repo and installs vscode" {
  get_distro_id() { echo "fedora"; }
  add_fedora_vscode_repo() {
    echo "called add_fedora_vscode_repo"
    return 0
  }
  install_packages() {
    echo "installed packages: $*"
    return 0
  }
  run _install_vscode
  [ "$status" -eq 0 ]
  [[ "$output" =~ "called add_fedora_vscode_repo" ]]
  [[ "$output" =~ "installed packages: vscode" ]]
}

@test "_install_vscode on debian, linuxmint, and lmde adds repo and installs vscode" {
  add_debian_vscode_repo() {
    echo "called add_debian_vscode_repo"
    return 0
  }
  install_packages() {
    echo "installed packages: $*"
    return 0
  }
  local target_distro
  for target_distro in debian linuxmint lmde; do
    get_distro_id() { echo "$target_distro"; }
    run _install_vscode
    [ "$status" -eq 0 ]
    [[ "$output" =~ "called add_debian_vscode_repo" ]]
    [[ "$output" =~ "installed packages: vscode" ]]
  done
}

@test "_install_vscode on opensuse adds repo and installs vscode" {
  add_opensuse_vscode_repo() {
    echo "called add_opensuse_vscode_repo"
    return 0
  }
  install_packages() {
    echo "installed packages: $*"
    return 0
  }
  local target_distro
  for target_distro in opensuse-leap opensuse-tumbleweed; do
    get_distro_id() { echo "$target_distro"; }
    run _install_vscode
    [ "$status" -eq 0 ]
    [[ "$output" =~ "called add_opensuse_vscode_repo" ]]
    [[ "$output" =~ "installed packages: vscode" ]]
  done
}

@test "main executes successfully and reports complete" {
  _install_vscode() {
    echo "called _install_vscode"
    return 0
  }
  run main
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Setting up Visual Studio Code..." ]]
  [[ "$output" =~ "called _install_vscode" ]]
  [[ "$output" =~ "setup-vscode complete" ]]
}
