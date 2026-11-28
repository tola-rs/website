#!/bin/sh
set -eu

REPO="tola-rs/tola-ssg"
REQUESTED_VERSION="${TOLA_VERSION:-}"
REQUESTED_LIBC="${TOLA_LIBC:-}"
SKIP_CHECKSUM="${TOLA_SKIP_CHECKSUM:-0}"
TMP_DIR=""
TMP_DEST=""

say() {
  printf '%s\n' "$*"
}

err() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

cleanup() {
  if [ -n "$TMP_DEST" ] && [ -e "$TMP_DEST" ]; then
    rm -f "$TMP_DEST"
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
    curl --proto '=https' --tlsv1.2 -fsSL --retry 3 --retry-delay 1 "$url" -o "$dest"
  elif command -v wget >/dev/null 2>&1; then
    if wget --help 2>&1 | grep -q -- '--https-only'; then
      wget --https-only --secure-protocol=TLSv1_2 -q --tries=3 -O "$dest" "$url"
    else
      wget -q -O "$dest" "$url"
    fi
  else
    err "curl or wget is required to download Tola"
  fi
}

resolve_latest_tag() {
  latest_url="https://github.com/$REPO/releases/latest"
  if command -v curl >/dev/null 2>&1; then
    effective="$(curl --proto '=https' --tlsv1.2 -fsSL --retry 3 --retry-delay 1 -o /dev/null -w '%{url_effective}' "$latest_url")"
  elif command -v wget >/dev/null 2>&1; then
    if wget --help 2>&1 | grep -q -- '--https-only'; then
      effective="$(wget --https-only --secure-protocol=TLSv1_2 --max-redirect=0 "$latest_url" 2>&1 | awk 'tolower($1) == "location:" { print $2 }' | tail -n 1 | tr -d '\r')"
    else
      effective="$(wget -q --server-response --spider "$latest_url" 2>&1 | awk 'tolower($1) == "location:" { print $2 }' | tail -n 1 | tr -d '\r')"
    fi
  else
    err "curl or wget is required to resolve the latest release"
  fi
  tag="${effective##*/}"
  [ -n "$tag" ] && [ "$tag" != "latest" ] || err "failed to resolve latest release tag from $latest_url"
  printf '%s' "$tag"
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

verify_checksum() {
  archive_path="$1"
  archive_name="$2"
  checksums_path="$3"

  expected="$(awk -v name="$archive_name" '{ f = $2; sub(/^\*/, "", f); if (f == name) { print tolower($1); exit } }' "$checksums_path")"
  [ -n "$expected" ] || err "checksum entry not found for $archive_name in checksums.txt"

  actual="$(sha256_file "$archive_path")"
  [ "$actual" = "$expected" ] || err "checksum mismatch for $archive_name (expected $expected, got $actual)"
}

main() {
  need_cmd tar
  install_dir="$(resolve_install_dir)"

  if [ -n "$REQUESTED_VERSION" ]; then
    case "$REQUESTED_VERSION" in
      v*) tag="$REQUESTED_VERSION" ;;
      *) tag="v$REQUESTED_VERSION" ;;
    esac
  else
    tag="$(resolve_latest_tag)"
  fi

  version="${tag#v}"
  target="$(detect_target)"
  archive="tola-${version}-${target}.tar.gz"
  base_url="https://github.com/$REPO/releases/download/$tag"

  TMP_DIR="$(mktemp -d)"
  trap cleanup EXIT
  trap 'cleanup; exit 130' INT
  trap 'cleanup; exit 143' TERM

  say "Downloading Tola $tag ($target)..."
  download "$base_url/$archive" "$TMP_DIR/$archive"

  if [ "$SKIP_CHECKSUM" = "1" ]; then
    say "Skipping checksum verification (TOLA_SKIP_CHECKSUM=1)"
  else
    download "$base_url/checksums.txt" "$TMP_DIR/checksums.txt" || err "failed to download checksums.txt (set TOLA_SKIP_CHECKSUM=1 to bypass)"
    verify_checksum "$TMP_DIR/$archive" "$archive" "$TMP_DIR/checksums.txt"
  fi

  mkdir -p "$TMP_DIR/extract"
  tar -xzf "$TMP_DIR/$archive" -C "$TMP_DIR/extract"

  bin_src="$(find "$TMP_DIR/extract" -type f -name tola | head -n 1)"
  [ -n "$bin_src" ] || err "tola binary not found in $archive"

  mkdir -p "$install_dir"
  TMP_DEST="$install_dir/.tola.tmp.$$"
  cp "$bin_src" "$TMP_DEST"
  chmod 755 "$TMP_DEST"
  mv -f "$TMP_DEST" "$install_dir/tola"
  TMP_DEST=""

  say "Installed to $install_dir/tola"
  "$install_dir/tola" --version || true

  case ":${PATH:-}:" in
    *":$install_dir:"*) ;;
    *)
      say ""
      say "Add $install_dir to your PATH to run \`tola\` directly:"
      say "  export PATH=\"$install_dir:\$PATH\""
      ;;
  esac
}

main "$@"
