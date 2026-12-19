#!/usr/bin/env bats
# shellcheck disable=SC2218

setup() {
  source /setup/scripts/system/linuxmint/_repositories.sh 2> /dev/null || source scripts/system/linuxmint/_repositories.sh
}

teardown() {
  :
}

@test "get_linuxmint_base_codename detects UBUNTU_CODENAME from os-release" {
  local os_release_file
  os_release_file="$(mktemp)"
  cat << 'EOF' > "$os_release_file"
NAME="Linux Mint"
VERSION="22 (Wilma)"
ID=linuxmint
UBUNTU_CODENAME=noble
EOF

  OS_RELEASE_PATH="$os_release_file" run get_linuxmint_base_codename
  rm -f "$os_release_file"
  [ "$status" -eq 0 ]
  [ "$output" = "noble" ]
}

@test "get_linuxmint_base_codename detects resolute on Linux Mint 27 (Adrien)" {
  local os_release_file
  os_release_file="$(mktemp)"
  cat << 'EOF' > "$os_release_file"
NAME="Linux Mint"
VERSION="27 (Adrien)"
ID=linuxmint
VERSION_ID="27"
VERSION_CODENAME=adrien
UBUNTU_CODENAME=resolute
EOF

  OS_RELEASE_PATH="$os_release_file" run get_linuxmint_base_codename
  rm -f "$os_release_file"
  [ "$status" -eq 0 ]
  [ "$output" = "resolute" ]
}

@test "get_linuxmint_base_codename falls back to VERSION_CODENAME when UBUNTU_CODENAME is missing" {
  local os_release_file
  os_release_file="$(mktemp)"
  cat << 'EOF' > "$os_release_file"
NAME="Linux Mint"
ID=linuxmint
VERSION_CODENAME=adrien
EOF

  OS_RELEASE_PATH="$os_release_file" run get_linuxmint_base_codename
  rm -f "$os_release_file"
  [ "$status" -eq 0 ]
  [ "$output" = "adrien" ]
}

@test "get_linuxmint_base_codename falls back to resolute when codename is missing" {
  local os_release_file
  os_release_file="$(mktemp)"
  cat << 'EOF' > "$os_release_file"
NAME="Linux Mint"
ID=linuxmint
EOF

  OS_RELEASE_PATH="$os_release_file" run get_linuxmint_base_codename
  rm -f "$os_release_file"
  [ "$status" -eq 0 ]
  [ "$output" = "resolute" ]
}
