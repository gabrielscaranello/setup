#!/usr/bin/env bats

# Integration tests for Linux Mint system detection and repository helpers

@test "Linux Mint container identifies distro as linuxmint" {
  source /setup/scripts/_utils.sh
  if [ "$(get_distro_id 2> /dev/null || true)" != "linuxmint" ]; then
    skip "Test only runs on Linux Mint"
  fi

  run require_supported_distro
  [ "$status" -eq 0 ]
  [ "$output" = "linuxmint" ]
}

@test "get_linuxmint_base_codename resolves resolute on Linux Mint 27" {
  source /setup/scripts/_utils.sh
  if [ "$(get_distro_id 2> /dev/null || true)" != "linuxmint" ]; then
    skip "Test only runs on Linux Mint"
  fi

  source /setup/scripts/system/linuxmint/_repositories.sh
  run get_linuxmint_base_codename
  [ "$status" -eq 0 ]
  [ "$output" = "resolute" ]
}

@test "Linux Mint defaults to Cinnamon in non-interactive sessions and preserves no-snap" {
  source /setup/scripts/_utils.sh
  if [ "$(get_distro_id 2> /dev/null || true)" != "linuxmint" ]; then
    skip "Test only runs on Linux Mint"
  fi

  run prompt_desktop_environment < /dev/null
  [ "$status" -eq 0 ]
  [ "$output" = "cinnamon" ]

  [ -f "/etc/apt/preferences.d/official-package-repositories.pref" ]
  [ -f "/etc/apt/preferences.d/nosnap.pref" ]
  ! command -v snap > /dev/null 2>&1
}
