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

# Hyprland may start before the login shell adds the user's bin directory.
app=$(command -v isai) || app="$HOME/.local/bin/isai"
if [[ ! -f $app || ! -x $app ]]; then
  report "Install ISAI in standalone mode. See docs/HOWTO-Use-Lyrics.md."
  exit 127
fi
if ! command -v kitty >/dev/null; then
  report "Install Kitty to open the lyrics window."
  exit 127
fi

# Match the desktop palette when Wallust has generated one. An explicit
# --theme argument always takes precedence.
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
palette="$config_home/kitty/kitty-themes/01-Wallust.conf"
kooldots_palette="$config_home/hypr/UserConfigs/kitty-themes/01-Wallust.conf"
if [[ -f $kooldots_palette ]]; then
  palette=$kooldots_palette
fi
theme_args=()
if [[ -f $palette ]] && [[ " $* " != *" --theme "* ]]; then
  theme_args+=(--theme wallust)
fi

# No audio capture.
"$app" --toggle --no-visualizer "${theme_args[@]}" "$@" || {
  result=$?
  report "Could not toggle lyrics. Check for a fullscreen app or run isai --check."
  exit "$result"
}
