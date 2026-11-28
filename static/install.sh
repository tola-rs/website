#!/bin/sh
set -eu

GITHUB_RELEASES="https://github.com/tola-rs/tola-ssg/releases/download"
DOWNLOAD_BASE_URL="${TOLA_DOWNLOAD_BASE_URL:-https://releases.tola.build}"
REQUESTED_VERSION="${TOLA_VERSION:-}"
REQUESTED_LIBC="${TOLA_LIBC:-}"
SKIP_CHECKSUM="${TOLA_SKIP_CHECKSUM:-0}"
TMP_DIR=""
STAGE_DIR=""

say() {
  printf '%s\n' "$*"
}

err() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

cleanup() {
  if [ -n "$STAGE_DIR" ] && [ -d "$STAGE_DIR" ]; then
    rm -rf "$STAGE_DIR"
  fi
  if [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ]; then
    rm -rf "$TMP_DIR"
  fi
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || err "required command not found: $1"
}

resolve_install_dir() {
  if [ -n "${TOLA_INSTALL_DIR:-}" ]; then
    printf '%s' "$TOLA_INSTALL_DIR"
  elif [ -n "${HOME:-}" ]; then
    printf '%s/.local/bin' "$HOME"
  else
    err "HOME is not set; set TOLA_INSTALL_DIR explicitly"
  fi
}

download() {
  url="$1"
  dest="$2"
  if command -v curl >/dev/null 2>&1; then
    if [ -t 2 ]; then set -- --progress-bar; else set -- --silent; fi
    curl --proto '=https' --tlsv1.2 -fSL "$@" --retry 3 --retry-delay 1 \
      --connect-timeout 15 --speed-limit 1 --speed-time 30 -o "$dest" "$url"
  elif command -v wget >/dev/null 2>&1; then
    if wget --help 2>&1 | grep -q -- '--https-only'; then
      if [ -t 2 ]; then set -- --show-progress; else set --; fi
      wget --https-only --secure-protocol=TLSv1_2 -q "$@" --timeout=30 --tries=3 -O "$dest" "$url"
    else
      if [ -t 2 ]; then set --; else set -- -q; fi
      wget "$@" -T 30 -O "$dest" "$url"
    fi
  else
    err "curl or wget is required to download Tola"
  fi
}

detect_target() {
  os="$(uname -s)"
  arch="$(uname -m)"

  case "$arch" in
    x86_64|amd64) arch="x86_64" ;;
    arm64|aarch64) arch="aarch64" ;;
    *) err "unsupported CPU architecture: $arch" ;;
  esac

  case "$os" in
    Darwin)
      if [ "$arch" = "x86_64" ] && [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || printf '0')" = "1" ]; then
        arch="aarch64"
      fi
      if [ "$arch" != "aarch64" ]; then
        err "prebuilt macOS binaries target Apple Silicon (arm64); build from source with Cargo on Intel Macs"
      fi
      printf 'aarch64-apple-darwin'
      ;;
    Linux)
      libc="${REQUESTED_LIBC:-musl}"
      case "$libc" in
        gnu|musl) ;;
        *) err "unsupported TOLA_LIBC value: $libc (expected gnu or musl)" ;;
      esac
      printf '%s-unknown-linux-%s' "$arch" "$libc"
      ;;
    *)
      err "unsupported operating system: $os (on Windows, use install.ps1)"
      ;;
  esac
}

sha256_file() {
  file_path="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$file_path" | awk '{ print tolower($1) }'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$file_path" | awk '{ print tolower($1) }'
  elif command -v openssl >/dev/null 2>&1; then
    openssl dgst -sha256 "$file_path" | awk '{ print tolower($NF) }'
  else
    err "no SHA-256 tool found (sha256sum, shasum, or openssl); install one or set TOLA_SKIP_CHECKSUM=1"
  fi
}

version_from_output() {
  sed -n '1s/^tola \([^[:space:]][^[:space:]]*\)$/\1/p'
}

version_order() {
  LC_ALL=C left_version="$1" right_version="$2" awk '
    function split_version(version, core, pre,    dash, count, i) {
      if (version !~ /^(0|[1-9][0-9]*)[.](0|[1-9][0-9]*)[.](0|[1-9][0-9]*)(-[0-9A-Za-z-]+([.][0-9A-Za-z-]+)*)?([+][0-9A-Za-z-]+([.][0-9A-Za-z-]+)*)?$/) return -1
      sub(/[+].*$/, "", version)
      dash = index(version, "-")
      if (!dash) {
        split(version, core, "[.]")
        return 0
      }
      split(substr(version, 1, dash - 1), core, "[.]")
      count = split(substr(version, dash + 1), pre, "[.]")
      for (i = 1; i <= count; i++) {
        if (pre[i] ~ /^0[0-9]+$/) return -1
      }
      return count
    }

    function text_order(left, right) {
      # Keep awk from coercing digit strings to floating point.
      left = "x" left
      right = "x" right
      return (left > right) - (left < right)
    }

    function number_order(left, right,    difference) {
      difference = length(left) - length(right)
      if (difference) return difference
      return text_order(left, right)
    }

    function pre_order(left, left_count, right, right_count,    i, left_number, right_number, order) {
      if (!left_count || !right_count) return right_count - left_count
      for (i = 1; i <= left_count && i <= right_count; i++) {
        left_number = left[i] ~ /^[0-9]+$/
        right_number = right[i] ~ /^[0-9]+$/
        if (left_number != right_number) return right_number - left_number
        if (left_number) order = number_order(left[i], right[i])
        else order = text_order(left[i], right[i])
        if (order) return order
      }
      return left_count - right_count
    }

    BEGIN {
      left_count = split_version(ENVIRON["left_version"], left_core, left_pre)
      right_count = split_version(ENVIRON["right_version"], right_core, right_pre)
      if (left_count < 0 || right_count < 0) exit 1
      for (i = 1; i <= 3; i++) {
        order = number_order(left_core[i], right_core[i])
        if (order) {
          print order
          exit
        }
      }
      print pre_order(left_pre, left_count, right_pre, right_count)
    }
  '
}

check_install_target() {
  if [ -L "$1" ] || { [ -e "$1" ] && [ ! -f "$1" ]; }; then
    err "installation target must be a regular file: $1"
  fi
}

show_path_hint() {
  active_tola="$(command -v tola || true)"
  if [ -n "$active_tola" ]; then
    [ "$active_tola" -ef "$1" ] && return 0
    printf 'warning: PATH currently selects %s when you run tola\n' "$active_tola" >&2
  fi
  quoted_dir="$(printf '%s' "$install_dir" | sed "s/'/'\\\\''/g")"
  say ""
  say "Put $install_dir first in PATH to run this installation."
  say "  export PATH='$quoted_dir':\"\$PATH\""
}

skip_current_install() {
  [ -z "$REQUESTED_VERSION" ] && [ -f "$install_path" ] && [ -x "$install_path" ] || return 1
  installed_output="$("$install_path" --version 2>/dev/null)" || return 1
  installed_version="$(printf '%s\n' "$installed_output" | version_from_output)"
  order="$(version_order "$installed_version" "$version")" || return 1
  case "$order" in
    -*) return 1 ;;
    0)
      # An explicit Linux libc may select a different binary of the same version.
      case "$target:$REQUESTED_LIBC" in
        *-linux-*:?*) return 1 ;;
      esac
      say "Tola $installed_version is already installed at $install_path"
      ;;
    *) say "Tola $installed_version at $install_path is newer than $version" ;;
  esac
  show_path_hint "$install_path"
  return 0
}

main() {
  need_cmd tar
  install_dir="$(resolve_install_dir)"
  case "$install_dir" in
    /*) ;;
    *) install_dir="$(pwd -P)/$install_dir" ;;
  esac
  install_path="${install_dir%/}/tola"
  check_install_target "$install_path"
  target="$(detect_target)"

  base_url="${DOWNLOAD_BASE_URL%/}"
  case "$base_url" in
    https://?*) ;;
    *) err "TOLA_DOWNLOAD_BASE_URL must be an HTTPS URL" ;;
  esac

  TMP_DIR="$(mktemp -d)"
  trap cleanup EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM

  version="$REQUESTED_VERSION"
  if [ -z "$version" ]; then
    [ "$base_url" != "$GITHUB_RELEASES" ] || err "set TOLA_VERSION when downloading from GitHub Releases"
    download "$base_url/latest.txt" "$TMP_DIR/latest.txt" || err "failed to read $base_url/latest.txt"
    version="$(cat "$TMP_DIR/latest.txt")"
  fi
  version="${version#v}"
  version_order "$version" "$version" >/dev/null || err "invalid Tola version: $version"
  if skip_current_install; then return; fi

  tag="v$version"
  say "Downloading Tola $tag ($target)..."
  archive="tola-${version%%+*}-${target}.tar.gz"
  release_url="$base_url/$tag"
  archive_url="$release_url/$archive"
  if [ "$base_url" != "$GITHUB_RELEASES" ] || [ "$SKIP_CHECKSUM" != "1" ]; then
    download "$release_url/checksums.txt" "$TMP_DIR/checksums.txt" || err "failed to read $release_url/checksums.txt"
    expected="$(LC_ALL=C awk -v name="$archive" '
      { sub(/^\*/, "", $2) }
      $2 == name && length($1) == 64 && $1 !~ /[^0-9A-Fa-f]/ { print tolower($1); exit }
    ' "$TMP_DIR/checksums.txt")"
    [ -n "$expected" ] || err "checksum entry not found for $archive in checksums.txt"
    if [ "$base_url" != "$GITHUB_RELEASES" ]; then
      archive_url="$release_url/$expected/$archive"
    fi
  fi

  download "$archive_url" "$TMP_DIR/$archive" || err "failed to download $archive"
  if [ "$SKIP_CHECKSUM" = "1" ]; then
    say "Skipping checksum verification (TOLA_SKIP_CHECKSUM=1)"
  else
    actual="$(sha256_file "$TMP_DIR/$archive")"
    [ "$actual" = "$expected" ] || err "checksum mismatch for $archive (expected $expected, got $actual)"
  fi

  mkdir -p "$TMP_DIR/extract"
  tar -xzf "$TMP_DIR/$archive" -C "$TMP_DIR/extract" || err "failed to extract $archive"

  bin_src="$(find "$TMP_DIR/extract" -type f -name tola | head -n 1)"
  [ -n "$bin_src" ] || err "tola binary not found in $archive"

  mkdir -p "$install_dir"
  STAGE_DIR="$(mktemp -d "$install_dir/.tola-install.XXXXXXXX")"
  staged_binary="$STAGE_DIR/tola"
  cp "$bin_src" "$staged_binary"
  chmod 755 "$staged_binary"
  version_output="$("$staged_binary" --version)" || err "downloaded Tola $tag could not run on $target"
  actual_version="$(printf '%s\n' "$version_output" | version_from_output)"
  [ "$actual_version" = "$version" ] || err "expected Tola $version, got ${actual_version:-unknown version}"

  # Recheck in case another installer finished during the download.
  check_install_target "$install_path"
  if skip_current_install; then return; fi
  mv -f "$staged_binary" "$install_path" || err "failed to replace $install_path"

  say "Tola installed successfully at $install_path"
  show_path_hint "$install_path"
}

main "$@"
