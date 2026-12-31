#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Shared by the optional lyrics shortcut and Waybar button.
set -uo pipefail

report() {
  printf 'Lyrics: %s\n' "$1" >&2
  if command -v notify-send >/dev/null; then
    notify-send "Lyrics" "$1" || true
  fi
}

# Resolve shared packages and user installations through the session PATH.
if ! app=$(type -P isai); then
  report "ISAI is missing from PATH. See docs/HOWTO-Use-Lyrics.md for shared installation."
  exit 127
fi
if ! command -v kitty >/dev/null; then
  report "Install Kitty to open the lyrics window."
  exit 127
fi

# Follow the same Kitty palette as WallustSwww.sh, including after a
# wallpaper change. Respect custom palette paths and explicit CLI themes.
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
palette="${ISAI_PALETTE:-${MUSIC_AESTHETIC_PALETTE:-}}"
if [[ -z $palette ]]; then
  palette="$config_home/hypr/UserConfigs/kitty-themes/01-Wallust.conf"
  if [[ ! -s $palette ]]; then
    palette="$config_home/kitty/kitty-themes/01-Wallust.conf"
  fi
fi
theme_args=()
if [[ -f $palette && -r $palette && -s $palette ]]; then
  export ISAI_PALETTE="$palette"
  theme_args=(--theme wallust)
  for arg in "$@"; do
    case "$arg" in
      --theme|--theme=*|-t|-t?*) theme_args=(); break ;;
    esac
  done
fi

# No audio capture.
"$app" --toggle --no-visualizer "${theme_args[@]}" "$@" || {
  result=$?
  report "Could not toggle lyrics. Check for a fullscreen app or run isai --check."
  exit "$result"
}
