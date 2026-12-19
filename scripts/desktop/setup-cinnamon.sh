#!/bin/bash
set -euo pipefail

# Source common utilities and dconf helpers
source "scripts/_utils.sh" 2> /dev/null || true
# shellcheck source=scripts/desktop/_dconf.sh
source "$(dirname "${BASH_SOURCE[0]}")/_dconf.sh" 2> /dev/null || source "scripts/desktop/_dconf.sh" 2> /dev/null || true
# shellcheck source=scripts/desktop/_favorite_apps.sh
source "$(dirname "${BASH_SOURCE[0]}")/_favorite_apps.sh" 2> /dev/null || source "scripts/desktop/_favorite_apps.sh" 2> /dev/null || true
# shellcheck source=scripts/desktop/_workspace_env.sh
source "$(dirname "${BASH_SOURCE[0]}")/_workspace_env.sh" 2> /dev/null || source "scripts/desktop/_workspace_env.sh" 2> /dev/null || true

CINNAMON_DCONF_FILES=(
  "interface.dconf"
  "gtk.dconf"
  "peripherals.dconf"
  "window-manager.dconf"
  "night-light.dconf"
  "privacy.dconf"
  "nemo.dconf"
  "shell.dconf"
  "apps.dconf"
)

_configure_cinnamon_interface() {
  echo "Configuring Cinnamon interface and dark mode preferences..."
  if command -v gsettings > /dev/null 2>&1; then
    gsettings_exec set org.cinnamon.desktop.interface gtk-theme 'Mint-Y-Dark-Aqua' 2> /dev/null || true
    gsettings_exec set org.cinnamon.desktop.wm.preferences theme 'Mint-Y-Dark-Aqua' 2> /dev/null || true
    gsettings_exec set org.cinnamon.theme name 'Mint-Y-Dark-Aqua' 2> /dev/null || true
    gsettings_exec set org.cinnamon.desktop.interface color-scheme 'prefer-dark' 2> /dev/null || true
    gsettings_exec set org.x.apps.portal color-scheme 'prefer-dark' 2> /dev/null || true
    gsettings_exec set org.cinnamon.desktop.interface clock-show-date true 2> /dev/null || true
    gsettings_exec set org.cinnamon.desktop.interface clock-show-seconds false 2> /dev/null || true
    gsettings_exec set org.cinnamon.desktop.interface gtk-enable-primary-paste false 2> /dev/null || true
  fi
}

_configure_cinnamon_terminal() {
  echo "Configuring Cinnamon default terminal emulator..."
  local terminal_cmd="x-terminal-emulator"
  local terminal_arg="-e"
  if command -v kitty > /dev/null 2>&1; then
    terminal_cmd="kitty"
    terminal_arg="--"
  fi

  if command -v dconf > /dev/null 2>&1; then
    dconf_exec write /org/cinnamon/desktop/applications/terminal/exec "'${terminal_cmd}'" 2> /dev/null || true
    dconf_exec write /org/cinnamon/desktop/applications/terminal/exec-arg "'${terminal_arg}'" 2> /dev/null || true
  fi
  if command -v gsettings > /dev/null 2>&1; then
    gsettings_exec set org.cinnamon.desktop.default-applications.terminal exec "$terminal_cmd" 2> /dev/null || true
    gsettings_exec set org.cinnamon.desktop.default-applications.terminal exec-arg "$terminal_arg" 2> /dev/null || true
  fi
}

_configure_cinnamon_keybindings() {
  echo "Configuring Cinnamon keyboard shortcuts..."
  if command -v gsettings > /dev/null 2>&1; then
    # shellcheck disable=SC2016
    local flameshot_cmd='sh -c '\''case ${XDG_SESSION_TYPE:-} in wayland) exec env QT_QPA_PLATFORM="wayland;xcb" flameshot gui;; *) exec flameshot gui;; esac'\'''
    gsettings_exec set org.cinnamon.desktop.keybindings.media-keys screenshot "[]" 2> /dev/null || true
    gsettings_exec set org.cinnamon.desktop.keybindings custom-list "['__dummy__', 'custom0']" 2> /dev/null || true
    gsettings_exec set org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/custom0/ name "flameshot" 2> /dev/null || true
    gsettings_exec set org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/custom0/ command "$flameshot_cmd" 2> /dev/null || true
    gsettings_exec set org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/custom0/ binding "['<Primary><Super>s', '<Shift><Super>s', 'Print']" 2> /dev/null || true
  fi
}

_configure_cinnamon_gestures() {
  if ! is_distro "linuxmint"; then
    return 0
  fi

  # Cinnamon 6.8 (Linux Mint 27) uses ::follow for one-to-one animated gestures
  echo "Enabling Cinnamon 6.8 one-to-one animated gestures..."
  if command -v dconf > /dev/null 2>&1; then
    dconf_exec write /org/cinnamon/gestures/swipe-left-3 "'WORKSPACE_NEXT::follow'" 2> /dev/null || true
    dconf_exec write /org/cinnamon/gestures/swipe-right-3 "'WORKSPACE_PREVIOUS::follow'" 2> /dev/null || true
    dconf_exec write /org/cinnamon/gestures/swipe-down-3 "'TOGGLE_OVERVIEW::follow'" 2> /dev/null || true
    dconf_exec write /org/cinnamon/gestures/swipe-up-3 "'TOGGLE_EXPO::follow'" 2> /dev/null || true
  fi
  if command -v gsettings > /dev/null 2>&1; then
    gsettings_exec set org.cinnamon.gestures swipe-left-3 'WORKSPACE_NEXT::follow' 2> /dev/null || true
    gsettings_exec set org.cinnamon.gestures swipe-right-3 'WORKSPACE_PREVIOUS::follow' 2> /dev/null || true
    gsettings_exec set org.cinnamon.gestures swipe-down-3 'TOGGLE_OVERVIEW::follow' 2> /dev/null || true
    gsettings_exec set org.cinnamon.gestures swipe-up-3 'TOGGLE_EXPO::follow' 2> /dev/null || true
  fi
}

_configure_nemo() {
  echo "Configuring Nemo file manager preferences..."
  if command -v gsettings > /dev/null 2>&1; then
    gsettings_exec set org.nemo.desktop volumes-visible false 2> /dev/null || true
    gsettings_exec set org.nemo.desktop show-orphaned-desktop-icons false 2> /dev/null || true
    gsettings_exec set org.nemo.preferences default-folder-viewer 'icon-view' 2> /dev/null || true
    gsettings_exec set org.nemo.preferences show-hidden-files true 2> /dev/null || true
    gsettings_exec set org.nemo.preferences date-format 'iso' 2> /dev/null || true
  fi
}

_copy_cinnamon_config() {
  local repo_root
  repo_root="$(get_repo_root)"
  local source_dir="${repo_root}/config/cinnamon"
  local target_dir="${CINNAMON_CONFIG_DIR:-$HOME/.config/cinnamon}"

  if [ -d "$source_dir" ]; then
    echo "Copying Cinnamon desktop configuration templates to $target_dir..."
    mkdir -p "$target_dir"
    for item in "${source_dir}"/*; do
      [ -e "$item" ] || continue
      case "$(basename "$item")" in
        *.dconf) continue ;;
        *) cp -R "$item" "$target_dir"/ 2> /dev/null || true ;;
      esac
    done

    local user_folders="${target_dir}/backgrounds/user-folders.lst"
    if [ -f "$user_folders" ]; then
      sed -i "s|/home/[^/]*|$HOME|g" "$user_folders" 2> /dev/null || true
    fi
  fi
}

_load_cinnamon_dconf() {
  local repo_root
  repo_root="$(get_repo_root)"
  local config_dir="${repo_root}/config/cinnamon"

  if [ -d "$config_dir" ]; then
    echo "Loading Cinnamon desktop dconf preferences..."
    load_dconf_files "$config_dir" "${CINNAMON_DCONF_FILES[@]}" || return 1
  fi
}

main() {
  local de
  de="$(get_desktop_environment)"

  if [ "$de" != "cinnamon" ]; then
    echo "Desktop Environment is '$de' (not Cinnamon). Skipping Cinnamon setup."
    return 0
  fi

  echo "Starting Cinnamon desktop preferences configuration..."
  ensure_dconf || return 1

  _copy_cinnamon_config
  _load_cinnamon_dconf
  _configure_cinnamon_interface
  _configure_cinnamon_terminal
  _configure_cinnamon_keybindings
  _configure_cinnamon_gestures
  _configure_nemo
  configure_cinnamon_favorite_apps
  _setup_cinnamon_workspace_env

  echo "setup-cinnamon complete"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
