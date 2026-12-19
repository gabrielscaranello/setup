#!/usr/bin/env bats

setup() {
  # Ensure valid machine-id exists for dbus-run-session in test containers
  if [ ! -s /etc/machine-id ] && [ ! -s /var/lib/dbus/machine-id ]; then
    if command -v systemd-machine-id-setup > /dev/null 2>&1; then
      sudo systemd-machine-id-setup 2> /dev/null || true
    elif command -v dbus-uuidgen > /dev/null 2>&1; then
      sudo dbus-uuidgen | sudo tee /etc/machine-id > /dev/null 2>&1 || true
    else
      echo "0123456789abcdef0123456789abcdef" | sudo tee /etc/machine-id > /dev/null 2>&1 || true
    fi
  fi
}

teardown() {
  :
}

@test "setup-cinnamon-spices.sh completes gracefully when DE is not Cinnamon" {
  export XDG_CURRENT_DESKTOP="GNOME"
  run bash /setup/scripts/desktop/setup-cinnamon-spices.sh
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Skipping Cinnamon spices setup." ]]
}

@test "setup-cinnamon-spices.sh installs spices, writes JSON configs, and is idempotent" {
  export XDG_CURRENT_DESKTOP="X-Cinnamon"

  run bash /setup/scripts/desktop/setup-cinnamon-spices.sh
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Setting up Cinnamon Spices (applets and extensions)..." ]]
  [[ "$output" =~ "setup-cinnamon-spices complete" ]]

  [ -f "$HOME/.local/share/cinnamon/applets/color-picker@fmete/metadata.json" ]
  [ -f "$HOME/.local/share/cinnamon/extensions/transparent-panels-reloaded@marcelovbcfilho/metadata.json" ]
  grep -q '"6.8"' "$HOME/.local/share/cinnamon/extensions/transparent-panels-reloaded@marcelovbcfilho/metadata.json"

  [ -f "$HOME/.config/cinnamon/spices/color-picker@fmete/color-picker@fmete.json" ]
  grep -q "HEX-Color: #xxxxxx" "$HOME/.config/cinnamon/spices/color-picker@fmete/color-picker@fmete.json"

  [ -f "$HOME/.config/cinnamon/spices/transparent-panels-reloaded@marcelovbcfilho/transparent-panels-reloaded@marcelovbcfilho.json" ]
  grep -q "panel-transparent-with-shadow" "$HOME/.config/cinnamon/spices/transparent-panels-reloaded@marcelovbcfilho/transparent-panels-reloaded@marcelovbcfilho.json"

  # Idempotent second execution skips redundant downloads
  run bash /setup/scripts/desktop/setup-cinnamon-spices.sh
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Cinnamon spice 'color-picker@fmete' is already installed." ]]
  [[ "$output" =~ "Cinnamon spice 'transparent-panels-reloaded@marcelovbcfilho' is already installed." ]]
  [[ "$output" =~ "setup-cinnamon-spices complete" ]]
}
