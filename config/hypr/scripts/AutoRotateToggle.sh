#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Waybar status + toggle for AutoRotate.py, and the script the keybind runs.
#
#   status   Waybar JSON: on/off. The text is empty when auto-rotation was not
#            opted in (the module is hidden then, so a laptop without a
#            convertible sensor never grows an icon).
#   toggle   freeze or resume rotation; the daemon keeps running
#   on|off   set the state explicitly
#
# The Waybar module re-renders on RTMIN+10. Signal 8 is the layout module and
# 9 the night light, so 10 is the next free one.
set -uo pipefail

CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
ROTATE="$CONFIG/hypr/scripts/AutoRotate.py"
OPT_IN="$CONFIG/autorotate/enabled"
SIGNAL=10

notify() {
  command -v notify-send >/dev/null 2>&1 && notify-send -u low "Screen auto-rotation" "$1" || true
}

refresh() {
  pkill -RTMIN+"$SIGNAL" waybar 2>/dev/null || true
}

opted_in() {
  [ -f "$OPT_IN" ] && [ -f "$ROTATE" ]
}

status() {
  if ! opted_in; then
    printf '{"text":"","class":"off","tooltip":"Screen auto-rotation is not enabled on this computer (copy.sh --autorotate)"}\n'
    return 0
  fi
  if "$ROTATE" status >/dev/null 2>&1; then
    printf '{"text":"⟳","class":"on","tooltip":"Auto-rotation is on: the screen follows the device. Click to freeze it."}\n'
  else
    printf '{"text":"⟳","class":"off","tooltip":"Auto-rotation is off: the screen stays as it is. Click to follow the device."}\n'
  fi
}

switch_state() {
  local want=$1
  if ! opted_in; then
    notify "Not enabled on this computer. Run copy.sh --autorotate."
    return 1
  fi
  if ! "$ROTATE" "$want" >/dev/null 2>&1; then
    notify "Could not switch auto-rotation."
    return 1
  fi
  if [ "$want" = "toggle" ]; then
    if "$ROTATE" status >/dev/null 2>&1; then
      notify "Following the device."
    else
      notify "Frozen."
    fi
  elif [ "$want" = "on" ]; then
    notify "Following the device."
  else
    notify "Frozen."
  fi
  refresh
}

case "${1:-status}" in
  status) status ;;
  toggle | on | off) switch_state "$1" ;;
  *)
    echo "usage: $(basename "$0") [status|toggle|on|off]" >&2
    exit 2
    ;;
esac
