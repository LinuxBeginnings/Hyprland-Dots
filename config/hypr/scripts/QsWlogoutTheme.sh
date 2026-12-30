#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Open Wlogout Theme selector: Quickshell applet (~/.config/quickshell/wlogout-theme).
# Falls back to the Rofi-based menu (RofiWlogoutTheme.sh --rofi) when Quickshell is unavailable.
#
# Subcommands:
#   toggle | open | close   show or hide the menu, starting the panel if needed
#   select                  open quickshell menu if available, otherwise rofi menu
#   apply PRESET            apply theme directly
#   backup                  backup current wlogout configuration
#   preview                 launch wlogout to preview current theme

set -u

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
widget_dir="$config_home/quickshell/wlogout-theme"
qs_target="wlogout-theme"
scripts_dir="$config_home/hypr/scripts"
rofi_script="$scripts_dir/RofiWlogoutTheme.sh"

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

case "${1:-select}" in
  toggle)
    if panel_available; then
      qs_ipc toggle && exit 0
      launch_panel && qs_ipc open && exit 0
    fi
    if [ -x "$rofi_script" ]; then
      exec "$rofi_script" --rofi
    fi
    printf 'wlogout theme selector unavailable\n' >&2
    exit 1
    ;;
  open)
    if panel_available; then
      qs_ipc open && exit 0
      launch_panel && qs_ipc open && exit 0
    fi
    if [ -x "$rofi_script" ]; then
      exec "$rofi_script" --rofi
    fi
    printf 'wlogout theme selector unavailable\n' >&2
    exit 1
    ;;
  close)
    qs_ipc close
    ;;
  select)
    if panel_available; then
      qs_ipc open && exit 0
      launch_panel && qs_ipc open && exit 0
    fi
    if [ -x "$rofi_script" ]; then
      exec "$rofi_script" --rofi
    fi
    printf 'wlogout theme selector unavailable\n' >&2
    exit 1
    ;;
  apply)
    shift
    if [ -n "${1:-}" ]; then
      exec "$rofi_script" --silent --theme "$1"
    else
      printf 'usage: %s apply PRESET\n' "$0" >&2
      exit 2
    fi
    ;;
  backup)
    exec "$rofi_script" --backup
    ;;
  preview)
    exec "$scripts_dir/Wlogout.sh"
    ;;
  *)
    printf 'usage: %s [toggle|open|close|select|apply PRESET|backup|preview]\n' "$0" >&2
    exit 2
    ;;
esac
