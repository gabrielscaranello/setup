#!/usr/bin/env bats

# Integration tests for setup-browsers.sh (runs across all distros)

setup_file() {
  bash /setup/scripts/apps/setup-browsers.sh
}

setup() {
  source /setup/scripts/_utils.sh 2> /dev/null || true
}

@test "firefox is installed or available" {
  if [ "$(get_distro_id 2> /dev/null)" = "opensuse-tumbleweed" ]; then
    skip "Firefox is default on full desktop installations of openSUSE Tumbleweed and skipped by setup-browsers"
  fi
  run firefox --version
  [ "$status" -eq 0 ] || command -v firefox
}

@test "google chrome is installed or available" {
  if command -v google-chrome-stable > /dev/null 2>&1; then
    run google-chrome-stable --version
    [ "$status" -eq 0 ]
  else
    run google-chrome --version
    [ "$status" -eq 0 ]
  fi
}

@test "setup-browsers.sh is idempotent (second run succeeds)" {
  run bash /setup/scripts/apps/setup-browsers.sh
  [ "$status" -eq 0 ]
}

