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

@test "setup-cinnamon.sh completes gracefully when DE is not Cinnamon" {
  export XDG_CURRENT_DESKTOP="GNOME"
  run bash /setup/scripts/desktop/setup-cinnamon.sh
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Skipping Cinnamon setup." ]]
}

@test "setup-cinnamon.sh applies templates, dconf settings, and favorite apps idempotently" {
  export XDG_CURRENT_DESKTOP="X-Cinnamon"

  run bash /setup/scripts/desktop/setup-cinnamon.sh
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Starting Cinnamon desktop preferences configuration..." ]]
  [[ "$output" =~ "setup-cinnamon complete" ]]

  source /setup/scripts/desktop/_dconf.sh
  run dconf_exec read /org/cinnamon/alttab-switcher-style
  [ "$status" -eq 0 ]
  [[ "$output" =~ "coverflow" ]]

  run dconf_exec read /org/cinnamon/favorite-apps
  [ "$status" -eq 0 ]
  [ "$output" = "@as []" ]

  run dconf_exec read /org/cinnamon/desktop/interface/clock-show-date
  [ "$status" -eq 0 ]
  [[ "$output" =~ "true" ]]

  run dconf_exec read /org/cinnamon/desktop/keybindings/custom-keybindings/custom0/command
  [ "$status" -eq 0 ]
  [[ "$output" =~ "QT_QPA_PLATFORM=wayland flameshot gui" ]]

  run dconf_exec read /org/nemo/preferences/default-folder-viewer
  [ "$status" -eq 0 ]
  [[ "$output" =~ "icon-view" ]]

  run dconf_exec read /org/nemo/preferences/show-hidden-files
  [ "$status" -eq 0 ]
  [[ "$output" =~ "true" ]]

  run dconf_exec read /org/nemo/preferences/date-format
  [ "$status" -eq 0 ]
  [[ "$output" =~ "iso" ]]

  [ -f "$HOME/.config/cinnamon/backgrounds/user-folders.lst" ]
  grep -q "$HOME" "$HOME/.config/cinnamon/backgrounds/user-folders.lst"

  [ -f "$HOME/.config/cinnamon/spices/grouped-window-list@cinnamon.org/19.json" ]
  grep -q "nemo.desktop" "$HOME/.config/cinnamon/spices/grouped-window-list@cinnamon.org/19.json"
  grep -q "kitty.desktop" "$HOME/.config/cinnamon/spices/grouped-window-list@cinnamon.org/19.json"

  source /setup/scripts/_utils.sh
  grep -q "google-chrome.desktop" "$HOME/.config/cinnamon/spices/grouped-window-list@cinnamon.org/19.json"
  case "$(get_distro_id)" in
    debian | linuxmint | lmde)
      grep -q "io.dbeaver.DBeaverCommunity.desktop:flatpak" "$HOME/.config/cinnamon/spices/grouped-window-list@cinnamon.org/19.json"
      ;;
    *)
      if [ -f "/var/lib/flatpak/exports/share/applications/io.dbeaver.DBeaverCommunity.desktop" ]; then
        grep -q "io.dbeaver.DBeaverCommunity.desktop:flatpak" "$HOME/.config/cinnamon/spices/grouped-window-list@cinnamon.org/19.json"
      fi
      ;;
  esac

  # Idempotent second execution
  run bash /setup/scripts/desktop/setup-cinnamon.sh
  [ "$status" -eq 0 ]
  [[ "$output" =~ "setup-cinnamon complete" ]]
}
