#!/bin/bash

# Default Desktop Applications and MIME Handlers Setup Script
# Configures default application associations across XDG standards, GNOME, and KDE Plasma:
# - Kitty as default terminal emulator (xdg-terminals.list, GNOME gsettings, KDE kdeglobals)
# - VLC for video and audio playback
# - Firefox (Google Chrome fallback) for web browsing
# - ONLYOFFICE for office documents (Word, Excel, PowerPoint, OpenDocument)
# - Papers / Evince (GNOME) / Okular (KDE Plasma) for PDF documents
# - Loupe (GNOME) / Gwenview (KDE Plasma) for images
# - GNOME Text Editor (GNOME) / Ghostwriter (KDE Plasma) for text and markdown files
# - Secondary application handlers under [Added Associations] (Google Chrome, GIMP, VS Code)

set -euo pipefail

# Follow project conventions: source utility helpers and use private functions
source "scripts/_utils.sh" 2> /dev/null || true
source "scripts/desktop/_dconf.sh" 2> /dev/null || true
source "scripts/desktop/_plasma.sh" 2> /dev/null || true

_set_mime_default() {
  local desktop_file="$1"
  shift
  local mimes=("$@")
  local mimeapps_file="$HOME/.config/mimeapps.list"

  mkdir -p "$HOME/.config"

  local mime
  for mime in "${mimes[@]}"; do
    if command -v xdg-mime > /dev/null 2>&1; then
      xdg-mime default "$desktop_file" "$mime" 2> /dev/null || true
    fi
    write_ini_key "$mimeapps_file" "Default Applications" "$mime" "${desktop_file};"
  done
}

_set_default_terminal_xdg() {
  local desktop_file="kitty.desktop"

  mkdir -p "$HOME/.config"

  # Standard XDG terminal list specification
  echo "$desktop_file" > "$HOME/.config/xdg-terminals.list"

  # MIME handler for terminal schemes if xdg-mime is available
  if command -v xdg-mime > /dev/null 2>&1; then
    xdg-mime default "$desktop_file" x-scheme-handler/terminal 2> /dev/null || true
  fi

  ensure_xdg_terminal_exec
}

_set_default_terminal_gnome() {
  if ! command -v gsettings > /dev/null 2>&1; then
    return 0
  fi

  # Legacy GNOME schema compatibility
  if grep -qx "org.gnome.desktop.default-applications.terminal" < <(gsettings list-schemas 2> /dev/null); then
    gsettings set org.gnome.desktop.default-applications.terminal exec 'kitty' 2> /dev/null || true
    gsettings set org.gnome.desktop.default-applications.terminal exec-arg '-e' 2> /dev/null || true
  fi
}

_set_default_terminal_plasma() {
  # KDE Plasma terminal configuration in ~/.config/kdeglobals
  plasma_write_config "kdeglobals" "General" "TerminalApplication" "kitty"
  plasma_write_config "kdeglobals" "General" "TerminalService" "kitty.desktop"
}

_set_default_terminal_cinnamon() {
  if command -v gsettings > /dev/null 2>&1; then
    if declare -F gsettings_exec > /dev/null 2>&1; then
      gsettings_exec set org.cinnamon.desktop.default-applications.terminal exec 'kitty' 2> /dev/null || true
      gsettings_exec set org.cinnamon.desktop.default-applications.terminal exec-arg '--' 2> /dev/null || true
    else
      gsettings set org.cinnamon.desktop.default-applications.terminal exec 'kitty' 2> /dev/null || true
      gsettings set org.cinnamon.desktop.default-applications.terminal exec-arg '--' 2> /dev/null || true
    fi
  fi
}

_set_default_terminal() {
  local de
  de="$(get_desktop_environment)"

  echo "Setting Kitty as the default terminal emulator (Desktop environment: $de)..."
  _set_default_terminal_xdg

  case "$de" in
    gnome)
      _set_default_terminal_gnome
      ;;
    plasma)
      _set_default_terminal_plasma
      ;;
    cinnamon)
      _set_default_terminal_cinnamon
      ;;
    *)
      # For unrecognized desktop environments, do not apply DE-specific configurations
      ;;
  esac

  echo "Default terminal emulator configured successfully."
}

_set_default_video_player() {
  local desktop_file="vlc.desktop"
  local video_mimes=(
    "video/mp4"
    "video/mkv"
    "video/x-matroska"
    "video/x-msvideo"
    "video/avi"
    "video/quicktime"
    "video/webm"
    "video/x-flv"
    "video/mpeg"
    "video/ogg"
    "video/3gpp"
    "video/x-ms-wmv"
  )

  echo "Setting VLC as the default video player..."
  _set_mime_default "$desktop_file" "${video_mimes[@]}"
  echo "Default video player configured successfully."
}

_set_default_audio_player() {
  local desktop_file="vlc.desktop"
  local audio_mimes=(
    "audio/mpeg"
    "audio/mp3"
    "audio/mp4"
    "audio/flac"
    "audio/x-flac"
    "audio/wav"
    "audio/x-wav"
    "audio/aac"
    "audio/x-aac"
    "audio/ogg"
    "audio/x-vorbis+ogg"
    "audio/opus"
    "audio/m4a"
    "audio/x-m4a"
    "audio/x-matroska"
  )

  echo "Setting VLC as the default audio player..."
  _set_mime_default "$desktop_file" "${audio_mimes[@]}"
  echo "Default audio player configured successfully."
}

_set_default_web_browser() {
  local desktop_file
  desktop_file="$(resolve_desktop_app "firefox.desktop" "org.mozilla.firefox.desktop" "google-chrome.desktop" "com.google.Chrome.desktop")"

  local browser_mimes=(
    "text/html"
    "text/xml"
    "application/xhtml+xml"
    "application/xml"
    "x-scheme-handler/http"
    "x-scheme-handler/https"
    "x-scheme-handler/about"
    "x-scheme-handler/unknown"
  )

  echo "Setting $desktop_file as the default web browser..."
  _set_mime_default "$desktop_file" "${browser_mimes[@]}"
  echo "Default web browser configured successfully."
}

_set_default_office_suite() {
  local desktop_file
  desktop_file="$(resolve_desktop_app "org.onlyoffice.desktopeditors.desktop" "onlyoffice-desktopeditors.desktop")"

  local office_mimes=(
    "application/msword"
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
    "application/vnd.openxmlformats-officedocument.wordprocessingml.template"
    "application/vnd.oasis.opendocument.text"
    "application/vnd.oasis.opendocument.text-template"
    "application/rtf"
    "application/x-abiword"
    "application/vnd.wordperfect"
    "application/vnd.ms-excel"
    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    "application/vnd.openxmlformats-officedocument.spreadsheetml.template"
    "application/vnd.oasis.opendocument.spreadsheet"
    "application/vnd.oasis.opendocument.spreadsheet-template"
    "text/csv"
    "application/vnd.ms-powerpoint"
    "application/vnd.openxmlformats-officedocument.presentationml.presentation"
    "application/vnd.openxmlformats-officedocument.presentationml.template"
    "application/vnd.oasis.opendocument.presentation"
    "application/vnd.oasis.opendocument.presentation-template"
  )

  echo "Setting ONLYOFFICE as the default office documents editor..."
  _set_mime_default "$desktop_file" "${office_mimes[@]}"
  echo "Default office suite configured successfully."
}

# Resolves a desktop launcher prioritizing Plasma, Cinnamon, or GNOME candidates based on active DE.
# Usage: _resolve_de_desktop_app "<plasma_candidates>" "<default_candidates>" ["<cinnamon_candidates>"]
_resolve_de_desktop_app() {
  local -a candidates
  local de
  de="$(get_desktop_environment)"
  if [ "$de" = "plasma" ]; then
    read -r -a candidates <<< "$1"
  elif [ "$de" = "cinnamon" ]; then
    read -r -a candidates <<< "${3:-$2}"
  else
    read -r -a candidates <<< "$2"
  fi
  resolve_desktop_app "${candidates[@]}"
}

_set_default_file_manager() {
  local desktop_file
  desktop_file="$(_resolve_de_desktop_app \
    "org.kde.dolphin.desktop dolphin.desktop org.gnome.Nautilus.desktop nautilus.desktop" \
    "org.gnome.Nautilus.desktop nautilus.desktop org.kde.dolphin.desktop dolphin.desktop" \
    "nemo.desktop org.gnome.Nautilus.desktop nautilus.desktop org.kde.dolphin.desktop dolphin.desktop")"

  echo "Setting $desktop_file as the default file manager..."
  _set_mime_default "$desktop_file" "inode/directory"
  echo "Default file manager configured successfully."
}

_set_default_pdf_viewer() {
  local desktop_file
  desktop_file="$(_resolve_de_desktop_app \
    "org.kde.okular.desktop okular.desktop org.gnome.Papers.desktop papers.desktop org.gnome.Evince.desktop evince.desktop" \
    "org.gnome.Papers.desktop papers.desktop org.gnome.Evince.desktop evince.desktop org.kde.okular.desktop okular.desktop" \
    "xreader.desktop org.gnome.Papers.desktop papers.desktop org.gnome.Evince.desktop evince.desktop org.kde.okular.desktop okular.desktop")"

  echo "Setting $desktop_file as the default PDF viewer..."
  _set_mime_default "$desktop_file" "application/pdf" "application/x-pdf"
  echo "Default PDF viewer configured successfully."
}

_set_default_image_viewer() {
  local desktop_file
  desktop_file="$(_resolve_de_desktop_app \
    "org.kde.gwenview.desktop gwenview.desktop org.gnome.Loupe.desktop eog.desktop" \
    "org.gnome.Loupe.desktop eog.desktop org.kde.gwenview.desktop gwenview.desktop" \
    "xviewer.desktop org.gnome.Loupe.desktop eog.desktop org.kde.gwenview.desktop gwenview.desktop")"

  local image_mimes=(
    "image/jpeg" "image/png" "image/gif" "image/webp"
    "image/bmp" "image/tiff" "image/x-png"
  )

  echo "Setting $desktop_file as the default image viewer..."
  _set_mime_default "$desktop_file" "${image_mimes[@]}"
  echo "Default image viewer configured successfully."
}

_set_default_text_editor() {
  local desktop_file
  desktop_file="$(_resolve_de_desktop_app \
    "org.kde.ghostwriter.desktop ghostwriter.desktop org.gnome.TextEditor.desktop gedit.desktop" \
    "org.gnome.TextEditor.desktop gedit.desktop org.kde.ghostwriter.desktop ghostwriter.desktop" \
    "xed.desktop org.gnome.TextEditor.desktop gedit.desktop org.kde.ghostwriter.desktop ghostwriter.desktop")"

  echo "Setting $desktop_file as the default text editor..."
  _set_mime_default "$desktop_file" "text/plain" "text/markdown"
  echo "Default text editor configured successfully."
}

_set_added_associations() {
  local mimeapps_file="$HOME/.config/mimeapps.list"
  local firefox_desktop chrome_desktop gimp_desktop editor_desktop

  firefox_desktop="$(resolve_desktop_app "firefox.desktop" "org.mozilla.firefox.desktop")"
  chrome_desktop="$(resolve_desktop_app "google-chrome.desktop" "com.google.Chrome.desktop")"
  gimp_desktop="$(resolve_desktop_app "gimp.desktop" "org.gimp.GIMP.desktop")"
  editor_desktop="$(resolve_desktop_app "com.microsoft.VSCode.desktop" "code.desktop" "visual-studio-code.desktop")"

  local browser_combo="${firefox_desktop};${chrome_desktop};"
  local browser_mimes=(
    "x-scheme-handler/http"
    "x-scheme-handler/https"
    "text/html"
    "application/xhtml+xml"
  )

  echo "Configuring secondary application associations in Added Associations..."
  for mime in "${browser_mimes[@]}"; do
    write_ini_key "$mimeapps_file" "Added Associations" "$mime" "$browser_combo"
  done

  local image_mimes=(
    "image/png"
    "image/svg+xml"
    "image/x-xcf"
  )
  for mime in "${image_mimes[@]}"; do
    write_ini_key "$mimeapps_file" "Added Associations" "$mime" "${gimp_desktop};"
  done

  write_ini_key "$mimeapps_file" "Added Associations" "text/plain" "${editor_desktop};"
  write_ini_key "$mimeapps_file" "Added Associations" "text/markdown" "${editor_desktop};"

  echo "Added associations configured successfully."
}

main() {
  echo "Configuring default desktop applications..."
  _set_default_terminal
  _set_default_file_manager
  _set_default_video_player
  _set_default_audio_player
  _set_default_web_browser
  _set_default_office_suite
  _set_default_pdf_viewer
  _set_default_image_viewer
  _set_default_text_editor
  _set_added_associations
  echo "setup-default-apps complete"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
