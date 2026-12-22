#!/usr/bin/env bash
# Runs the harc desktop app's `preview` command, which draws a Home Assistant dashboard from files
# as the phone app does. Every argument is passed on; `--help` lists them.
#
# It uses, in order: $TERRAZZO_BIN, an installed app, the copy this script fetched before, and on
# Linux x64 the latest release, unpacked under the cache without installing anything.
#
#   TERRAZZO_BIN=PATH       an app launcher to use, for example one built from source
#   TERRAZZO_VERSION=X.Y.Z  a release to use instead, fetched if needed; a copy fetched before is
#                           otherwise kept, not updated
#   TERRAZZO_CACHE=DIR      where fetched copies go (default ~/.cache/terrazzo-preview)
set -euo pipefail

REPO_URL="https://github.com/yschimke/homeassistant-remotecompose"
CACHE="${TERRAZZO_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/terrazzo-preview}"

die() { echo "dashboard-preview: $*" >&2; exit 1; }

# An app from before `preview` existed ignores the argument and opens its window, so ask it for its
# help with no display and a time limit before running anything.
has_preview() {
  [ -x "$1" ] || return 1
  local help
  help="$(run_limited env -u DISPLAY -u WAYLAND_DISPLAY "$1" preview --help 2>/dev/null)" || true
  case "$help" in *--states-template*) return 0 ;; *) return 1 ;; esac
}

# macOS has no `timeout`; it does have perl.
run_limited() {
  if command -v timeout >/dev/null 2>&1; then
    timeout 30 "$@"
  else
    perl -e 'alarm 30; exec @ARGV or exit 127' "$@"
  fi
}

sha256() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1
}

fetch() {
  local version="$1" dir="$CACHE/$1" name="terrazzo-desktop-$1-linux-x64.deb" tmp want
  echo "dashboard-preview: fetching the harc desktop app $version (about 150 MB, once)" >&2
  mkdir -p "$CACHE"
  command -v dpkg-deb >/dev/null 2>&1 || die "dpkg-deb is needed to unpack the app."
  tmp="$(mktemp -d "$CACHE/.fetch.XXXXXX")"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  curl -fsSL --retry 3 -o "$tmp/$name" "$REPO_URL/releases/download/v$version/$name" ||
    die "release $version has no Linux desktop app, or it couldn't be downloaded."
  want="$(curl -fsSL --retry 3 "$REPO_URL/releases/download/v$version/SHA256SUMS-desktop-linux-x64.txt" |
    awk -v name="$name" '$2 == name || $2 == "*" name { print $1 }')"
  [ -n "$want" ] || die "release $version lists no checksum for $name."
  [ "$(sha256 "$tmp/$name")" = "$want" ] || die "the checksum of $name is wrong."
  mkdir "$tmp/app"
  dpkg-deb -x "$tmp/$name" "$tmp/app"
  # Checked before it is moved into place: another run may start whatever it finds there.
  has_preview "$tmp/app/opt/terrazzo/bin/Terrazzo" ||
    die "release $version has no preview command yet. Build the app from source: $REPO_URL"
  rm -rf "$dir"
  mv "$tmp/app" "$dir"
  # `exec` below skips the trap.
  rm -rf "$tmp"
}

if [ -n "${TERRAZZO_BIN:-}" ]; then
  has_preview "$TERRAZZO_BIN" || die "$TERRAZZO_BIN has no preview command."
  exec "$TERRAZZO_BIN" preview "$@"
fi

if [ -z "${TERRAZZO_VERSION:-}" ]; then
  for bin in /opt/terrazzo/bin/Terrazzo \
    /Applications/Terrazzo.app/Contents/MacOS/Terrazzo \
    "$HOME/Applications/Terrazzo.app/Contents/MacOS/Terrazzo"; do
    if has_preview "$bin"; then exec "$bin" preview "$@"; fi
  done
  # A fetched copy is only kept when it has the command, so the newest one will do.
  if [ -d "$CACHE" ]; then
    kept="$(find "$CACHE" -mindepth 1 -maxdepth 1 -type d ! -name '.*' -exec basename {} \; | sort -V | tail -1)"
    if [ -n "$kept" ]; then exec "$CACHE/$kept/opt/terrazzo/bin/Terrazzo" preview "$@"; fi
  fi
fi

[ "$(uname -s)-$(uname -m)" = Linux-x86_64 ] ||
  die "only Linux x64 can be fetched. Install a desktop release from $REPO_URL/releases, or set TERRAZZO_BIN."

version="${TERRAZZO_VERSION:-}"
if [ -z "$version" ]; then
  version="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$REPO_URL/releases/latest")" ||
    die "couldn't look up the latest release."
  version="${version##*/v}"
fi
bin="$CACHE/$version/opt/terrazzo/bin/Terrazzo"
[ -x "$bin" ] || fetch "$version"
exec "$bin" preview "$@"
