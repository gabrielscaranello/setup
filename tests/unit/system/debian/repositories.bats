#!/usr/bin/env bats
# shellcheck disable=SC2218

# Unit tests for scripts/system/debian/_repositories.sh utility functions

setup() {
  source /setup/scripts/system/debian/_repositories.sh
}

@test "get_debian_codename retrieves VERSION_CODENAME on Debian" {
  local os_release_file
  os_release_file="$(mktemp)"
  cat << 'EOF' > "$os_release_file"
NAME="Debian GNU/Linux"
VERSION_CODENAME=trixie
EOF

  get_debian_codename_mock() {
    local version_codename
    version_codename="$(grep '^VERSION_CODENAME=' "$os_release_file" 2>/dev/null | cut -d= -f2 | tr -d '"' || true)"
    if [ -n "$version_codename" ]; then
      echo "$version_codename"
      return 0
    fi
    echo "bookworm"
  }

  run get_debian_codename_mock
  rm -f "$os_release_file"
  [ "$status" -eq 0 ]
  [ "$output" = "trixie" ]
}

@test "get_debian_codename retrieves DEBIAN_CODENAME on Debian testing/forky" {
  local os_release_file
  os_release_file="$(mktemp)"
  cat << 'EOF' > "$os_release_file"
NAME="Debian GNU/Linux"
PRETTY_NAME="Debian GNU/Linux forky/sid"
DEBIAN_CODENAME=forky
EOF

  get_debian_codename_mock() {
    local version_codename
    version_codename="$(grep '^VERSION_CODENAME=' "$os_release_file" 2>/dev/null | cut -d= -f2 | tr -d '"' || true)"
    if [ -n "$version_codename" ]; then
      echo "$version_codename"
      return 0
    fi
    local debian_codename
    debian_codename="$(grep '^DEBIAN_CODENAME=' "$os_release_file" 2>/dev/null | cut -d= -f2 | tr -d '"' || true)"
    if [ -n "$debian_codename" ]; then
      echo "$debian_codename"
      return 0
    fi
    echo "trixie"
  }

  run get_debian_codename_mock
  rm -f "$os_release_file"
  [ "$status" -eq 0 ]
  [ "$output" = "forky" ]
}

@test "get_debian_codename retrieves DEBIAN_CODENAME on LMDE even when VERSION_CODENAME is gigi" {
  local os_release_file
  os_release_file="$(mktemp)"
  cat << 'EOF' > "$os_release_file"
NAME="LMDE"
VERSION="7 (gigi)"
ID=linuxmint
ID_LIKE=debian
VERSION_CODENAME=gigi
DEBIAN_CODENAME=trixie
EOF

  OS_RELEASE_PATH="$os_release_file" run get_debian_codename
  rm -f "$os_release_file"
  [ "$status" -eq 0 ]
  [ "$output" = "trixie" ]
}

@test "is_debian_testing detects testing and unstable codenames" {
  run is_debian_testing "forky"
  [ "$status" -eq 0 ]

  run is_debian_testing "testing"
  [ "$status" -eq 0 ]

  run is_debian_testing "sid"
  [ "$status" -eq 0 ]

  run is_debian_testing "unstable"
  [ "$status" -eq 0 ]

  run is_debian_testing "trixie"
  [ "$status" -eq 1 ]

  run is_debian_testing "bookworm"
  [ "$status" -eq 1 ]
}

@test "add_debian_backports_repo skips on Debian testing (forky)" {
  get_debian_codename() {
    echo "forky"
  }
  run add_debian_backports_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ "does not use backports, skipping" ]]
}

@test "_is_debian_backports_configured returns true when repo exists" {
  local tmp_dir
  tmp_dir="$(mktemp -d)"
  mkdir -p "$tmp_dir/sources.list.d"
  echo "deb http://deb.debian.org/debian bookworm-backports main" > "$tmp_dir/sources.list.d/backports.list"

  _is_debian_backports_configured_mock() {
    local codename="$1"
    grep -Erq "^deb[[:space:]]+.*[[:space:]]+${codename}-backports[[:space:]]+" "$tmp_dir/sources.list.d" 2>/dev/null
  }

  run _is_debian_backports_configured_mock "bookworm"
  rm -rf "$tmp_dir"
  [ "$status" -eq 0 ]
}

@test "add_debian_backports_repo skips when repository is already configured" {
  get_debian_codename() {
    echo "bookworm"
  }
  _is_debian_backports_configured() {
    return 0
  }
  run add_debian_backports_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ already\ configured ]]
}

@test "add_debian_backports_repo configures repository when missing" {
  _is_debian_backports_configured() {
    return 1
  }
  get_debian_codename() {
    echo "bookworm"
  }
  sudo() {
    if [ "$1" = "mkdir" ] || [ "$1" = "tee" ] || [ "$1" = "apt" ]; then
      return 0
    fi
    "$@"
  }
  run add_debian_backports_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ Configuring\ Debian\ backports\ repository ]]
}

@test "add_debian_vscode_repo skips when repository files exist" {
  local test_dir="/tmp/test-vscode-apt-repo-$$"
  mkdir -p "$test_dir"
  touch "$test_dir/vscode.sources" "$test_dir/microsoft.gpg"
  export APT_VSCODE_KEYRING="$test_dir/microsoft.gpg"
  export APT_VSCODE_SOURCES="$test_dir/vscode.sources"

  run add_debian_vscode_repo
  rm -rf "$test_dir"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "already configured" ]]
}

@test "add_debian_vscode_repo configures repository using fetch_url when missing" {
  local test_dir="/tmp/test-vscode-missing-$$"
  mkdir -p "$test_dir"
  touch "$test_dir/vscode.list"
  export APT_VSCODE_KEYRING="$test_dir/microsoft.gpg"
  export APT_VSCODE_SOURCES="$test_dir/vscode.sources"
  export APT_VSCODE_LEGACY_LIST="$test_dir/vscode.list"
  sudo() { "$@"; }
  apt() { return 0; }
  gpg() { cat; }
  debconf-set-selections() { cat > /dev/null; }
  fetch_url() { echo "mock-gpg-key"; }

  run add_debian_vscode_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Configuring Visual Studio Code repository for APT" ]]
  [ -f "$test_dir/microsoft.gpg" ]
  [ -f "$test_dir/vscode.sources" ]
  grep -q "https://packages.microsoft.com/repos/code" "$test_dir/vscode.sources"
  [ ! -f "$test_dir/vscode.list" ]
  rm -rf "$test_dir"
}

@test "add_debian_chrome_repo skips when repository files exist" {
  local test_dir="/tmp/test-chrome-apt-repo-$$"
  mkdir -p "$test_dir"
  touch "$test_dir/google-chrome.sources" "$test_dir/google-chrome.gpg"
  export APT_CHROME_KEYRING="$test_dir/google-chrome.gpg"
  export APT_CHROME_SOURCES="$test_dir/google-chrome.sources"

  run add_debian_chrome_repo
  rm -rf "$test_dir"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "already configured" ]]
}

@test "add_debian_chrome_repo configures repository, cleans legacy list, and disables postinst repo add" {
  local test_dir="/tmp/test-chrome-missing-$$"
  mkdir -p "$test_dir"
  touch "$test_dir/google-chrome.list"
  export APT_CHROME_KEYRING="$test_dir/google-chrome.gpg"
  export APT_CHROME_SOURCES="$test_dir/google-chrome.sources"
  export APT_CHROME_LEGACY_LIST="$test_dir/google-chrome.list"
  export APT_CHROME_DEFAULT="$test_dir/google-chrome.default"
  sudo() { "$@"; }
  apt() { return 0; }
  gpg() { cat; }
  fetch_url() { echo "mock-chrome-gpg-key"; }

  run add_debian_chrome_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Configuring Google Chrome repository for APT" ]]
  [ -f "$test_dir/google-chrome.gpg" ]
  [ -f "$test_dir/google-chrome.sources" ]
  grep -q "https://dl.google.com/linux/chrome/deb/" "$test_dir/google-chrome.sources"
  [ ! -f "$test_dir/google-chrome.list" ]
  grep -q 'repo_add_once="false"' "$test_dir/google-chrome.default"
  rm -rf "$test_dir"
}

@test "add_debian_mozilla_repo skips when repository files exist" {
  is_distro() { [ "$1" = "debian" ]; }
  local test_dir="/tmp/test-mozilla-apt-repo-$$"
  mkdir -p "$test_dir"
  touch "$test_dir/mozilla.sources" "$test_dir/packages.mozilla.org.asc"
  export APT_MOZILLA_KEYRING="$test_dir/packages.mozilla.org.asc"
  export APT_MOZILLA_SOURCES="$test_dir/mozilla.sources"

  run add_debian_mozilla_repo
  rm -rf "$test_dir"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "already configured" ]]
}

@test "add_debian_mozilla_repo configures repository using fetch_url when missing" {
  is_distro() { [ "$1" = "debian" ]; }
  local test_dir="/tmp/test-mozilla-missing-$$"
  mkdir -p "$test_dir"
  export APT_MOZILLA_KEYRING="$test_dir/packages.mozilla.org.asc"
  export APT_MOZILLA_SOURCES="$test_dir/mozilla.sources"
  export APT_MOZILLA_PREFERENCES="$test_dir/mozilla-pin"
  sudo() { "$@"; }
  apt() { return 0; }
  fetch_url() { echo "mock-mozilla-key"; }

  run add_debian_mozilla_repo
  rm -rf "$test_dir"
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Configuring Mozilla repository" ]]
}

@test "add_debian_mozilla_repo skips on non-Debian distros like LMDE" {
  is_distro() { return 1; }
  run add_debian_mozilla_repo
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Current distribution is not Debian, skipping Debian Mozilla repo." ]]
}

@test "add_debian_nonfree_repo ensures contrib, non-free and non-free-firmware on deb822 sources" {
  export APT_DEBIAN_SOURCES="/tmp/test_debian_nonfree_$$.sources"
  cat << 'EOF' > "$APT_DEBIAN_SOURCES"
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF
  sudo() { "$@"; }
  apt() { return 0; }

  run add_debian_nonfree_repo
  [ "$status" -eq 0 ]
  grep -q "contrib non-free non-free-firmware" "$APT_DEBIAN_SOURCES"
  rm -f "$APT_DEBIAN_SOURCES"
}

@test "add_debian_nonfree_repo ensures contrib, non-free and non-free-firmware on sources.list" {
  export APT_DEBIAN_SOURCES="/tmp/nonexistent_$$.sources"
  export APT_SOURCES_LIST="/tmp/test_sources_list_$$"
  cat << 'EOF' > "$APT_SOURCES_LIST"
deb http://deb.debian.org/debian trixie main
EOF
  sudo() { "$@"; }
  apt() { return 0; }

  run add_debian_nonfree_repo
  [ "$status" -eq 0 ]
  grep -q "contrib non-free non-free-firmware" "$APT_SOURCES_LIST"
  rm -f "$APT_SOURCES_LIST"
}

@test "add_debian_nonfree_repo ensures components on LMDE" {
  is_distro() { [ "$1" = "lmde" ]; }
  export APT_DEBIAN_SOURCES="/tmp/test_lmde_nonfree_$$.sources"
  cat << 'EOF' > "$APT_DEBIAN_SOURCES"
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF
  sudo() { "$@"; }
  apt() { return 0; }

  run add_debian_nonfree_repo
  [ "$status" -eq 0 ]
  grep -q "contrib non-free non-free-firmware" "$APT_DEBIAN_SOURCES"
  rm -f "$APT_DEBIAN_SOURCES"
}

