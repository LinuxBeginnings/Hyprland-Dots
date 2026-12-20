#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Hyprlauncher toggle script and terminal-command setup.
#
# Falls back to RofiLauncher.sh when hyprlauncher is not installed.

SCRIPTSDIR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
COMMANDS_FILE="$CONFIG_DIR/hyprlauncher-commands.conf"
APPS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"

if ! command -v hyprlauncher >/dev/null 2>&1; then
  case "${1:-}" in
  --daemon) exit 0 ;;
  esac
  exec "$SCRIPTSDIR/RofiLauncher.sh"
fi

# Turn each line of hyprlauncher-commands.conf into a terminal desktop entry.
# hyprlauncher's desktop finder lists them as apps and runs them in kitty
# because they carry Terminal=true and hyprlauncher.conf sets desktop_terminal.
sync_terminal_commands() {
  [ -f "$COMMANDS_FILE" ] || return 0
  mkdir -p "$APPS_DIR" 2>/dev/null || return 0

  local seen=()
  local line name cmd icon slug desktop base tmp keep s f
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
    '' | '#'*) continue ;;
    esac

    IFS='|' read -r name cmd icon <<<"$line"
    name="${name#"${name%%[![:space:]]*}"}"
    name="${name%"${name##*[![:space:]]}"}"
    cmd="${cmd#"${cmd%%[![:space:]]*}"}"
    cmd="${cmd%"${cmd##*[![:space:]]}"}"
    icon="${icon#"${icon%%[![:space:]]*}"}"
    icon="${icon%"${icon##*[![:space:]]}"}"
    [ -n "$name" ] && [ -n "$cmd" ] || continue
    [ -n "$icon" ] || icon="utilities-terminal"

    slug="$(printf '%s' "$name" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+|-+$//g')"
    [ -n "$slug" ] || slug="command"
    base="hyprlauncher-command-${slug}.desktop"
    desktop="$APPS_DIR/$base"
    seen+=("$base")

    tmp="${desktop}.tmp.$$"
    {
      printf '%s\n' '[Desktop Entry]'
      printf '%s\n' 'Type=Application'
      printf 'Name=%s\n' "$name"
      printf 'Exec=%s\n' "$cmd"
      printf 'Icon=%s\n' "$icon"
      printf '%s\n' 'Terminal=true'
      printf '%s\n' 'NoDisplay=false'
      printf '%s\n' 'Categories=Utility;'
    } >"$tmp" 2>/dev/null || {
      rm -f "$tmp"
      continue
    }

    if [ -f "$desktop" ] && cmp -s "$tmp" "$desktop"; then
      rm -f "$tmp"
    else
      mv -f "$tmp" "$desktop" 2>/dev/null || rm -f "$tmp"
    fi
  done <"$COMMANDS_FILE"

  # Remove entries that are no longer in the commands file.
  for f in "$APPS_DIR"/hyprlauncher-command-*.desktop; do
    [ -e "$f" ] || continue
    base="$(basename "$f")"
    keep=0
    for s in "${seen[@]}"; do
      if [ "$s" = "$base" ]; then
        keep=1
        break
      fi
    done
    [ "$keep" -eq 1 ] || rm -f "$f"
  done
}

case "${1:-}" in
--daemon)
  # Start the daemon without showing the window if it is not running yet.
  if ! pgrep -x hyprlauncher >/dev/null 2>&1; then
    sync_terminal_commands || true
    hyprlauncher -d >/dev/null 2>&1 &
  fi
  exit 0
  ;;
esac

sync_terminal_commands || true
exec hyprlauncher -t
