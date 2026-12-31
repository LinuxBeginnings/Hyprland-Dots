#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Driver and helper script for the Quickshell App Launcher
# (~/.config/quickshell/kool-launcher).
#
# Subcommands:
#   toggle                          show or hide the launcher (default)
#   open [MODE] [--query TEXT]      open launcher (apps|files|term|window)
#   close                           hide the launcher
#   mode MODE                       open launcher in apps|files|term|window mode
#   theme wallust|catppuccin|toggle switch theme mode
#   wallpaper                       print focused monitor's current wallpaper path
#   isOpen | ready                  query Quickshell IPC state

set -u

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
scripts_dir="$config_home/hypr/scripts"
script_self_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_widget_dir="$(cd -- "$script_self_dir/../../quickshell/kool-launcher" 2>/dev/null && pwd || true)"

if [ -f "$config_home/quickshell/kool-launcher/shell.qml" ]; then
  widget_dir="$config_home/quickshell/kool-launcher"
elif [ -n "$repo_widget_dir" ] && [ -f "$repo_widget_dir/shell.qml" ]; then
  widget_dir="$repo_widget_dir"
else
  widget_dir="$config_home/quickshell/kool-launcher"
fi

qs_target="kool-launcher"
rofi_fallback="$scripts_dir/RofiLauncher.sh"

have() { command -v "$1" >/dev/null 2>&1; }
err() { printf '%s\n' "$1" >&2; }

qs_ipc() {
  quickshell ipc -p "$widget_dir" call "$qs_target" "$@" >/dev/null 2>&1
}

panel_available() {
  have quickshell && [ -f "$widget_dir/shell.qml" ]
}

launch_panel() {
  quickshell -p "$widget_dir" --daemonize >/dev/null 2>&1

  local attempt
  for ((attempt = 1; attempt <= 50; attempt++)); do
    sleep 0.1
    qs_ipc ready && return 0
  done

  err "quickshell kool-launcher did not start"
  return 1
}

resolve_wallpaper() {
  if [ -x "$scripts_dir/RofiFocusedWallpaperLink.sh" ]; then
    "$scripts_dir/RofiFocusedWallpaperLink.sh" >/dev/null 2>&1 || true
  elif [ -x "$script_self_dir/RofiFocusedWallpaperLink.sh" ]; then
    "$script_self_dir/RofiFocusedWallpaperLink.sh" >/dev/null 2>&1 || true
  fi

  local candidate="" resolved=""
  for candidate in \
    "$config_home/hypr/rofi/.current_wallpaper_focused" \
    "$config_home/hypr/rofi/.current_wallpaper" \
    "$config_home/hypr/wallpaper_effects/.wallpaper_current"; do
    if [ -L "$candidate" ]; then
      resolved="$(readlink -f "$candidate" 2>/dev/null || true)"
      if [ -n "$resolved" ] && [ -f "$resolved" ]; then
        printf '%s\n' "$resolved"
        return 0
      fi
    fi
    if [ -f "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done

  if [ -x "$scripts_dir/QsWallpaper.sh" ]; then
    resolved="$("$scripts_dir/QsWallpaper.sh" current 2>/dev/null || true)"
    if [ -n "$resolved" ] && [ -f "$resolved" ]; then
      printf '%s\n' "$resolved"
      return 0
    fi
  fi

  return 1
}

open_panel() {
  local mode="${1:-apps}"
  local query="${2:-}"
  if [ -n "$query" ]; then
    qs_ipc openWith "$mode" "$query" && return 0
    launch_panel && qs_ipc openWith "$mode" "$query"
    return $?
  fi
  if [ -n "$mode" ] && [ "$mode" != "apps" ]; then
    qs_ipc openMode "$mode" && return 0
    launch_panel && qs_ipc openMode "$mode"
    return $?
  fi
  qs_ipc open && return 0
  launch_panel && qs_ipc open
}

toggle_panel() {
  qs_ipc toggle && return 0
  launch_panel && qs_ipc open
}

case "${1:-toggle}" in
  toggle)
    if panel_available; then
      toggle_panel && exit 0
    fi
    if [ -x "$rofi_fallback" ]; then
      exec "$rofi_fallback"
    fi
    err "quickshell kool-launcher unavailable"
    exit 1
    ;;
  open)
    shift
    mode="apps"
    query=""
    while [ $# -gt 0 ]; do
      case "$1" in
        apps|files|term|window)
          mode="$1"
          shift
          ;;
        --query)
          query="${2:-}"
          shift 2 || shift
          ;;
        *)
          err "unexpected argument: $1"
          exit 2
          ;;
      esac
    done
    if panel_available; then
      open_panel "$mode" "$query" && exit 0
    fi
    if [ -x "$rofi_fallback" ]; then
      exec "$rofi_fallback"
    fi
    err "quickshell kool-launcher unavailable"
    exit 1
    ;;
  mode)
    target_mode="${2:-apps}"
    case "$target_mode" in
      apps|files|term|window) ;;
      *)
        err "usage: $0 mode apps|files|term|window"
        exit 2
        ;;
    esac
    if panel_available; then
      qs_ipc openMode "$target_mode" && exit 0
      launch_panel && qs_ipc openMode "$target_mode" && exit 0
    fi
    err "quickshell kool-launcher unavailable"
    exit 1
    ;;
  close)
    qs_ipc close
    ;;
  isOpen)
    qs_ipc isOpen
    ;;
  ready)
    qs_ipc ready
    ;;
  wallpaper)
    resolve_wallpaper
    ;;
  theme)
    theme_mode="${2:-}"
    case "$theme_mode" in
      wallust|catppuccin)
        qs_ipc setTheme "$theme_mode" || {
          launch_panel && qs_ipc setTheme "$theme_mode"
        }
        ;;
      toggle)
        qs_ipc toggleTheme || {
          launch_panel && qs_ipc toggleTheme
        }
        ;;
      *)
        err "usage: $0 theme wallust|catppuccin|toggle"
        exit 2
        ;;
    esac
    ;;
  -h|--help|help)
    cat <<EOF
Usage: $(basename "$0") [toggle|open [MODE] [--query TEXT]|close|mode MODE|theme MODE|wallpaper|isOpen|ready]

Modes:
  apps      Desktop applications (most recently used on top)
  files     Simple file manager starting at \$HOME
  term      Run executables/commands without desktop files
  window    Currently open Hyprland windows

Themes:
  wallust     Follow system Wallust palette (default)
  catppuccin  Catppuccin Mocha override
  toggle      Switch between Wallust and Catppuccin
EOF
    ;;
  *)
    err "usage: $0 [toggle|open [MODE] [--query TEXT]|close|mode MODE|theme MODE|wallpaper|isOpen|ready]"
    exit 2
    ;;
esac
