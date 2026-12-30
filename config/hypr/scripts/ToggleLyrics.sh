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

# Leave the user's theme and player selection intact. No audio capture.
"$app" --toggle --no-visualizer "$@" || {
  result=$?
  report "Could not toggle lyrics. Check for a fullscreen app or run isai --check."
  exit "$result"
}
