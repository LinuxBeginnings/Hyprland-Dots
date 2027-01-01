#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
set -euo pipefail
# Wallust v3/v4 compatibility
wallust_args=()
# shellcheck source=/dev/null
if [ -f "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/WallustConfig.sh" ]; then
  . "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/WallustConfig.sh"
elif [ -f "${BASH_SOURCE[0]%/*}/WallustConfig.sh" ]; then
  . "${BASH_SOURCE[0]%/*}/WallustConfig.sh"
fi
# Signals the terminal, never a CLI invocation of it.
# shellcheck source=/dev/null
if [ -f "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/TerminalSignal.sh" ]; then
  . "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/TerminalSignal.sh"
elif [ -f "${BASH_SOURCE[0]%/*}/TerminalSignal.sh" ]; then
  . "${BASH_SOURCE[0]%/*}/TerminalSignal.sh"
fi

# SPDX-FileCopyrightText: 2025-present Ahum Maitra theahummaitra@gmail.com
#
# SPDX-License-Identifier: 	GPL-3.0-or-later

# Repository url : https://github.com/TheAhumMaitra/cautious-waddle

require() {
  command -v "$1" >/dev/null 2>&1 || {
    printf '%s\n' "Missing dependency: $1" >&2
    exit 127
  }
}

# notify-send is optional
have_notify() { command -v notify-send >/dev/null 2>&1; }
capture_current_layout() {
  if [ -x "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/ChangeLayout.sh" ]; then
    "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/ChangeLayout.sh" --no-notify current 2>/dev/null | awk 'NF {print; exit}'
    return 0
  fi
  if command -v jq >/dev/null 2>&1; then
    hyprctl -j activeworkspace 2>/dev/null | jq -r '.tiledLayout // .tiled_layout // empty'
  else
    hyprctl getoption general:layout 2>/dev/null | awk 'NR==1 {print $2}'
  fi
}
restore_layout_after_reload() {
  local layout="$1"
  [ -n "$layout" ] || return 0

  if [ -x "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/ChangeLayout.sh" ]; then
    "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/ChangeLayout.sh" --no-notify "$layout" >/dev/null 2>&1 || true
  fi
}
reload_hypr_preserve_layout() {
  command -v hyprctl >/dev/null 2>&1 || return 0

  local active_layout
  active_layout="$(capture_current_layout || true)"

  hyprctl reload config-only >/dev/null 2>&1 || true
  sleep 0.1
  restore_layout_after_reload "$active_layout"
}
# Cache theme list to avoid slow re-enumeration on every invocation
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}"
theme_cache="${cache_dir}/wallust_theme_list.txt"
cache_max_age=86400 # seconds

theme_state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/hypr"
global_theme_file="$theme_state_dir/global_theme"
legacy_global_theme_file="$cache_dir/.global_theme"

read_global_theme() {
  local theme=""
  if [ -f "$global_theme_file" ]; then
    theme="$(tr -d '\r\n' < "$global_theme_file" | awk '{$1=$1};1')"
  elif [ -f "$legacy_global_theme_file" ]; then
    theme="$(tr -d '\r\n' < "$legacy_global_theme_file" | awk '{$1=$1};1')"
  fi
  printf '%s' "$theme"
}

save_global_theme() {
  local theme="$1"
  mkdir -p "$theme_state_dir" "$cache_dir"
  printf '%s\n' "$theme" > "$global_theme_file"
  printf '%s\n' "$theme" > "$legacy_global_theme_file"
}

clear_global_theme() {
  rm -f "$global_theme_file" "$legacy_global_theme_file"
}

MARKER="👉"
WALLPAPER_THEME_OPT="Theme set by wallpaper"

build_theme_list() {
  wallust "${wallust_args[@]}" theme list \
    | awk '/^- /{sub(/^- /,""); sub(/ \(.*$/, ""); print}'
}

build_menu_options() {
  local active="$1"
  if [ -z "$active" ]; then
    printf '%s %s\n' "$MARKER" "$WALLPAPER_THEME_OPT"
  else
    printf '%s\n' "$WALLPAPER_THEME_OPT"
  fi

  if [ -s "$theme_cache" ]; then
    while IFS= read -r t; do
      [ -n "$t" ] || continue
      if [ "$t" = "$active" ]; then
        printf '%s %s\n' "$MARKER" "$t"
      else
        printf '%s\n' "$t"
      fi
    done < "$theme_cache"
  else
    while IFS= read -r t; do
      [ -n "$t" ] || continue
      if [ "$t" = "$active" ]; then
        printf '%s %s\n' "$MARKER" "$t"
      else
        printf '%s\n' "$t"
      fi
    done < <(build_theme_list)
  fi
}

update_theme_cache() {
  mkdir -p "$cache_dir"
  local tmp
  tmp="$(mktemp "${cache_dir}/wallust-theme-list.XXXXXX")"
  if build_theme_list > "$tmp"; then
    if [ -s "$tmp" ]; then
      mv "$tmp" "$theme_cache"
      return 0
    fi
  fi
  rm -f "$tmp"
  return 1
}

if [[ "${1:-}" == "--current" ]]; then
  current_global_theme="$(read_global_theme)"
  printf '%s\n' "${current_global_theme:-$WALLPAPER_THEME_OPT}"
  exit 0
fi

if command -v wallust >/dev/null 2>&1; then
  cache_mtime=$(stat -c %Y "$theme_cache" 2>/dev/null || echo 0)
  cache_age=$(( $(date +%s) - cache_mtime ))
  if [ ! -s "$theme_cache" ] || [ "$cache_age" -gt "$cache_max_age" ]; then
    update_theme_cache || true
  fi
fi

if [[ "${1:-}" == "--list" ]]; then
  printf '%s\n' "$WALLPAPER_THEME_OPT"
  if [ -s "$theme_cache" ]; then
    while IFS= read -r t; do
      [ -n "$t" ] || continue
      printf '%s\n' "$t"
    done < "$theme_cache"
  elif command -v wallust >/dev/null 2>&1; then
    while IFS= read -r t; do
      [ -n "$t" ] || continue
      printf '%s\n' "$t"
    done < <(build_theme_list)
  fi
  exit 0
fi

ensure_wallust_waybar_style() {
  local waybar_style="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/style.css"
  local colors_file="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/wallust/colors-waybar.css"
  local styles_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/style"
  [ -f "$colors_file" ] || return 0
  if [ -f "$waybar_style" ] || [ -L "$waybar_style" ]; then
    return 0
  fi
  local candidates=(
    "Wallust-Chroma-Fusion.css"
    "Wallust-ML4W-modern.css"
    "Wallust-Colored.css"
    "Wallust-Box-type.css"
    "Wallust-Simple.css"
  )
  for candidate in "${candidates[@]}"; do
    if [ -f "$styles_dir/$candidate" ]; then
      ln -sf "$styles_dir/$candidate" "$waybar_style"
      break
    fi
  done
}
reload_running_cava_colors() {
  # CAVA supports SIGUSR2 to reload colors without full audio reinitialization.
  if pgrep -x cava >/dev/null 2>&1; then
    pkill -USR2 -x cava >/dev/null 2>&1 || true
  fi
}

# Native Lua socket evaluation: re-evaluates decorations and applies fresh Wallust colors
# directly within Hyprland's embedded Lua state via hl.config (~9ms, zero compositor stall).
apply_hypr_border_fallback() {
  command -v hyprctl >/dev/null 2>&1 || return 0

  hyprctl eval '
    local home = os.getenv("HOME") or ""
    local ok = pcall(dofile, home .. "/.config/hypr/UserConfigs/user_decorations.lua")
    if not ok then pcall(dofile, home .. "/.config/hypr/lua/decorations.lua") end
    local hok, helper = pcall(dofile, home .. "/.config/hypr/lua/user_decorations_helper.lua")
    if hok and helper and helper.load_wallust_colors then
      local wallust = helper.load_wallust_colors(home .. "/.config/hypr/wallust/wallust-hyprland.conf")
      if wallust then
        local c12 = wallust.color12 or "rgba(8db4ffff)"
        local c10 = wallust.color10 or "rgba(5f6578ff)"
        local c15 = wallust.color15 or c12
        local c0  = wallust.color0  or "rgba(0f111aff)"
        hl.config({
          general = { col = { active_border = c12, inactive_border = c10 } },
          decoration = { shadow = { color = c12, color_inactive = c10 } },
          group = { col = { border_active = c15 }, groupbar = { col = { active = c0 } } }
        })
      end
    end
  ' >/dev/null 2>&1 || true
}

is_cli_set=0
if [[ "${1:-}" == "--set" ]]; then
  is_cli_set=1
  choice="${2:-}"
  if [[ -z "$choice" ]]; then
    exit 1
  fi
  choice="${choice#"$MARKER "}"
  choice="$(echo "$choice" | awk '{$1=$1};1')"
  if [[ "$choice" != "$WALLPAPER_THEME_OPT" ]]; then
    require wallust
  fi
else
  require wallust
  require rofi

  # Prompt for theme; guard -e on cancel
  set +e
  "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/RofiFocusedWallpaperLink.sh" >/dev/null 2>&1 || true
  current_global_theme="$(read_global_theme)"
  menu_options="$(build_menu_options "$current_global_theme")"

  # Pre-select the marked row. The marker is the only statement of which theme is
  # active - it is what build_menu_options decided from the cache - so the row is
  # found in the list rather than recomputed here and left to drift.
  default_row=0
  row=0
  while IFS= read -r option_line; do
    if [[ "$option_line" == "$MARKER "* ]]; then
      default_row=$row
      break
    fi
    row=$((row + 1))
  done <<<"$menu_options"

  if [[ -n "$menu_options" ]]; then
    choice="$(printf '%s\n' "$menu_options" | rofi -dmenu -i -p 'Select Global Theme' -config "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config.rasi" -selected-row "$default_row")"
  else
    choice=""
  fi
  prompt_status=$?
  set -e

  # Exit cleanly on cancel or empty selection
  if (( prompt_status != 0 )) || [[ -z "${choice}" ]]; then
    exit 0
  fi

  choice="${choice#"$MARKER "}"
  choice="$(echo "$choice" | awk '{$1=$1};1')"
fi

# Check if reverting to wallpaper-based theme
if [[ "$choice" == "$WALLPAPER_THEME_OPT" ]]; then
  clear_global_theme
  have_notify && notify-send -a ThemeChanger \
    -h string:x-dunst-stack-tag:themechanger \
    "Global theme reset" "Theme set by wallpaper"
  if [ -z "${KOOLDOTS_HYPR_DIR:-}" ]; then
    if [ -x "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/WallustSwww.sh" ]; then
      "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/WallustSwww.sh"
    fi
    if [ "$is_cli_set" -eq 0 ] && [ -x "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/Refresh.sh" ]; then
      "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/Refresh.sh" &
    fi
  fi
  exit 0
fi

# Persist global theme selection
save_global_theme "$choice"

# Record time before applying so we can wait for fresh template outputs
start_ts=$(date +%s)
# Notify quickly so users get feedback immediately
have_notify && notify-send -a ThemeChanger \
  -h string:x-dunst-stack-tag:themechanger \
  "Applying theme" "Selected: ${choice}"

# Apply the theme and report result
wallust_log="${XDG_CACHE_HOME:-$HOME/.cache}/wallust/themechanger.log"
mkdir -p "$(dirname "$wallust_log")"
if wallust "${wallust_args[@]}" theme -- "${choice}" >"$wallust_log" 2>&1; then
  have_notify && notify-send -a ThemeChanger \
    -h string:x-dunst-stack-tag:themechanger \
    "Global theme changed" "Selected: ${choice}"

  # Wait until template targets exist, are newer than start_ts, and are stable (size/mtime stops changing)
  # Ensure Ghostty, Witty, Foot and GTK-3.0 directories exist so Wallust can write targets even if not yet created
  mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/ghostty-themes" \
    "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/witty-themes" \
    "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/foot-themes" \
    "${XDG_CONFIG_HOME:-$HOME/.config}/gtk-3.0" || true

  targets=(
    "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/wallust/colors-waybar.css"
    "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/wallust/colors-rofi.rasi"
    "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/wallust/wallust-hyprland.conf"
  )

  # Normalize Ghostty palette syntax in case upstream templates or older targets used ':'
  ghostty_conf="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/ghostty-themes/01-Wallust.conf"
  if [ -f "$ghostty_conf" ]; then
    sed -i -E 's/^(\s*palette\s*=\s*)([0-9]{1,2}):/\1\2=/' "$ghostty_conf" 2>/dev/null || true
  fi

  # Phase 1: appearance + freshness
  for _ in $(seq 1 100); do # up to ~10s
    ok=1
    for f in "${targets[@]}"; do
      [ -s "$f" ] || { ok=0; break; }
      mtime=$(stat -c %Y "$f" 2>/dev/null || echo 0)
      [ "$mtime" -ge "$start_ts" ] || { ok=0; break; }
    done
    [ $ok -eq 1 ] && break
    sleep 0.1
  done

  # Phase 2: stability (avoid reading half-written files)
  if [ $ok -eq 1 ]; then
    for _ in 1 2 3; do
      sizes_a=(); mtimes_a=()
      for f in "${targets[@]}"; do
        sizes_a+=("$(stat -c %s "$f" 2>/dev/null || echo 0)")
        mtimes_a+=("$(stat -c %Y "$f" 2>/dev/null || echo 0)")
      done
      sleep 0.15
      sizes_b=(); mtimes_b=()
      for f in "${targets[@]}"; do
        sizes_b+=("$(stat -c %s "$f" 2>/dev/null || echo 0)")
        mtimes_b+=("$(stat -c %Y "$f" 2>/dev/null || echo 0)")
      done
      if [ "${sizes_a[*]}" = "${sizes_b[*]}" ] && [ "${mtimes_a[*]}" = "${mtimes_b[*]}" ]; then
        break
      fi
    done
  else
    # As a safety net, wait a bit to avoid racing rofi reload against template writes
    sleep 0.5
  fi

  if [ "${ok:-0}" -ne 1 ]; then
    have_notify && notify-send -u critical -a ThemeChanger \
      -h string:x-dunst-stack-tag:themechanger \
      "Theme files not updated" "See: $wallust_log"
    exit 1
  fi

  # Small cushion before refresh to mirror wallpaper flow
  sleep 0.2
  # Normalize Rofi selection colors to use the palette's accent (color12)
  rofi_colors="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/wallust/colors-rofi.rasi"
  if [ -f "$rofi_colors" ]; then
    # The accent is what the template wrote to active-background, which carries
    # color12: wallust puts its accent there and WallustConfig.sh moves
    # butterpal's there. Reading color13 here would put an ANSI hue back over it.
    accent_hex=$(sed -n 's/^\s*active-background:\s*\(#[0-9A-Fa-f]\{6\}\).*/\1/p' "$rofi_colors" | head -n1)
    if [ -n "$accent_hex" ]; then
      sed -i -E "s|^(\s*selected-normal-background:\s*).*$|\1$accent_hex;|" "$rofi_colors"
      sed -i -E "s|^(\s*selected-active-background:\s*).*$|\1$accent_hex;|" "$rofi_colors"
      sed -i -E "s|^(\s*selected-urgent-background:\s*).*$|\1$accent_hex;|" "$rofi_colors"
      sed -i -E "s|^(\s*selected-normal-foreground:\s*).*$|\1#000000;|" "$rofi_colors"
      sed -i -E "s|^(\s*selected-active-foreground:\s*).*$|\1#000000;|" "$rofi_colors"
      sed -i -E "s|^(\s*selected-urgent-foreground:\s*).*$|\1#000000;|" "$rofi_colors"
    fi
  fi

  if [ -z "${KOOLDOTS_HYPR_DIR:-}" ]; then
    apply_hypr_border_fallback
    if [ "${HYPR_FULL_RELOAD_ON_THEME:-0}" = "1" ] || [ "${KOOLDOTS_FULL_RELOAD_ON_WALLPAPER:-0}" = "1" ]; then
      reload_hypr_preserve_layout
    fi
    ensure_wallust_waybar_style
    reload_running_cava_colors

    # Refresh bars/menus after files are ready. In CLI --set mode (called by
    # Control Center), avoid Refresh.sh's `pkill qs` so the Control Center stays open.
    if [ "$is_cli_set" -eq 1 ]; then
      if [ -x "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/WaybarStartup.sh" ]; then
        "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/WaybarStartup.sh" --restart >/dev/null 2>&1 &
      elif command -v waybar-msg >/dev/null 2>&1; then
        waybar-msg cmd reload >/dev/null 2>&1 || true
      else
        pkill -SIGUSR2 waybar >/dev/null 2>&1 || true
      fi
      if command -v swaync-client >/dev/null 2>&1; then
        (swaync-client -R -rs --skip-wait >/dev/null 2>&1 &)
      fi
      if [ -x "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/RainbowBordersStartup.sh" ]; then
        "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/RainbowBordersStartup.sh" >/dev/null 2>&1 &
      fi
    elif [ -x "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/Refresh.sh" ]; then
      "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/Refresh.sh" >/dev/null 2>&1 || true
    else
      if command -v waybar-msg >/dev/null 2>&1; then
        waybar-msg cmd reload >/dev/null 2>&1 || true
      else
        pkill -SIGUSR2 waybar >/dev/null 2>&1 || true
      fi
    fi

    # Ask kitty to reload its config so the new 01-Wallust.conf is picked up
    signal_terminal_app kitty SIGUSR1 >/dev/null 2>&1 || true

    # Ask ghostty to reload its config so the updated wallust.conf is applied
    signal_terminal_app ghostty SIGUSR2 >/dev/null 2>&1 || true

    # Reload foot and foot --server if Foot is set to follow the wallpaper/global palette
    if [ -x "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/Foot_themes.sh" ]; then
      foot_cur="$("${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/Foot_themes.sh" --current 2>/dev/null || true)"
      if [ "$foot_cur" = "Set by wallpaper" ]; then
        "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/Foot_themes.sh" --reload-only >/dev/null 2>&1 || true
      fi
    fi
  fi
else
  have_notify && notify-send -u critical -a ThemeChanger \
    -h string:x-dunst-stack-tag:themechanger \
    "Failed to apply theme" "See: $wallust_log"
  exit 1
fi
