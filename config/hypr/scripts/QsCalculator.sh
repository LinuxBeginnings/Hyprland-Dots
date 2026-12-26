#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Open the calculator: the Quickshell applet (~/.config/quickshell/calculator).
#
# Subcommands:
#   toggle | open | close   show or hide the calculator, starting the panel if needed
#   theme MODE              switch theme: wallust (system) or catppuccin

set -u

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
widget_dir="$config_home/quickshell/calculator"
qs_target="calculator"

have() { command -v "$1" >/dev/null 2>&1; }

qs_ipc() { quickshell ipc -p "$widget_dir" call "$qs_target" "$@" >/dev/null 2>&1; }

panel_available() {
  have quickshell && [ -f "$widget_dir/shell.qml" ]
}

launch_panel() {
  quickshell -p "$widget_dir" --daemonize >/dev/null 2>&1

  local attempt
  for attempt in $(seq 1 50); do
    sleep 0.1
    qs_ipc ready && return 0
  done

  printf 'quickshell did not start\n' >&2
  return 1
}

case "${1:-toggle}" in
  toggle)
    if panel_available; then
      qs_ipc toggle && exit 0
      launch_panel && qs_ipc open && exit 0
    fi
    printf 'quickshell calculator unavailable\n' >&2
    exit 1
    ;;
  open)
    if panel_available; then
      qs_ipc open && exit 0
      launch_panel && qs_ipc open && exit 0
    fi
    printf 'quickshell calculator unavailable\n' >&2
    exit 1
    ;;
  close)
    qs_ipc close
    ;;
  theme)
    if [ -n "${2:-}" ]; then
      qs_ipc setTheme "$2"
    else
      printf 'usage: %s theme wallust|catppuccin\n' "$0" >&2
      exit 2
    fi
    ;;
  *)
    printf 'usage: %s [toggle|open|close|theme MODE]\n' "$0" >&2
    exit 2
    ;;
esac
