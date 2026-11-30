#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   The fastfetch image logo follows the installed distribution. The shipped
#   configs name images/default.png and copy.sh copies the picture for this
#   distro over it, on install and on upgrade. This suite covers the parts that
#   can be wrong without a real install:
#
#     _fastfetch_image_stem          derivative to base-image resolution
#     _set_fastfetch_distro_logo     the copied image, including the fallback
#     _fastfetch_ensure_image_logo   the repair of a kept legacy config
#
#   The repo images are used as they are: default.png is asserted to be
#   byte-identical to the image the mapping names, so a wrong mapping fails here
#   instead of putting the wrong logo on a desktop.
# No `set -e`: the assertion helpers return non-zero on failure, and exiting on
# the first one would hide every later check in the run.
set -uo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"

REPO="$(cd -- "$TEST_DIR/../../../.." && pwd)"
# shellcheck source=../../../../scripts/lib_copy.sh
source "$REPO/scripts/lib_copy.sh"

IMAGES="$REPO/config/fastfetch/images"
WORK="$(mktemp -d)"; trap 'rm -rf -- "$WORK"' EXIT
# HOME is redirected for every run below: a source path of the form
# `$HOME/.config/fastfetch/images/<old-name>.png` is resolved against the real
# HOME, and a developer's own install may still hold the old files.
mkdir -p "$WORK/home"

# --- os-release fixtures ----------------------------------------------------
# The quote argument wraps the values, and is empty for the unquoted form.
os_release_fixture() { # <name> <id> <id_like> [quote]
  local file="$WORK/os-release-$1" quote="${4:-}"
  {
    printf 'ID=%s%s%s\n' "$quote" "$2" "$quote"
    [ -n "$3" ] && printf 'ID_LIKE=%s%s%s\n' "$quote" "$3" "$quote"
  } >"$file"
  printf '%s' "$file"
}

# --- derivative to base image ----------------------------------------------
assert_eq "Arch is arch" arch "$(_fastfetch_image_stem arch)"
assert_eq "the match ignores case" arch "$(_fastfetch_image_stem ARCH)"
assert_eq "EndeavourOS is arch" arch "$(_fastfetch_image_stem endeavouros)"
assert_eq "CachyOS is arch" arch "$(_fastfetch_image_stem cachyos)"
assert_eq "Manjaro is arch" arch "$(_fastfetch_image_stem manjaro)"
assert_eq "Debian is debian" debian "$(_fastfetch_image_stem debian)"
assert_eq "Kali is debian" debian "$(_fastfetch_image_stem kali)"
assert_eq "Ubuntu is ubuntu" ubuntu "$(_fastfetch_image_stem ubuntu)"
assert_eq "Linux Mint is ubuntu" ubuntu "$(_fastfetch_image_stem linuxmint)"
assert_eq "Zorin OS is ubuntu" ubuntu "$(_fastfetch_image_stem zorin)"
assert_eq "Pop!_OS is ubuntu" ubuntu "$(_fastfetch_image_stem pop)"
assert_eq "Fedora is fedora" fedora "$(_fastfetch_image_stem fedora)"
assert_eq "Nobara is fedora" fedora "$(_fastfetch_image_stem nobara)"
assert_eq "Gentoo is gentoo" gentoo "$(_fastfetch_image_stem gentoo)"
assert_eq "NixOS is nixos" nixos "$(_fastfetch_image_stem nixos)"
assert_eq "openSUSE has no image of its own" "" "$(_fastfetch_image_stem opensuse-tumbleweed || true)"
assert_eq "an unknown ID has no image" "" "$(_fastfetch_image_stem alpine || true)"

# --- the copied image -------------------------------------------------------
# default.png must be byte-identical to the image the mapping named.
assert_logo() { # <label> <expected image> <id> <id_like>
  local label="$1" expected="$2" id="$3" like="$4" cfg_dir fixture
  cfg_dir="$WORK/config-$id"
  mkdir -p "$cfg_dir/fastfetch"
  fixture="$(os_release_fixture "$id" "$id" "$like")"

  it "$label"
  (
    export HOME="$WORK/home" XDG_CONFIG_HOME="$cfg_dir" KOOLDOTS_OS_RELEASE="$fixture" DOTFILES_DIR="$REPO"
    _set_fastfetch_distro_logo
  ) >/dev/null 2>&1

  if cmp -s "$IMAGES/$expected" "$cfg_dir/fastfetch/images/default.png"; then
    pass_msg
  else
    fail "default.png is not $expected"
  fi
}

assert_logo "Arch gets arch.png" arch.png arch ""
assert_logo "EndeavourOS gets arch.png" arch.png endeavouros arch
assert_logo "Linux Mint follows ID_LIKE to ubuntu.jpeg" ubuntu.jpeg linuxmint "ubuntu debian"
assert_logo "Pop!_OS follows ID_LIKE to ubuntu.jpeg" ubuntu.jpeg pop "ubuntu debian"
assert_logo "Kali follows ID_LIKE to debian.png" debian.png kali debian
assert_logo "Debian gets debian.png" debian.png debian ""
assert_logo "Fedora gets fedora.png" fedora.png fedora ""
assert_logo "Nobara gets fedora.png" fedora.png nobara fedora
assert_logo "Gentoo gets gentoo.png" gentoo.png gentoo ""
assert_logo "NixOS gets nixos.png" nixos.png nixos ""
assert_logo "openSUSE falls back to linux-icon-box.png" linux-icon-box.png opensuse-tumbleweed "suse opensuse"
assert_logo "an unknown distro falls back to linux-icon-box.png" linux-icon-box.png alpine ""

it "the ID is read before ID_LIKE"
# An ID the map knows is never overruled by its ID_LIKE words.
mkdir -p "$WORK/config-exact/fastfetch"
fixture="$(os_release_fixture exact arch 'debian')"
(
  export HOME="$WORK/home" XDG_CONFIG_HOME="$WORK/config-exact" KOOLDOTS_OS_RELEASE="$fixture" DOTFILES_DIR="$REPO"
  _set_fastfetch_distro_logo
) >/dev/null 2>&1
if cmp -s "$IMAGES/arch.png" "$WORK/config-exact/fastfetch/images/default.png"; then
  pass_msg
else fail "ID_LIKE overruled the ID"; fi

it "the whole image set is installed next to default.png"
missing=""
for f in "$IMAGES"/*.png "$IMAGES"/*.jpeg; do
  [ -f "$f" ] || continue
  [ -f "$WORK/config-arch/fastfetch/images/$(basename "$f")" ] || missing="$missing $(basename "$f")"
done
if [ -z "$missing" ]; then pass_msg; else fail "not copied:$missing"; fi

# --- the kept legacy config -------------------------------------------------
# An upgrade that keeps an existing fastfetch config must still end up showing
# the distro image: the built-in small logo left enabled, or a source naming one
# of the old per-distro files, is repaired in place.
LEGACY_DIR="$WORK/config-legacy"
mkdir -p "$LEGACY_DIR/fastfetch/images"
cat >"$LEGACY_DIR/fastfetch/config.jsonc" <<'EOF'
{
  "logo": {
    "type": "small",
    "padding": {
      "top": 3,
      "left": 1,
    },
  },
  "modules": [
    "host",
    "os",
  ],
}
EOF
LEGACY_CFG="$LEGACY_DIR/fastfetch/config.jsonc"
fixture="$(os_release_fixture legacy arch '')"
(
  export HOME="$WORK/home" XDG_CONFIG_HOME="$LEGACY_DIR" KOOLDOTS_OS_RELEASE="$fixture" DOTFILES_DIR="$REPO"
  _set_fastfetch_distro_logo
) >/dev/null 2>&1

it "a legacy config gets the image logo"
assert_contains "$LEGACY_CFG" '"type": "kitty-direct"' "the image type is enabled"
assert_contains "$LEGACY_CFG" 'images/default.png' "the source points at default.png"

it "the built-in small logo is commented out"
assert_count_re 0 "$LEGACY_CFG" '^[[:space:]]*"type"[[:space:]]*:[[:space:]]*"small"'

it "the rest of the legacy config is untouched"
assert_contains "$LEGACY_CFG" '"host"' "the modules are preserved"

it "the repaired config still parses"
if python3 -c '
import json, re, sys
text = open(sys.argv[1], encoding="utf-8").read()
text = re.sub(r"//[^\n]*", "", text)
text = re.sub(r",(\s*[}\]])", r"\1", text)
json.loads(text)
' "$LEGACY_CFG" >/dev/null 2>&1; then pass_msg
else fail "the repaired config is not valid JSONC"; fi

# A dangling old per-distro source is repaired the same way.
DANGLING_DIR="$WORK/config-dangling"
mkdir -p "$DANGLING_DIR/fastfetch/images"
cat >"$DANGLING_DIR/fastfetch/config.jsonc" <<'EOF'
{
  "logo": {
    "type": "kitty-direct",
    "source": "$HOME/.config/fastfetch/images/debian_swirl.png",
    "width": 20,
  },
}
EOF
fixture="$(os_release_fixture dangling debian '')"
(
  export HOME="$WORK/home" XDG_CONFIG_HOME="$DANGLING_DIR" KOOLDOTS_OS_RELEASE="$fixture" DOTFILES_DIR="$REPO"
  _set_fastfetch_distro_logo
) >/dev/null 2>&1
assert_contains "$DANGLING_DIR/fastfetch/config.jsonc" 'images/default.png' "the dangling source is repointed"
assert_not_contains "$DANGLING_DIR/fastfetch/config.jsonc" 'debian_swirl.png' "the deleted name is gone"

# A custom logo the user set themselves is never touched.
CUSTOM_DIR="$WORK/config-custom"
mkdir -p "$CUSTOM_DIR/fastfetch"
printf '%s\n' "$WORK/mine.png" >"$WORK/mine.png"
cat >"$CUSTOM_DIR/fastfetch/config.jsonc" <<EOF
{
  "logo": {
    "type": "kitty-direct",
    "source": "$WORK/mine.png",
  },
}
EOF
cp -f "$CUSTOM_DIR/fastfetch/config.jsonc" "$WORK/custom.before"
fixture="$(os_release_fixture custom arch '')"
(
  export HOME="$WORK/home" XDG_CONFIG_HOME="$CUSTOM_DIR" KOOLDOTS_OS_RELEASE="$fixture" DOTFILES_DIR="$REPO"
  _set_fastfetch_distro_logo
) >/dev/null 2>&1
it "a custom logo path is left alone"
if cmp -s "$WORK/custom.before" "$CUSTOM_DIR/fastfetch/config.jsonc"; then pass_msg
else fail "a custom logo path was rewritten"; fi

# --- the shipped configs ----------------------------------------------------
CONFIG="$REPO/config/fastfetch/config.jsonc"
it "the shipped config.jsonc uses default.png"
assert_contains "$CONFIG" 'images/default.png' "the source is default.png"

it "the shipped config.jsonc no longer enables the small logo"
assert_count_re 0 "$CONFIG" '^[[:space:]]*"type"[[:space:]]*:[[:space:]]*"small"'

it "every shipped kooldots config points at default.png"
miss=""
for f in "$REPO"/config/fastfetch/kooldots-*.jsonc; do
  [ -f "$f" ] || continue
  grep -qF 'images/default.png' "$f" || miss="$miss $(basename "$f")"
done
if [ -z "$miss" ]; then pass_msg; else fail "not repointed:$miss"; fi

it "the fallback image the mapping names exists"
if [ -f "$IMAGES/linux-icon-box.png" ]; then pass_msg
else fail "$IMAGES/linux-icon-box.png is missing"; fi

summary "test-fastfetch-logo"
