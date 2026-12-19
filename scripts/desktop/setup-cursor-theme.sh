#!/bin/bash
set -euo pipefail

# Source utilities
source "$(dirname "${BASH_SOURCE[0]}")/../_utils.sh" 2> /dev/null || true
source "$(dirname "${BASH_SOURCE[0]}")/_dconf.sh" 2> /dev/null || true
source "$(dirname "${BASH_SOURCE[0]}")/_theme_utils.sh" 2> /dev/null || true
source "$(dirname "${BASH_SOURCE[0]}")/_plasma.sh" 2> /dev/null || true

CURSOR_NAME="Bibata-Modern-Ice"
CURSOR_ARCHIVE="${CURSOR_NAME}.tar.xz"
UPSTREAM_REPO="ful1e5/Bibata_Cursor"
DEFAULT_VERSION="v2.0.7"
CURSOR_SIZE=20

_is_cursor_installed() {
  is_theme_installed "icons" "$CURSOR_NAME" "cursors"
}

_get_local_version() {
  get_theme_local_version "icons" "$CURSOR_NAME"
}

_fetch_remote_version() {
  fetch_github_latest_version "$UPSTREAM_REPO"
}

_install_cursor_files() {
  local version="${1:-}"
  if [ -z "$version" ]; then
    version="$(_fetch_remote_version)"
    if [ -z "$version" ]; then
      version="$DEFAULT_VERSION"
    fi
  fi

  local download_url="https://github.com/${UPSTREAM_REPO}/releases/download/${version}/${CURSOR_ARCHIVE}"
  local tmp_dir
  tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/bibata_cursor.XXXXXX")"
  local archive_path="${tmp_dir}/${CURSOR_ARCHIVE}"

  install_packages curl wget tar xz-utils || true

  echo "Downloading $CURSOR_NAME cursor theme ($version)..."
  if ! (download_file "$download_url" "$archive_path" || download_file "https://github.com/${UPSTREAM_REPO}/releases/latest/download/${CURSOR_ARCHIVE}" "$archive_path"); then
    rm -rf "$tmp_dir"
    return 1
  fi

  echo "Extracting cursor archive..."
  if ! tar -xf "$archive_path" -C "$tmp_dir"; then
    rm -rf "$tmp_dir"
    return 1
  fi

  if [ -d "$tmp_dir/$CURSOR_NAME" ]; then
    echo "$version" > "$tmp_dir/$CURSOR_NAME/.version"
  fi

  deploy_theme_directory "$tmp_dir/$CURSOR_NAME" "icons" "$CURSOR_NAME"

  rm -rf "$tmp_dir"
}

_ensure_cursor_theme() {
  if ! _is_cursor_installed; then
    _install_cursor_files
  else
    local local_version remote_version
    local_version="$(_get_local_version)"
    remote_version="$(_fetch_remote_version)"

    if [ -n "$remote_version" ] && [ "$local_version" != "$remote_version" ]; then
      echo "Updating $CURSOR_NAME cursor theme from GitHub (${local_version:-unknown} -> $remote_version)..."
      _install_cursor_files "$remote_version"
    else
      echo "Cursor theme '$CURSOR_NAME' is up to date (${local_version:-latest})."
    fi
  fi
}

_configure_gnome_cursor() {
  echo "Configuring GNOME cursor theme..."
  if command -v gsettings > /dev/null 2>&1; then
    gsettings_exec set org.gnome.desktop.interface cursor-theme "$CURSOR_NAME" 2> /dev/null || true
    gsettings_exec set org.gnome.desktop.interface cursor-size "$CURSOR_SIZE" 2> /dev/null || true
  fi
}

_configure_xdg_default_cursor() {
  local default_icon_dir="$HOME/.icons/default"
  mkdir -p "$default_icon_dir"
  cat << EOF > "$default_icon_dir/index.theme"
[Icon Theme]
Inherits=$CURSOR_NAME
EOF
  ln -sf "$HOME/.icons/$CURSOR_NAME/cursors" "$default_icon_dir/cursors" 2> /dev/null || true
}

_configure_plasma_cursor() {
  echo "Configuring KDE Plasma cursor theme..."
  plasma_write_config "kcminputrc" "Mouse" "cursorTheme" "$CURSOR_NAME"
  plasma_write_config "kcminputrc" "Mouse" "cursorSize" "$CURSOR_SIZE"

  _configure_xdg_default_cursor

  if command -v kapplymousetheme > /dev/null 2>&1; then
    kapplymousetheme "$CURSOR_NAME" 2> /dev/null || true
  fi
}

_configure_cinnamon_cursor() {
  echo "Configuring Cinnamon cursor theme..."
  if command -v gsettings > /dev/null 2>&1; then
    gsettings_exec set org.cinnamon.desktop.interface cursor-theme "$CURSOR_NAME" 2> /dev/null || true
    gsettings_exec set org.cinnamon.desktop.interface cursor-size "$CURSOR_SIZE" 2> /dev/null || true
    # Propagate to GTK4 / libadwaita / Flatpak apps under Cinnamon 6.8 Wayland
    gsettings_exec set org.gnome.desktop.interface cursor-theme "$CURSOR_NAME" 2> /dev/null || true
    gsettings_exec set org.gnome.desktop.interface cursor-size "$CURSOR_SIZE" 2> /dev/null || true
  fi
  _configure_xdg_default_cursor
}

_configure_cursor_theme() {
  local de="$1"
  case "$de" in
    gnome)
      _configure_gnome_cursor
      ;;
    plasma)
      _configure_plasma_cursor
      ;;
    cinnamon)
      _configure_cinnamon_cursor
      ;;
    *)
      return 0
      ;;
  esac
}

main() {
  local de
  de="$(get_desktop_environment)"

  if [ "$de" != "gnome" ] && [ "$de" != "plasma" ] && [ "$de" != "cinnamon" ]; then
    echo "Desktop Environment is '$de' (unsupported or unrecognized). Skipping cursor theme setup."
    return 0
  fi

  echo "Setting up $CURSOR_NAME cursor theme for $de..."
  _ensure_cursor_theme
  _configure_cursor_theme "$de"
  echo "Cursor theme setup completed successfully."
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
