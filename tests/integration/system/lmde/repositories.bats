#!/usr/bin/env bats

# Integration tests for LMDE 7 system detection and Debian base repository helpers

@test "LMDE container identifies distro as lmde" {
  source /setup/scripts/_utils.sh
  if [ "$(get_distro_id 2> /dev/null || true)" != "lmde" ]; then
    skip "Test only runs on LMDE"
  fi

  run require_supported_distro
  [ "$status" -eq 0 ]
  [ "$output" = "lmde" ]
}

@test "get_debian_codename resolves trixie base codename on LMDE 7" {
  source /setup/scripts/_utils.sh
  if [ "$(get_distro_id 2> /dev/null || true)" != "lmde" ]; then
    skip "Test only runs on LMDE"
  fi

  source /setup/scripts/system/debian/_repositories.sh
  run get_debian_codename
  [ "$status" -eq 0 ]
  [ "$output" = "trixie" ]
}

@test "LMDE defaults to Cinnamon in non-interactive sessions and has official Mint APT pinning" {
  source /setup/scripts/_utils.sh
  if [ "$(get_distro_id 2> /dev/null || true)" != "lmde" ]; then
    skip "Test only runs on LMDE"
  fi

  run prompt_desktop_environment < /dev/null
  [ "$status" -eq 0 ]
  [ "$output" = "cinnamon" ]

  [ -f "/etc/apt/preferences.d/official-package-repositories.pref" ]
}
