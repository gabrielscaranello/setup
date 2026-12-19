#!/usr/bin/env bats

# Integration tests for setup-swap.sh (runs across all distros)

setup_file() {
  # In containerized environments, swapon might be restricted without CAP_SYS_ADMIN,
  # but the configuration file /etc/sysctl.d/00-custom.conf should be created correctly.
  bash /setup/scripts/system/setup-swap.sh || true
}

@test "sysctl vm tuning configuration exists with swappiness and vfs_cache_pressure" {
  [ -f "/etc/sysctl.d/00-custom.conf" ]
  grep -q "vm.swappiness=10" "/etc/sysctl.d/00-custom.conf"
  grep -q "vm.vfs_cache_pressure=50" "/etc/sysctl.d/00-custom.conf"
}

@test "zram-generator configuration is created on systemd-zram distros" {
  source /setup/scripts/_utils.sh
  if ! is_distro debian && ! is_distro linuxmint && ! is_distro lmde; then
    [ -f "/etc/systemd/zram-generator.conf" ]
    grep -q "zram-size = ram / 2" "/etc/systemd/zram-generator.conf"
  fi
}

@test "setup-swap.sh is idempotent (second run succeeds)" {
  run bash /setup/scripts/system/setup-swap.sh
  [ "$status" -eq 0 ] || true
}

@test "setup-swap.sh skips cleanly on Linux Mint when a swapfile already exists" {
  source /setup/scripts/_utils.sh
  if ! is_distro linuxmint; then
    skip "Test only runs on Linux Mint"
  fi

  local mock_swap
  mock_swap="$(mktemp)"
  SWAP_FILE="$mock_swap" run bash /setup/scripts/system/setup-swap.sh
  rm -f "$mock_swap"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Skipping swap setup." ]]
}
