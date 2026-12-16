#!/usr/bin/env bats

# Integration tests for setup-vscode.sh (runs across all distros)

setup_file() {
  bash /setup/scripts/apps/setup-vscode.sh
}

@test "vscode is installed and configured according to distribution" {
  source /setup/scripts/_utils.sh 2> /dev/null
  local pm
  pm="$(_get_package_manager)"

  if [ "$pm" = "pacman" ]; then
    command -v code > /dev/null 2>&1
  elif [ "$pm" = "dnf" ]; then
    [ -f /etc/yum.repos.d/vscode.repo ]
    command -v code > /dev/null 2>&1
  elif [ "$pm" = "apt" ]; then
    [ -f /etc/apt/sources.list.d/vscode.sources ]
    [ -f /usr/share/keyrings/microsoft.gpg ]
    command -v code > /dev/null 2>&1
  elif [ "$pm" = "zypper" ]; then
    [ -f /etc/zypp/repos.d/vscode.repo ]
    command -v code > /dev/null 2>&1
  fi

  [ -f /usr/share/applications/com.microsoft.VSCode.desktop ] || [ -f /usr/share/applications/code.desktop ]
}

@test "setup-vscode.sh is idempotent (second run succeeds)" {
  run bash /setup/scripts/apps/setup-vscode.sh
  [ "$status" -eq 0 ]
}
