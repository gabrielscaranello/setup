#!/usr/bin/env bats

# Integration tests for runners dispatch and execution

@test "main.sh is executable and responds to help" {
  run /setup/main.sh help
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Available Commands:" ]]
}

@test "runners/main.sh is executable and responds to help" {
  run /setup/runners/main.sh help
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Available Commands:" ]]
}

@test "current distro runner file exists and is executable" {
  source /setup/scripts/_utils.sh
  local distro
  distro="$(get_distro_id)"
  case "$distro" in
    arch) [ -x "/setup/runners/arch.sh" ] ;;
    debian) [ -x "/setup/runners/debian.sh" ] ;;
    linuxmint) [ -x "/setup/runners/linuxmint.sh" ] ;;
    lmde) [ -x "/setup/runners/lmde.sh" ] ;;
    fedora) [ -x "/setup/runners/fedora.sh" ] ;;
    opensuse*) [ -x "/setup/runners/opensuse.sh" ] ;;
  esac
}
