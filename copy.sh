#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   Orchestrates copying/upgrading LinuxBeginnings's Hyprland dotfiles into ${XDG_CONFIG_HOME:-$HOME/.config}.
#   Handles interactive prompts, backups/restores, per-app tweaks, and express mode.
#
# Layout (high-level; future modularization targets):
#   - Constants/colors, helper sourcing (copy_menu.sh, lib_backup.sh, lib_detect.sh, lib_prompts.sh, lib_apps.sh, lib_copy.sh).
#   - New update helper (lib_update.sh) provides menu-driven repo update: verifies Hyprland-Dots root, stashes changes, git pull, logs, summarizes, waits for keypress.
#   - Version helpers and CLI parsing (install/upgrade/express).
#   - Safety checks (non-root), banners/notices.
#   - Environment/distro checks and warnings.
#   - GPU/VM/NixOS detection tweaks (lib_detect.sh).
#   - Input prompts (keyboard, resolution, clock format, animations) (lib_prompts.sh).
#   - Workflow selection effects (express vs standard).
#   - Backup/restore helpers (in scripts/lib_backup.sh).
#   - App enablement/editor selection (lib_apps.sh).
#   - Copy phases (lib_copy.sh):
#       * Part 1: fastfetch/kitty/swaync (prompted replace); rofi backup & empty dir.
#       * Waybar special handling (symlinks, configs/styles restore).
#       * Part 2: other configs (btop, cava, hypr, etc.) + ghostty/wezterm installs.
#   - UserConfigs/UserScripts and hypr file restores.
#   - Wallpaper handling (default + optional 1GB pack).
#   - Backup cleanup (auto in express).
#   - Final symlinks (waybar) and wallust init.
#
# Next modular steps:
#   - Restore logic has been moved into lib_copy helpers; review for further
#     consolidation or tests.
#   - Consider modularizing remaining app-specific tweaks/prompts.

# This script is bash-only (BASH_SOURCE, shopt, [[ ]], arrays).
# If it is launched with another shell - e.g. `zsh copy.sh --express-upgrade`
# or `sh copy.sh` - re-exec it under bash. zsh in particular aborts the whole
# script on an unmatched glob (`nomatch`), which the optional Qt QML probes in
# scripts/lib_detect.sh can trigger on systems without those paths.
if [ -z "${BASH_VERSION:-}" ]; then
  if [ -f "$0" ] && command -v bash >/dev/null 2>&1; then
    exec bash "$0" "$@"
  fi
  printf '%s\n' "[ERROR] copy.sh must be run with bash (e.g. 'bash ./copy.sh --express-upgrade')." >&2
  exit 1
fi

clear
wallpaper=${XDG_CONFIG_HOME:-$HOME/.config}/hypr/wallpaper_effects/.wallpaper_current
# Defaults updated to normalized names
waybar_style="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/style/Extra-Prismatic-Glow.css"
waybar_config="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/configs/TOP-Default"
waybar_config_laptop="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/configs/TOP-Default-Laptop"

# Set some colors for output messages
OK="$(tput setaf 2)[OK]$(tput sgr0)"
ERROR="$(tput setaf 1)[ERROR]$(tput sgr0)"
NOTE="$(tput setaf 3)[NOTE]$(tput sgr0)"
INFO="$(tput setaf 4)[INFO]$(tput sgr0)"
WARN="$(tput setaf 1)[WARN]$(tput sgr0)"
CAT="$(tput setaf 6)[ACTION]$(tput sgr0)"
MAGENTA="$(tput setaf 5)"
ORANGE="$(tput setaf 214)"
WARNING="$(tput setaf 1)"
YELLOW="$(tput setaf 3)"
GREEN="$(tput setaf 2)"
BLUE="$(tput setaf 4)"
SKY_BLUE="$(tput setaf 6)"
RESET="$(tput sgr0)"

# Set a high-contrast whiptail theme unless the user already provided one
if [ -z "${NEWT_COLORS:-}" ]; then
  export NEWT_COLORS='
root=white,black
border=white,black
window=white,black
shadow=black,black
title=yellow,black
button=black,lightgray
actbutton=black,cyan
compactbutton=white,black
textbox=white,black
acttextbox=white,black
entry=white,black
label=white,black
listbox=white,black
actlistbox=black,cyan
checkbox=white,black
actcheckbox=black,cyan
'
fi
MIN_EXPRESS_VERSION="2.3.18"
# Hyprland Lua config requires Hyprland 0.56+.
MIN_LUA_HYPRLAND_VERSION="0.56"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$SCRIPT_DIR"
export DOTFILES_DIR
MENU_HELPER="$SCRIPT_DIR/scripts/copy_menu.sh"
BACKUP_HELPER="$SCRIPT_DIR/scripts/lib_backup.sh"
DETECT_HELPER="$SCRIPT_DIR/scripts/lib_detect.sh"
PROMPTS_HELPER="$SCRIPT_DIR/scripts/lib_prompts.sh"
APPS_HELPER="$SCRIPT_DIR/scripts/lib_apps.sh"
COPY_HELPER="$SCRIPT_DIR/scripts/lib_copy.sh"
UPDATE_HELPER="$SCRIPT_DIR/scripts/lib_update.sh"
PATCHES_HELPER="$SCRIPT_DIR/scripts/lib_patches.sh"
if [ -f "$MENU_HELPER" ]; then
  # shellcheck source=./scripts/copy_menu.sh
  . "$MENU_HELPER"
fi
if [ -f "$BACKUP_HELPER" ]; then
  # shellcheck source=./scripts/lib_backup.sh
  . "$BACKUP_HELPER"
else
  echo "${ERROR} Backup helper not found at $BACKUP_HELPER. Exiting."
  exit 1
fi
if [ -f "$DETECT_HELPER" ]; then
  # shellcheck source=./scripts/lib_detect.sh
  . "$DETECT_HELPER"
else
  echo "${ERROR} Detect helper not found at $DETECT_HELPER. Exiting."
  exit 1
fi
if [ -f "$PROMPTS_HELPER" ]; then
  # shellcheck source=./scripts/lib_prompts.sh
  . "$PROMPTS_HELPER"
else
  echo "${ERROR} Prompts helper not found at $PROMPTS_HELPER. Exiting."
  exit 1
fi
if [ -f "$APPS_HELPER" ]; then
  # shellcheck source=./scripts/lib_apps.sh
  . "$APPS_HELPER"
else
  echo "${ERROR} Apps helper not found at $APPS_HELPER. Exiting."
  exit 1
fi
if [ -f "$COPY_HELPER" ]; then
  # shellcheck source=./scripts/lib_copy.sh
  . "$COPY_HELPER"
else
  echo "${ERROR} Copy helper not found at $COPY_HELPER. Exiting."
  exit 1
fi
if [ -f "$UPDATE_HELPER" ]; then
  # shellcheck source=./scripts/lib_update.sh
  . "$UPDATE_HELPER"
else
  echo "${ERROR} Update helper not found at $UPDATE_HELPER. Exiting."
  exit 1
fi
if [ -f "$PATCHES_HELPER" ]; then
  # shellcheck source=./scripts/lib_patches.sh
  . "$PATCHES_HELPER"
fi

# Optional helper fallbacks
# Some releases may not ship runtime-state helpers yet. Define no-op
# fallbacks so upgrade/install can continue without crashing.
if ! declare -f seed_upgrade_userconfigs >/dev/null 2>&1; then
  seed_upgrade_userconfigs() {
    local log="${1:-/dev/null}"
    echo "${NOTE} seed_upgrade_userconfigs helper unavailable; skipping seed step." 2>&1 | tee -a "$log"
  }
fi
if ! declare -f capture_upgrade_runtime_selection_state >/dev/null 2>&1; then
  capture_upgrade_runtime_selection_state() {
    local cfg_home="${XDG_CONFIG_HOME:-$HOME/.config}"
    local waybar_dir="$cfg_home/hypr/waybar"
    local legacy_waybar_dir="$cfg_home/waybar"
    KOOLDOTS_SAVED_WAYBAR_CONFIG=""
    KOOLDOTS_SAVED_WAYBAR_STYLE=""

    if [ -L "$waybar_dir/config" ]; then
      KOOLDOTS_SAVED_WAYBAR_CONFIG="$(basename "$(readlink "$waybar_dir/config")")"
    elif [ -L "$legacy_waybar_dir/config" ]; then
      KOOLDOTS_SAVED_WAYBAR_CONFIG="$(basename "$(readlink "$legacy_waybar_dir/config")")"
    fi
    if [ -L "$waybar_dir/style.css" ]; then
      KOOLDOTS_SAVED_WAYBAR_STYLE="$(basename "$(readlink "$waybar_dir/style.css")")"
    elif [ -L "$legacy_waybar_dir/style.css" ]; then
      KOOLDOTS_SAVED_WAYBAR_STYLE="$(basename "$(readlink "$legacy_waybar_dir/style.css")")"
    fi
    export KOOLDOTS_SAVED_WAYBAR_CONFIG KOOLDOTS_SAVED_WAYBAR_STYLE
  }
fi
if ! declare -f capture_runtime_personal_state >/dev/null 2>&1; then
  capture_runtime_personal_state() {
    local log="${1:-/dev/null}"
    local cfg_home="${XDG_CONFIG_HOME:-$HOME/.config}"
    local cache_home="${XDG_CACHE_HOME:-$HOME/.cache}"
    local rofi_dir="$cfg_home/hypr/rofi"
    local legacy_rofi_dir="$cfg_home/rofi"
    local effects_dir="$cfg_home/hypr/wallpaper_effects"
    local legacy_rofi_link="$legacy_rofi_dir/.current_wallpaper"
    local wallpaper_current="$effects_dir/.wallpaper_current"
    local state_dir="$cache_home/kooldots-copy"
    local state_run="$state_dir/personal-$$"
    local state_file="$state_dir/wallpaper-current-$$"
    local resolved="" link target

    mkdir -p "$state_dir"
    rm -rf "$state_run"
    mkdir -p "$state_run/rofi" "$state_run/legacy-rofi" "$state_run/wallpaper_effects"

    KOOLDOTS_RUNTIME_PERSONAL_STATE_DIR="$state_run"
    KOOLDOTS_RUNTIME_WALLPAPER_STATE_FILE="$state_file"
    KOOLDOTS_RUNTIME_WALLPAPER_SOURCE=""
    KOOLDOTS_RUNTIME_INITIAL_STARTUP_MARKER=0
    export KOOLDOTS_RUNTIME_PERSONAL_STATE_DIR KOOLDOTS_RUNTIME_WALLPAPER_STATE_FILE KOOLDOTS_RUNTIME_WALLPAPER_SOURCE KOOLDOTS_RUNTIME_INITIAL_STARTUP_MARKER

    if [ -f "$cfg_home/hypr/.initial_startup_done" ]; then
      KOOLDOTS_RUNTIME_INITIAL_STARTUP_MARKER=1
      export KOOLDOTS_RUNTIME_INITIAL_STARTUP_MARKER
    fi

    # Keep every wallpaper state file and symlink, including the per-monitor
    # links the wallpaper carousel reads to find the active wallpaper path.
    if [ -d "$effects_dir" ]; then
      find "$effects_dir" -maxdepth 1 -name '.wallpaper*' -exec cp -a -t "$state_run/wallpaper_effects" {} + 2>/dev/null || true
    fi
    if [ -d "$rofi_dir" ]; then
      find "$rofi_dir" -maxdepth 1 -name '.current_wallpaper*' -exec cp -a -t "$state_run/rofi" {} + 2>/dev/null || true
    fi
    if [ -d "$legacy_rofi_dir" ]; then
      find "$legacy_rofi_dir" -maxdepth 1 -name '.current_wallpaper*' -exec cp -a -t "$state_run/legacy-rofi" {} + 2>/dev/null || true
    fi

    # Resolve the original wallpaper file. Prefer the focused and per-monitor
    # links, so a link to a .wallpaper_current copy cannot win over the real
    # file in the wallpaper list.
    if [ -d "$rofi_dir" ]; then
      for link in "$rofi_dir/.current_wallpaper_focused" "$rofi_dir"/.current_wallpaper_* "$rofi_dir/.current_wallpaper"; do
        [ -L "$link" ] || continue
        target="$(readlink -f "$link" 2>/dev/null || true)"
        if [ -n "$target" ] && [ -f "$target" ]; then
          resolved="$target"
          break
        fi
      done
    fi
    if [ -z "$resolved" ] && [ -L "$legacy_rofi_link" ]; then
      target="$(readlink -f "$legacy_rofi_link" 2>/dev/null || true)"
      if [ -n "$target" ] && [ -f "$target" ]; then
        resolved="$target"
      fi
    fi

    if [ -n "$resolved" ]; then
      cp -f "$resolved" "$state_file" 2>/dev/null || true
      KOOLDOTS_RUNTIME_WALLPAPER_SOURCE="$resolved"
      export KOOLDOTS_RUNTIME_WALLPAPER_SOURCE
      echo "${NOTE} Captured current wallpaper from rofi link: $resolved" 2>&1 | tee -a "$log"
    elif [ -f "$wallpaper_current" ]; then
      cp -f "$wallpaper_current" "$state_file" 2>/dev/null || true
      KOOLDOTS_RUNTIME_WALLPAPER_SOURCE="$wallpaper_current"
      export KOOLDOTS_RUNTIME_WALLPAPER_SOURCE
      echo "${NOTE} Captured current wallpaper from $wallpaper_current" 2>&1 | tee -a "$log"
    else
      rm -f "$state_file" 2>/dev/null || true
    fi
  }
fi
if ! declare -f preserve_custom_sddm_configs >/dev/null 2>&1; then
  preserve_custom_sddm_configs() { :; }
fi
if ! declare -f apply_user_patches >/dev/null 2>&1; then
  apply_user_patches() {
    local log="${1:-/dev/null}"
    echo "${NOTE} apply_user_patches helper unavailable; skipping user-config patches." 2>&1 | tee -a "$log"
  }
fi
if ! declare -f restore_upgrade_runtime_selection_state >/dev/null 2>&1; then
  restore_upgrade_runtime_selection_state() {
    local log="${1:-/dev/null}"
    local cfg_home="${XDG_CONFIG_HOME:-$HOME/.config}"
    local waybar_dir="$cfg_home/hypr/waybar"
    local config_link="$waybar_dir/config"
    local style_link="$waybar_dir/style.css"
    local chassis
    chassis="$(detect_waybar_config 2>/dev/null || echo "desktop")"
    local default_config="$waybar_config"
    [ "$chassis" = "laptop" ] && default_config="$waybar_config_laptop"
    local default_style="$waybar_style"

    # --- Config link validation and restoration ---
    local restored_config=0
    if [ -n "${KOOLDOTS_SAVED_WAYBAR_CONFIG:-}" ] && [ -f "$waybar_dir/configs/$KOOLDOTS_SAVED_WAYBAR_CONFIG" ]; then
      rm -f "$config_link"
      ln -sf "$waybar_dir/configs/$KOOLDOTS_SAVED_WAYBAR_CONFIG" "$config_link" 2>&1 | tee -a "$log"
      echo "${OK} Restored waybar layout config: $KOOLDOTS_SAVED_WAYBAR_CONFIG" 2>&1 | tee -a "$log"
      restored_config=1
    fi

    if [ "$restored_config" -eq 0 ]; then
      local current_cfg_target=""
      if [ -L "$config_link" ]; then
        current_cfg_target="$(readlink "$config_link" || true)"
      fi
      local base_cfg_target=""
      [ -n "$current_cfg_target" ] && base_cfg_target="$(basename "$current_cfg_target")"

      if [ -n "$base_cfg_target" ] && [ -f "$waybar_dir/configs/$base_cfg_target" ]; then
        rm -f "$config_link"
        ln -sf "$waybar_dir/configs/$base_cfg_target" "$config_link" 2>&1 | tee -a "$log"
        echo "${OK} Repaired waybar config link to: $base_cfg_target" 2>&1 | tee -a "$log"
      else
        # If config is a regular file, broken link, or points to missing target: remove and link to default
        if [ -f "$default_config" ]; then
          rm -f "$config_link"
          ln -sf "$default_config" "$config_link" 2>&1 | tee -a "$log"
          echo "${OK} Initialized default waybar config link: $(basename "$default_config")" 2>&1 | tee -a "$log"
        fi
      fi
    fi

    # --- Style link validation and restoration ---
    local restored_style=0
    if [ -n "${KOOLDOTS_SAVED_WAYBAR_STYLE:-}" ] && [ -f "$waybar_dir/style/$KOOLDOTS_SAVED_WAYBAR_STYLE" ]; then
      rm -f "$style_link"
      ln -sf "$waybar_dir/style/$KOOLDOTS_SAVED_WAYBAR_STYLE" "$style_link" 2>&1 | tee -a "$log"
      echo "${OK} Restored waybar style: $KOOLDOTS_SAVED_WAYBAR_STYLE" 2>&1 | tee -a "$log"
      restored_style=1
    fi

    if [ "$restored_style" -eq 0 ]; then
      local current_style_target=""
      if [ -L "$style_link" ]; then
        current_style_target="$(readlink "$style_link" || true)"
      fi
      local base_style_target=""
      [ -n "$current_style_target" ] && base_style_target="$(basename "$current_style_target")"

      if [ -n "$base_style_target" ] && [ -f "$waybar_dir/style/$base_style_target" ]; then
        rm -f "$style_link"
        ln -sf "$waybar_dir/style/$base_style_target" "$style_link" 2>&1 | tee -a "$log"
        echo "${OK} Repaired waybar style link to: $base_style_target" 2>&1 | tee -a "$log"
      else
        # If style is a regular file, broken link, or points to missing target: remove and link to default
        if [ -f "$default_style" ]; then
          rm -f "$style_link"
          ln -sf "$default_style" "$style_link" 2>&1 | tee -a "$log"
          echo "${OK} Initialized default waybar style link: $(basename "$default_style")" 2>&1 | tee -a "$log"
        fi
      fi
    fi
  }
fi
if ! declare -f restore_runtime_personal_state >/dev/null 2>&1; then
  restore_runtime_personal_state() {
    local log="${1:-/dev/null}"
    local cfg_home="${XDG_CONFIG_HOME:-$HOME/.config}"
    local rofi_dir="$cfg_home/hypr/rofi"
    local legacy_rofi_dir="$cfg_home/rofi"
    local effects_dir="$cfg_home/hypr/wallpaper_effects"
    local wallpaper_current="$effects_dir/.wallpaper_current"
    local rofi_link="$rofi_dir/.current_wallpaper"
    local focused_link="$rofi_dir/.current_wallpaper_focused"
    local state_dir="${KOOLDOTS_RUNTIME_PERSONAL_STATE_DIR:-}"
    local state_file="${KOOLDOTS_RUNTIME_WALLPAPER_STATE_FILE:-}"
    local source_path="${KOOLDOTS_RUNTIME_WALLPAPER_SOURCE:-}"
    local item base link target copy monitor

    if [ "${KOOLDOTS_RUNTIME_INITIAL_STARTUP_MARKER:-0}" -eq 1 ]; then
      mkdir -p "$cfg_home/hypr"
      touch "$cfg_home/hypr/.initial_startup_done" 2>/dev/null || true
    fi

    mkdir -p "$rofi_dir" "$effects_dir"

    _kooldots_restore_state_dir() {
      local src="$1" dst="$2"
      [ -d "$src" ] || return 0
      mkdir -p "$dst"
      while IFS= read -r -d '' item; do
        base="$(basename "$item")"
        rm -f "$dst/$base"
        cp -a "$item" "$dst/$base" 2>/dev/null || true
      done < <(find "$src" -mindepth 1 -maxdepth 1 -print0 2>/dev/null)
    }

    if [ -n "$state_dir" ] && [ -d "$state_dir" ]; then
      _kooldots_restore_state_dir "$state_dir/wallpaper_effects" "$effects_dir"
      _kooldots_restore_state_dir "$state_dir/rofi" "$rofi_dir"
      _kooldots_restore_state_dir "$state_dir/legacy-rofi" "$legacy_rofi_dir"
    fi

    if [ -n "$state_file" ] && [ -f "$state_file" ]; then
      cp -f "$state_file" "$wallpaper_current" 2>/dev/null || true
    fi

    if [ -n "$source_path" ] && [ -f "$source_path" ]; then
      # Keep .wallpaper_current in sync and point the links at the original
      # image, so the carousel can match it to a wallpaper in its list.
      cp -f "$source_path" "$wallpaper_current" 2>/dev/null || true
      for link in "$rofi_link" "$focused_link"; do
        target=""
        [ -L "$link" ] && target="$(readlink -f "$link" 2>/dev/null || true)"
        if [ "$target" != "$source_path" ]; then
          rm -f "$link"
          ln -snf "$source_path" "$link" 2>/dev/null || true
        fi
      done
      # Recreate a missing per-monitor link from the original path when its
      # state copy survived, instead of leaving the focused-monitor lookup to
      # return an internal .wallpaper_current_<monitor> file.
      for copy in "$effects_dir"/.wallpaper_current_*; do
        [ -f "$copy" ] || continue
        monitor="${copy##*/.wallpaper_current_}"
        link="$rofi_dir/.current_wallpaper_$monitor"
        target=""
        [ -L "$link" ] && target="$(readlink -f "$link" 2>/dev/null || true)"
        if [ -z "$target" ] || [ ! -f "$target" ]; then
          rm -f "$link"
          ln -snf "$source_path" "$link" 2>/dev/null || true
        fi
      done
      echo "${INFO} Runtime wallpaper source restored from: $source_path" 2>&1 | tee -a "$log"
    elif [ -L "$rofi_link" ]; then
      target="$(readlink -f "$rofi_link" 2>/dev/null || true)"
      if [ -z "$target" ] || [ ! -f "$target" ]; then
        if [ -f "$wallpaper_current" ]; then
          rm -f "$rofi_link"
          ln -snf "$wallpaper_current" "$rofi_link" 2>/dev/null || true
          echo "${NOTE} Repaired broken rofi wallpaper link to wallpaper_current fallback." 2>&1 | tee -a "$log"
        fi
      fi
    elif [ ! -e "$rofi_link" ] && [ -f "$wallpaper_current" ]; then
      ln -snf "$wallpaper_current" "$rofi_link" 2>/dev/null || true
      echo "${NOTE} Initialized rofi wallpaper link from wallpaper_current fallback." 2>&1 | tee -a "$log"
    fi

    if [ -n "$state_dir" ] || [ -n "$state_file" ]; then
      echo "${OK} Restored runtime wallpaper state after copy." 2>&1 | tee -a "$log"
    fi
    [ -n "$state_dir" ] && rm -rf "$state_dir" 2>/dev/null || true
    [ -n "$state_file" ] && rm -f "$state_file" 2>/dev/null || true
  }
fi

# Ensure we operate from the dotfiles root so relative paths resolve.
cd "$SCRIPT_DIR" || {
  echo "${ERROR} Failed to cd to $SCRIPT_DIR"
  exit 1
}

version_gte() {
  [ "$1" = "$(echo -e "$1\n$2" | sort -V | tail -n1)" ]
}

# Parse installed Hyprland version (e.g. 0.56.2) from hyprctl/Hyprland.
# hyprctl version requires a running daemon; fall back to the Hyprland binary
# (which always reports its own version) when no version can be parsed.
_parse_hyprland_ver_from_output() {
  local output="$1"
  local v
  v="$(printf '%s\n' "$output" | sed -n 's/^Tag: v\([0-9][0-9.]*\).*/\1/p' | head -n1 || true)"
  if [ -z "$v" ] && [ -n "$output" ]; then
    v="$(printf '%s\n' "$output" | sed -n 's/.*[Hh]yprland[[:space:]]\+v\?\([0-9][0-9.]*\).*/\1/p' | head -n1 || true)"
  fi
  printf '%s' "$v"
}
get_hyprland_version() {
  local ver=""
  local full_output=""

  # Try hyprctl first (works when daemon is running; some builds also work standalone)
  if command -v hyprctl >/dev/null 2>&1; then
    full_output="$(hyprctl version 2>/dev/null || true)"
    ver="$(_parse_hyprland_ver_from_output "$full_output")"
  fi

  # Fall back to Hyprland binary — always works even when daemon is not running
  if [ -z "$ver" ] && command -v Hyprland >/dev/null 2>&1; then
    full_output="$(Hyprland --version 2>/dev/null || true)"
    ver="$(_parse_hyprland_ver_from_output "$full_output")"
  fi

  if [ -z "$ver" ] && command -v hyprland >/dev/null 2>&1; then
    full_output="$(hyprland --version 2>/dev/null || true)"
    ver="$(_parse_hyprland_ver_from_output "$full_output")"
  fi

  printf '%s' "$ver"
}

hyprland_supports_lua() {
  local ver
  ver="$(get_hyprland_version)"
  if [ -z "$ver" ]; then
    return 1
  fi
  version_gte "$ver" "$MIN_LUA_HYPRLAND_VERSION"
}

warn_hyprland_too_low_for_lua() {
  local log="${1:-/dev/null}"
  local ver
  ver="$(get_hyprland_version)"
  if [ -z "$ver" ]; then
    ver="unknown"
  fi
  echo "${WARN} Hyprland Version ${ver} is too low. Hyprlang (.conf) is no longer supported; Hyprland v${MIN_LUA_HYPRLAND_VERSION} or newer is required. Upgrade Hyprland and re-run copy.sh" 2>&1 | tee -a "$log"
}

get_installed_dotfiles_version() {
  local hypr_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
  if [ -d "$hypr_dir" ]; then
    local ver
    # 1. Pick the highest semantic version among files named vX.Y.Z
    ver=$(find "$hypr_dir" -maxdepth 1 -type f -name 'v*.*.*' -printf '%f\n' 2>/dev/null |
      sed 's/^v//' |
      sort -V |
      tail -n1)
    if [ -n "$ver" ]; then
      echo "$ver"
      return 0
    fi
    # 2. Check DOTS_VERSION in lua/env.lua
    if [ -f "$hypr_dir/lua/env.lua" ]; then
      ver=$(sed -n -E 's/^[[:space:]]*hl\.env\([[:space:]]*["'\'']DOTS_VERSION["'\''][[:space:]]*,[[:space:]]*["'\'']([^"'\'']+)["'\''].*$/\1/p' "$hypr_dir/lua/env.lua" | head -n1 || true)
      if [ -n "$ver" ]; then
        echo "$ver"
        return 0
      fi
    fi
    # 3. Check DOTS_VERSION in configs/ENVariables.conf or configs/system_env.lua
    if [ -f "$hypr_dir/configs/ENVariables.conf" ]; then
      ver=$(sed -n -E 's/^[[:space:]]*env[[:space:]]*=[[:space:]]*DOTS_VERSION[[:space:]]*,[[:space:]]*([0-9]+\.[0-9]+\.[0-9]+).*$/\1/p' "$hypr_dir/configs/ENVariables.conf" | head -n1 || true)
      if [ -n "$ver" ]; then
        echo "$ver"
        return 0
      fi
    fi
    if [ -f "$hypr_dir/configs/system_env.lua" ]; then
      ver=$(sed -n -E 's/^[[:space:]]*hl\.env\([[:space:]]*["'\'']DOTS_VERSION["'\''][[:space:]]*,[[:space:]]*["'\'']([^"'\'']+)["'\''].*$/\1/p' "$hypr_dir/configs/system_env.lua" | head -n1 || true)
      if [ -n "$ver" ]; then
        echo "$ver"
        return 0
      fi
    fi
    # 4. Fallback to exported $DOTS_VERSION
    if [ -n "${DOTS_VERSION:-}" ]; then
      echo "${DOTS_VERSION#v}"
      return 0
    fi
  fi
}

express_supported() {
  local current_version
  current_version=$(get_installed_dotfiles_version)
  if [ -z "$current_version" ]; then
    return 1
  fi
  version_gte "$current_version" "$MIN_EXPRESS_VERSION"
}
config_home() {
  echo "${XDG_CONFIG_HOME:-$HOME/.config}"
}

is_kooldots_config() {
  local hypr_dir
  hypr_dir="$(config_home)/hypr"
  [ -d "$hypr_dir" ] || return 1
  if find "$hypr_dir" -maxdepth 1 -type f -name 'v*.*.*' -print -quit | grep -q .; then
    return 0
  fi
  local installed_ver
  installed_ver="$(get_installed_dotfiles_version)"
  if [ -n "$installed_ver" ]; then
    return 0
  fi
  if [ -d "$hypr_dir/UserConfigs" ] || [ -d "$hypr_dir/configs" ] || [ -f "$hypr_dir/hyprland.lua" ] || [ -f "$hypr_dir/hyprland.conf" ]; then
    return 0
  fi
  return 1
}

is_oem_lua_config() {
  local cfg_home
  local hypr_dir
  cfg_home="$(config_home)"
  hypr_dir="$cfg_home/hypr"

  # Explicit Hyprlang workflow marker:
  # if hyprland.lua.disable exists and hyprland.lua does not, treat host as conf mode.
  if [ -f "$hypr_dir/hyprland.lua.disable" ] && [ ! -f "$hypr_dir/hyprland.lua" ]; then
    return 1
  fi

  [ -f "$cfg_home/hyprland.lua" ] || [ -f "$hypr_dir/hyprland.lua" ]
}

require_kooldots_for_upgrade() {
  if is_kooldots_config; then
    return 0
  fi
  echo "${WARN} Existing KoolDots config not detected - run fresh install"
  return 1
}

prepare_fresh_install_hypr() {
  local log="${1:-/dev/null}"
  local cfg_home
  local hypr_dir
  local backup_suffix
  cfg_home="$(config_home)"
  hypr_dir="$cfg_home/hypr"

  if ! is_kooldots_config && ! is_oem_lua_config; then
    return 0
  fi

  backup_suffix="$(get_backup_dirname)"

  if [ -d "$hypr_dir" ]; then
    mv "$hypr_dir" "${hypr_dir}-${backup_suffix}" 2>&1 | tee -a "$log"
    echo "${NOTE} - Backed up existing hypr config to ${hypr_dir}-${backup_suffix}" 2>&1 | tee -a "$log"
  fi

  if [ -f "$cfg_home/hyprland.lua" ]; then
    mv "$cfg_home/hyprland.lua" "$cfg_home/hyprland.lua-${backup_suffix}" 2>&1 | tee -a "$log"
    echo "${NOTE} - Backed up existing hyprland.lua to ${cfg_home}/hyprland.lua-${backup_suffix}" 2>&1 | tee -a "$log"
  fi
}
print_usage() {
  cat <<'EOF'
Usage: copy.sh [--upgrade] [--express-upgrade] [--layout-tracker] [--autorotate] [--no-autorotate] [--help]

Options:
  --upgrade           Run the script in upgrade mode (can still prompt for express).
  --express-upgrade   Upgrade with express behavior (no restore prompts, trims backups).
  --layout-tracker    Enable the per-window layout tracker as a user service (asked about on install).
  --autorotate        Enable screen auto-rotation for convertibles/tablets without asking.
  --no-autorotate     Do not enable it and do not ask. Default: on for a Lenovo Yoga, otherwise asked (default No).
  --tty               Force basic TTY prompts (no whiptail menu).
  -h, --help          Show this help message and exit.
EOF
}

UPGRADE_MODE=0
EXPRESS_MODE=0
MIGRATE_HYPR_TO_LUA=0
LAYOUT_TRACKER=0
AUTOROTATE=""
RUN_MODE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
  --upgrade)
    UPGRADE_MODE=1
    RUN_MODE="upgrade"
    ;;
  --express-upgrade)
    UPGRADE_MODE=1
    EXPRESS_MODE=1
    RUN_MODE="express"
    ;;
  --layout-tracker)
    LAYOUT_TRACKER=1
    ;;
  --autorotate)
    AUTOROTATE=1
    ;;
  --no-autorotate)
    AUTOROTATE=0
    ;;
  --tty)
    COPY_TUI_BACKEND="basic"
    ;;
  -h | --help)
    print_usage
    exit 0
    ;;
  *)
    echo "${ERROR} Unknown option: $1"
    print_usage
    exit 1
    ;;
  esac
  shift
done
INSTALLED_VERSION=$(get_installed_dotfiles_version)
EXPRESS_SUPPORTED=0
if express_supported; then
  EXPRESS_SUPPORTED=1
fi
if [ "$EXPRESS_MODE" -eq 1 ] && [ "$EXPRESS_SUPPORTED" -eq 0 ]; then
  echo "${WARN} Express upgrade requires installed dotfiles v${MIN_EXPRESS_VERSION} or newer. Falling back to standard upgrade."
  EXPRESS_MODE=0
  RUN_MODE="upgrade"
fi

if [ -z "$RUN_MODE" ]; then
  if declare -f show_copy_menu >/dev/null 2>&1; then
    while [ -z "$RUN_MODE" ]; do
      show_copy_menu "$EXPRESS_SUPPORTED"
      choice_lower=$(echo "$COPY_MENU_CHOICE" | tr '[:upper:]' '[:lower:]')
      case "$choice_lower" in
      install)
        RUN_MODE="install"
        UPGRADE_MODE=0
        EXPRESS_MODE=0
        ;;
      upgrade)
        if ! require_kooldots_for_upgrade; then
          continue
        fi
        RUN_MODE="upgrade"
        UPGRADE_MODE=1
        EXPRESS_MODE=0
        ;;
      express)
        if [ "$EXPRESS_SUPPORTED" -eq 0 ]; then
          echo "${WARN} Express mode requires installed dotfiles v${MIN_EXPRESS_VERSION} or newer. Please choose another option."
          continue
        fi
        if ! require_kooldots_for_upgrade; then
          continue
        fi
        RUN_MODE="express"
        UPGRADE_MODE=1
        EXPRESS_MODE=1
        ;;
      update)
        run_repo_update "$SCRIPT_DIR"
        # After update, continue showing the menu without exiting
        continue
        ;;
      quit)
        echo "${NOTE} Exiting per user selection."
        exit 0
        ;;
      *)
        echo "${WARN} Invalid selection."
        ;;
      esac
    done
  else
    echo "${NOTE} Menu helper not found; defaulting to install workflow."
    RUN_MODE="install"
  fi
fi

if [ "$RUN_MODE" = "upgrade" ] || [ "$RUN_MODE" = "express" ]; then
  if ! require_kooldots_for_upgrade; then
    exit 1
  fi
fi

# Check if running as root. If root, script will exit
if [[ $EUID -eq 0 ]]; then
  echo "${ERROR}  This script should ${WARNING}NOT${RESET} be executed as root!! Exiting......."
  printf "\n%.0s" {1..2}
  exit 1
fi
# Ensure rsync is available before proceeding
if ! command -v rsync >/dev/null 2>&1; then
  echo "${ERROR} Required dependency 'rsync' is not installed. Please install rsync and rerun this script."
  exit 1
fi

# Function to print colorful text
print_color() {
  # Use %b for the message to interpret backslash escapes like \n, \t, etc.
  printf "%b%b%b\n" "$1" "$2" "$RESET"
}

# Check /etc/os-release for Ubuntu or Debian and warn about Hyprland version requirement
if grep -iqE '^(ID_LIKE|ID)=.*(ubuntu|debian)' /etc/os-release >/dev/null 2>&1; then
  printf "\n%.0s" {1..1}
  print_color $WARNING "\nThese Dotfiles are only supported on Hyprland v0.56 or greater. Do not install on older versions of Hyprland.\n"
  print_color $WARNING "Hyprlang (.conf) is no longer supported. An existing .conf config is migrated to LUA/.lua by copy.sh.\n"
  while true; do
    echo -n "${CAT} Do you want to continue anyway? (y/N): "
    read _continue
    _continue=$(echo "${_continue}" | tr '[:upper:]' '[:lower:]')
    case "${_continue}" in
    y | yes)
      echo "${NOTE} Proceeding on Ubuntu/Debian by user confirmation."
      break
      ;;
    n | no | "")
      printf "\n%.0s" {1..1}
      echo "${INFO} Aborting per user choice. No changes made."
      printf "\n%.0s" {1..1}
      exit 1
      ;;
    *)
      echo "${WARN} Please answer 'y' or 'n'."
      ;;
    esac
  done
fi

printf "\n%.0s" {1..1}
echo -e "\e[35m
    ╦╔═┌─┐┌─┐╦    ╔╦╗┌─┐┌┬┐┌─┐
    ╠╩╗│ ││ │║     ║║│ │ │ └─┐ 2026
    ╩ ╩└─┘└─┘╩═╝  ═╩╝└─┘ ┴ └─┘
\e[0m"
printf "\n%.0s" {1..1}

####### Announcement
echo "${WARNING}A T T E N T I O N !${RESET}"
echo "${MAGENTA}Kindly visit KooL Hyprland Own Wiki for changelogs${RESET}"
printf "\n%.0s" {1..1}

# Create Directory for Copy Logs (use script dir to avoid CWD issues)
LOG_DIR="$SCRIPT_DIR/Copy-Logs"
if [ ! -d "$LOG_DIR" ]; then
  mkdir -p "$LOG_DIR"
fi

# Set the name of the log file to include the current date and time
LOG="$LOG_DIR/install-$(date +%d-%H%M%S)_dotfiles.log"

# update home directories (guard if command missing)
if command -v xdg-user-dirs-update >/dev/null 2>&1; then
  xdg-user-dirs-update 2>&1 | tee -a "$LOG" || true
else
  echo "${WARN} xdg-user-dirs-update not found; skipping home dir update." 2>&1 | tee -a "$LOG"
fi
echo "${INFO} Selected workflow: ${RUN_MODE}" 2>&1 | tee -a "$LOG"
if [ "$UPGRADE_MODE" -eq 1 ]; then
  echo "${INFO} Upgrade mode enabled." 2>&1 | tee -a "$LOG"
fi
if [ "$EXPRESS_MODE" -eq 1 ]; then
  echo "${INFO} Express mode enabled. Optional restore prompts will be skipped." 2>&1 | tee -a "$LOG"
fi
if [ "$RUN_MODE" = "install" ]; then
  prepare_fresh_install_hypr "$LOG"
fi

apply_hyprcursor_env() {
  local log="$1"
  local target_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
  if [ -d "$HOME/.icons/Bibata-Modern-Ice/hyprcursors" ]; then
    local HYPRCURSOR_ENV_FILE="$target_dir/configs/ENVariables.conf"
    if [ -f "$HYPRCURSOR_ENV_FILE" ]; then
      echo "${INFO} Bibata-Hyprcursor directory detected. Activating Hyprcursor...." 2>&1 | tee -a "$log" || true
      sed -i 's/^#env = HYPRCURSOR_THEME,Bibata-Modern-Ice/env = HYPRCURSOR_THEME,Bibata-Modern-Ice/' "$HYPRCURSOR_ENV_FILE"
      sed -i 's/^#env = HYPRCURSOR_SIZE,24/env = HYPRCURSOR_SIZE,24/' "$HYPRCURSOR_ENV_FILE"
      sed -i 's/^#env = XCURSOR_THEME,Bibata-Modern-Ice/env = XCURSOR_THEME,Bibata-Modern-Ice/' "$HYPRCURSOR_ENV_FILE"
      sed -i 's/^#env = XCURSOR_SIZE,24/env = XCURSOR_SIZE,24/' "$HYPRCURSOR_ENV_FILE"
    fi
    local LUA_ENV_FILE="$target_dir/lua/env.lua"
    if [ -f "$LUA_ENV_FILE" ]; then
      sed -i 's/^--[[:space:]]*hl\.env("HYPRCURSOR_THEME"/hl.env("HYPRCURSOR_THEME"/' "$LUA_ENV_FILE"
      sed -i 's/^--[[:space:]]*hl\.env("HYPRCURSOR_SIZE"/hl.env("HYPRCURSOR_SIZE"/' "$LUA_ENV_FILE"
      sed -i 's/^--[[:space:]]*hl\.env("XCURSOR_THEME"/hl.env("XCURSOR_THEME"/' "$LUA_ENV_FILE"
      sed -i 's/^--[[:space:]]*hl\.env("XCURSOR_SIZE"/hl.env("XCURSOR_SIZE"/' "$LUA_ENV_FILE"
    fi
  fi
}

apply_resolution_scaling() {
  local res="$1"
  local log="$2"
  local target_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"

  if [ "$res" == "< 1440p" ]; then
    if [ -f "$target_dir/UserConfigs/kitty.conf" ]; then
      sed -i 's/font_size 16.0/font_size 14.0/' "$target_dir/UserConfigs/kitty.conf"
    fi
    if [ -f "$target_dir/hyprlock-1080p.conf" ]; then
      cp -f "$target_dir/hyprlock-1080p.conf" "$target_dir/hyprlock.conf"
    fi
    local rofi_config_file="$target_dir/rofi/0-shared-fonts.rasi"
    if [ -f "$rofi_config_file" ]; then
      sed -i '/element-text {/,/}/s/[[:space:]]*font: "JetBrainsMono Nerd Font SemiBold 13"/font: "JetBrainsMono Nerd Font SemiBold 11"/' "$rofi_config_file" 2>&1 | tee -a "$log"
      sed -i '/configuration {/,/}/s/[[:space:]]*font: "JetBrainsMono Nerd Font SemiBold 15"/font: "JetBrainsMono Nerd Font SemiBold 13"/' "$rofi_config_file" 2>&1 | tee -a "$log"
    fi
  elif [ "$res" == "≥ 1440p" ]; then
    if [ -f "$target_dir/hyprlock-2k.conf" ]; then
      cp -f "$target_dir/hyprlock-2k.conf" "$target_dir/hyprlock.conf"
    fi
  fi
}

printf "\n%.0s" {1..1}

layout=$(prompt_detect_layout)
variant=$(prompt_detect_variant)
model=$(prompt_detect_model)
prompt_keyboard_layout "$layout" "$variant" "$model" "$LOG"

is_nixos() {
  grep -qi '^ID=nixos' /etc/os-release 2>/dev/null
}

report_waybar_weather_missing() {
  if ! command -v waybar-weather >/dev/null 2>&1; then
    echo "${WARN} waybar-weather binary is missing." 2>&1 | tee -a "$LOG"
  fi
}

enable_quickshell "$LOG"
ensure_keybinds_init "$LOG"
if is_nixos; then
  report_waybar_weather_missing
else
  install_waybar_weather "$LOG"
fi
# butterpal is optional: the palette source defaults to wallust, and this
# helper skips NixOS on its own because the asset cannot run there.
install_butterpal_binary "$LOG"
ensure_oh_my_zsh "$LOG"
printf "\n%.0s" {1..1}

prompt_express_upgrade "$EXPRESS_SUPPORTED" "$LOG"

choose_default_editor "$LOG"
resolution=""
while true; do
  echo "${INFO} Select monitor resolution for scaling:"
  echo "  1) < 1440p   (lower DPI; smaller displays)"
  echo "  2) ≥ 1440p   (default; 1440p/2k/4k)"
  echo -n "${CAT} Enter the number of your choice (1 or 2): "
  read -r choice
  case "$choice" in
  1)
    resolution="< 1440p"
    break
    ;;
  2)
    resolution="≥ 1440p"
    break
    ;;
  *) echo "${ERROR} Invalid choice. Please enter 1 or 2." ;;
  esac
done
echo "${OK} You have chosen $resolution resolution." 2>&1 | tee -a "$LOG"

printf "\n%.0s" {1..1}
prompt_clock_format "$LOG"
printf "\n%.0s" {1..1}

# Upgrade/express: migrate any Hyprlang (.conf) config to Lua (default yes).
# Hyprlang is no longer supported; the Lua config needs Hyprland 0.56+.
if [ "$RUN_MODE" = "upgrade" ] || [ "$RUN_MODE" = "express" ]; then
  if hyprland_supports_lua; then
    prompt_lua_migration "$LOG"
  else
    MIGRATE_HYPR_TO_LUA=0
    export MIGRATE_HYPR_TO_LUA
    warn_hyprland_too_low_for_lua "$LOG"
  fi
fi

set -e

# Check if the ${XDG_CONFIG_HOME:-$HOME/.config}/ directory exists
if [ ! -d "${XDG_CONFIG_HOME:-$HOME/.config}" ]; then
  echo "${ERROR} - ${XDG_CONFIG_HOME:-$HOME/.config} directory does not exist. Creating it now."
  mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}" && echo "Directory created successfully." || echo "Failed to create directory."
fi
seed_upgrade_userconfigs "$LOG"
capture_upgrade_runtime_selection_state
capture_runtime_personal_state "$LOG"

# Waybar reloads from the files this script is about to replace, and exits when
# the file it is watching is gone: copy_waybar removes the waybar directory that
# holds `config` and `style.css`, copy_phase2 moves the whole hypr tree aside for
# the fresh copy, and the waybar.service block below stops a bar that a distro
# runs through systemd. Nothing here ever brought the bar back, so the session
# was left without one. Remember whether there was a bar to restore; the restart
# itself happens once the installed config and style are final.
waybar_was_running=0
if pgrep -x waybar >/dev/null 2>&1 || pgrep -x '\.waybar-wrapped' >/dev/null 2>&1; then
  waybar_was_running=1
fi

printf "${INFO} - copying dotfiles ${SKY_BLUE}first${RESET} part\n"
copy_phase1 "$LOG" "$RUN_MODE"
printf "\n%.0s" {1..1}
copy_waybar "$LOG" "$RUN_MODE"
printf "\n%.0s" {1..1}
printf "${INFO} - Copying dotfiles ${SKY_BLUE}second${RESET} part\n"
copy_phase2 "$LOG"
preserve_custom_sddm_configs "$LOG"
ensure_lua_keybinds "$LOG"

# Apply system and user adjustments to target config outside the repo
detect_nvidia_adjust "$LOG"
detect_vm_adjust "$LOG"
detect_nixos_adjust "$LOG"
adjust_qt_quick_controls_style "$LOG"
apply_hyprcursor_env "$LOG"
set_keyboard_layout_configs "$layout" "$variant" "$model" "$LOG"
enable_quickshell "$LOG"
apply_editor_selection_to_userconfigs "$LOG"
apply_resolution_scaling "$resolution" "$LOG"
if [ -n "${KOOLDOTS_SELECTED_CLOCK_FORMAT:-}" ]; then
  apply_waybar_clock_format "$DOTFILES_DIR" "$KOOLDOTS_SELECTED_CLOCK_FORMAT" "$LOG"
  apply_hyprlock_clock_format "$DOTFILES_DIR" "$KOOLDOTS_SELECTED_CLOCK_FORMAT" "$LOG"
fi
# Hyprlang (.conf) is no longer supported, so every install lands on Lua.
# A build older than 0.56 cannot run it, and gets the too-low warning instead.
# When version detection fails on a fresh install (daemon not yet running),
# default to Lua — 0.56+ is the minimum supported version.
if [ "$RUN_MODE" = "install" ]; then
  _hl_install_ver="$(get_hyprland_version)"
  if [ -z "$_hl_install_ver" ] || version_gte "$_hl_install_ver" "$MIN_LUA_HYPRLAND_VERSION"; then
    enable_fresh_install_lua_config "$LOG"
  else
    warn_hyprland_too_low_for_lua "$LOG"
  fi
  unset _hl_install_ver
fi
printf "\\n%.0s" {1..1}
# waybar-weather config handling:
# - install (fresh copy): always overwrite and prompt for units
# - upgrade (non-express): copy only if missing; prompt only if copied
# - express: copy only if missing; never prompt
WAYBAR_WEATHER_SRC="$DOTFILES_DIR/config/waybar-weather"
WAYBAR_WEATHER_DEST="${XDG_CONFIG_HOME:-$HOME/.config}/waybar-weather"
WAYBAR_WEATHER_COPIED=0

if [ "$RUN_MODE" = "install" ]; then
  if [ -d "$WAYBAR_WEATHER_SRC" ]; then
    echo "${INFO} - Copying waybar-weather config (fresh copy)" 2>&1 | tee -a "$LOG"
    rm -rf "$WAYBAR_WEATHER_DEST"
    mkdir -p "$WAYBAR_WEATHER_DEST"
    cp -r "$WAYBAR_WEATHER_SRC/." "$WAYBAR_WEATHER_DEST/" 2>&1 | tee -a "$LOG"
    WAYBAR_WEATHER_COPIED=1
  else
    echo "${WARN} - waybar-weather config not found at $WAYBAR_WEATHER_SRC" 2>&1 | tee -a "$LOG"
  fi
elif [ "$RUN_MODE" = "upgrade" ] || [ "$RUN_MODE" = "express" ]; then
  if [ -d "$WAYBAR_WEATHER_DEST" ]; then
    echo "${INFO} - waybar-weather config exists; skipping copy" 2>&1 | tee -a "$LOG"
  else
    if [ -d "$WAYBAR_WEATHER_SRC" ]; then
      echo "${INFO} - Copying waybar-weather config" 2>&1 | tee -a "$LOG"
      mkdir -p "$WAYBAR_WEATHER_DEST"
      cp -r "$WAYBAR_WEATHER_SRC/." "$WAYBAR_WEATHER_DEST/" 2>&1 | tee -a "$LOG"
      WAYBAR_WEATHER_COPIED=1
    else
      echo "${WARN} - waybar-weather config not found at $WAYBAR_WEATHER_SRC" 2>&1 | tee -a "$LOG"
    fi
  fi
fi

if [ "$EXPRESS_MODE" -eq 0 ] && [ "$WAYBAR_WEATHER_COPIED" -eq 1 ]; then
  while true; do
    read -r -p "${CAT} Use Fahrenheit (F) or Celsius (C)? [C]: " WEATHER_UNITS
    WEATHER_UNITS=$(echo "${WEATHER_UNITS}" | tr '[:upper:]' '[:lower:]')
    case "$WEATHER_UNITS" in
    f | fahrenheit)
      WEATHER_CFG="$WAYBAR_WEATHER_DEST/config.toml"
      if [ -f "$WEATHER_CFG" ]; then
        if grep -qE '^[[:space:]]*units[[:space:]]*=' "$WEATHER_CFG"; then
          sed -i 's/^[[:space:]]*units[[:space:]]*=.*/units = "imperial"/' "$WEATHER_CFG"
        elif grep -qE '^[[:space:]]*#\s*units[[:space:]]*=' "$WEATHER_CFG"; then
          sed -i 's/^[[:space:]]*#\s*units[[:space:]]*=.*/units = "imperial"/' "$WEATHER_CFG"
        else
          printf '\nunits = "imperial"\n' >>"$WEATHER_CFG"
        fi
        echo "${OK} - Set waybar-weather units to imperial" 2>&1 | tee -a "$LOG"
      else
        echo "${WARN} - waybar-weather config not found at $WEATHER_CFG" 2>&1 | tee -a "$LOG"
      fi
      # Set user_env.lua and ENVariables.conf
      USER_ENV_LUA="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/user_env.lua"
      if [ -f "$USER_ENV_LUA" ]; then
        if grep -qE '^[[:space:]]*hl\.env\([[:space:]]*["'\'']WEATHER_UNITS["'\'']' "$USER_ENV_LUA"; then
          sed -i -E 's/^[[:space:]]*hl\.env\([[:space:]]*["'\'']WEATHER_UNITS["'\''].*/hl.env("WEATHER_UNITS", "imperial")/' "$USER_ENV_LUA"
        elif grep -qE '^[[:space:]]*--[[:space:]]*hl\.env\([[:space:]]*["'\'']WEATHER_UNITS["'\'']' "$USER_ENV_LUA"; then
          sed -i -E 's/^[[:space:]]*--[[:space:]]*hl\.env\([[:space:]]*["'\'']WEATHER_UNITS["'\''].*/hl.env("WEATHER_UNITS", "imperial")/' "$USER_ENV_LUA"
        else
          printf '\nhl.env("WEATHER_UNITS", "imperial")\n' >>"$USER_ENV_LUA"
        fi
        echo "${OK} - Set WEATHER_UNITS to imperial in user_env.lua" 2>&1 | tee -a "$LOG"
      fi
      USER_ENV_CONF="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/ENVariables.conf"
      if [ -f "$USER_ENV_CONF" ]; then
        if grep -qE '^[[:space:]]*env[[:space:]]*=[[:space:]]*WEATHER_UNITS' "$USER_ENV_CONF"; then
          sed -i -E 's/^[[:space:]]*env[[:space:]]*=[[:space:]]*WEATHER_UNITS.*/env = WEATHER_UNITS,imperial/' "$USER_ENV_CONF"
        elif grep -qE '^[[:space:]]*#[[:space:]]*env[[:space:]]*=[[:space:]]*WEATHER_UNITS' "$USER_ENV_CONF"; then
          sed -i -E 's/^[[:space:]]*#[[:space:]]*env[[:space:]]*=[[:space:]]*WEATHER_UNITS.*/env = WEATHER_UNITS,imperial/' "$USER_ENV_CONF"
        else
          printf '\nenv = WEATHER_UNITS,imperial\n' >>"$USER_ENV_CONF"
        fi
      fi
      break
      ;;
    c | celsius | "")
      # Default config uses metric
      USER_ENV_LUA="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/user_env.lua"
      if [ -f "$USER_ENV_LUA" ]; then
        if grep -qE '^[[:space:]]*hl\.env\([[:space:]]*["'\'']WEATHER_UNITS["'\'']' "$USER_ENV_LUA"; then
          sed -i -E 's/^[[:space:]]*hl\.env\([[:space:]]*["'\'']WEATHER_UNITS["'\''].*/hl.env("WEATHER_UNITS", "metric")/' "$USER_ENV_LUA"
        elif grep -qE '^[[:space:]]*--[[:space:]]*hl\.env\([[:space:]]*["'\'']WEATHER_UNITS["'\'']' "$USER_ENV_LUA"; then
          sed -i -E 's/^[[:space:]]*--[[:space:]]*hl\.env\([[:space:]]*["'\'']WEATHER_UNITS["'\''].*/hl.env("WEATHER_UNITS", "metric")/' "$USER_ENV_LUA"
        else
          printf '\nhl.env("WEATHER_UNITS", "metric")\n' >>"$USER_ENV_LUA"
        fi
        echo "${OK} - Set WEATHER_UNITS to metric in user_env.lua" 2>&1 | tee -a "$LOG"
      fi
      USER_ENV_CONF="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/ENVariables.conf"
      if [ -f "$USER_ENV_CONF" ]; then
        if grep -qE '^[[:space:]]*env[[:space:]]*=[[:space:]]*WEATHER_UNITS' "$USER_ENV_CONF"; then
          sed -i -E 's/^[[:space:]]*env[[:space:]]*=[[:space:]]*WEATHER_UNITS.*/env = WEATHER_UNITS,metric/' "$USER_ENV_CONF"
        elif grep -qE '^[[:space:]]*#[[:space:]]*env[[:space:]]*=[[:space:]]*WEATHER_UNITS' "$USER_ENV_CONF"; then
          sed -i -E 's/^[[:space:]]*#[[:space:]]*env[[:space:]]*=[[:space:]]*WEATHER_UNITS.*/env = WEATHER_UNITS,metric/' "$USER_ENV_CONF"
        else
          printf '\nenv = WEATHER_UNITS,metric\n' >>"$USER_ENV_CONF"
        fi
      fi
      break
      ;;
    *)
      echo "${WARN} Please enter 'F' or 'C'."
      ;;
    esac
  done
fi

printf "\\n%.0s" {1..1}

# Capture installed dotfiles version at the start of the workflow so we
# can apply cleanup rules based on the pre-upgrade state, even if a newer
# version marker is copied in later.
INSTALLED_VERSION_AT_START="$(get_installed_dotfiles_version || true)"

# quickshell config
DIRPATH_QS="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"

if [ "$RUN_MODE" = "install" ]; then
  # Fresh install: clean replace (existing dir is backed up then recopied).
  if [ -d "$DIRPATH_QS" ]; then
    # Back up existing quickshell config
    BACKUP_DIR=$(get_backup_dirname)
    mv "$DIRPATH_QS" "$DIRPATH_QS-backup-$BACKUP_DIR" 2>&1 | tee -a "$LOG"
    echo -e "${NOTE} - Backed up quickshell to $DIRPATH_QS-backup-$BACKUP_DIR"
  fi

  echo "${INFO} - Copying quickshell config..." 2>&1 | tee -a "$LOG"
  if [ -d "$DOTFILES_DIR/config/quickshell" ]; then
    if cp -r "$DOTFILES_DIR/config/quickshell/" "$DIRPATH_QS" 2>&1 | tee -a "$LOG"; then
      echo "${OK} - ${YELLOW}quickshell${RESET} copied successfully." 2>&1 | tee -a "$LOG"
      # Remove default shell.qml from copy to enable overview detection
      rm -f "$DIRPATH_QS/shell.qml" 2>&1 | tee -a "$LOG"
    else
      echo "${ERROR} - Failed to copy ${YELLOW}quickshell${RESET} config." 2>&1 | tee -a "$LOG"
      exit 1
    fi
  fi

  # Ensure all quickshell applet subdirectories exist
  for sub in overview qs-hyprview network-widget keybinds wallpaper weather calculator; do
    if [ ! -d "$DIRPATH_QS/$sub" ] && [ -d "$DOTFILES_DIR/config/quickshell/$sub" ]; then
      echo "${INFO} - Copying quickshell $sub config..." 2>&1 | tee -a "$LOG"
      cp -r "$DOTFILES_DIR/config/quickshell/$sub" "$DIRPATH_QS/" 2>&1 | tee -a "$LOG"
      echo "${OK} - Quickshell $sub config copied successfully" 2>&1 | tee -a "$LOG"
    fi
  done
else
  # Upgrade/express: sync repo quickshell files in place so user-created
  # quickshell apps are preserved instead of being moved to a backup.
  echo "${INFO} - Syncing quickshell config (preserving user custom apps)..." 2>&1 | tee -a "$LOG"
  if ! sync_quickshell_config "$LOG"; then
    echo "${ERROR} - Failed to sync ${YELLOW}quickshell${RESET} config." 2>&1 | tee -a "$LOG"
  fi
fi

printf "\n%.0s" {1..1}

restore_hypr_assets "$LOG" "$EXPRESS_MODE"
restore_wlogout_selection "$LOG"
printf "\\n%.0s" {1..1}

restore_user_configs "$LOG" "$EXPRESS_MODE" "$INSTALLED_VERSION_AT_START"
printf "\\n%.0s" {1..1}

restore_user_scripts "$LOG" "$EXPRESS_MODE"
printf "\n%.0s" {1..1}

restore_hypr_files "$LOG" "$EXPRESS_MODE"
apply_user_patches "$LOG"
restore_runtime_personal_state "$LOG"
# After restores, migrate restored Hyprlang (.conf) customizations to Lua.
# Hyprlang is no longer supported, so an unmigrated .conf never loads.
if [ "$RUN_MODE" = "upgrade" ] || [ "$RUN_MODE" = "express" ]; then
  migrate_hypr_to_lua_if_needed "$LOG" "${MIGRATE_HYPR_TO_LUA:-0}" || true
fi
ensure_lua_keybinds "$LOG"
if [ -n "${KOOLDOTS_SELECTED_KB_LAYOUT:-}" ]; then
  set_keyboard_layout_configs "$KOOLDOTS_SELECTED_KB_LAYOUT" "${KOOLDOTS_SELECTED_KB_VARIANT:-}" "${KOOLDOTS_SELECTED_KB_MODEL:-}" "$LOG"
fi
if [ -n "${KOOLDOTS_SELECTED_EDITOR:-}" ] || [ -n "${KOOLDOTS_SELECTED_VISUAL:-}" ]; then
  apply_editor_selection_to_userconfigs "$LOG"
fi
printf "\n%.0s" {1..1}
printf "\n%.0s" {1..1}

# Define the target directory for rofi themes
rofi_DIR="$HOME/.local/share/rofi/themes"

if [ ! -d "$rofi_DIR" ]; then
  mkdir -p "$rofi_DIR"
fi
if [ -d "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/themes" ]; then
  if [ -z "$(ls -A ${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/themes)" ]; then
    echo '/* Dummy Rofi theme */' >"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/themes/dummy.rasi"
  fi
  ln -snf "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/themes/"* "$HOME/.local/share/rofi/themes/"
  # Delete the dummy file if it was created
  if [ -f "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/themes/dummy.rasi" ]; then
    rm "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/themes/dummy.rasi"
  fi
fi

printf "\n%.0s" {1..1}

# Luciole watches ~/.config/luciole for palette changes. Wallust writes a real
# file there; a symlink to ~/.config/hypr would send no event to that folder,
# so open windows would only update after a restart. Seed the real file once.
LUCIOLE_CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/luciole"
LUCIOLE_COLORS_HOST="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/luciole/colors.toml"
if [ -f "$LUCIOLE_COLORS_HOST" ]; then
  mkdir -p "$LUCIOLE_CFG_DIR"
  if [ -L "$LUCIOLE_CFG_DIR/colors.toml" ]; then
    rm -f "$LUCIOLE_CFG_DIR/colors.toml"
  fi
  if [ ! -e "$LUCIOLE_CFG_DIR/colors.toml" ]; then
    cp -f "$LUCIOLE_COLORS_HOST" "$LUCIOLE_CFG_DIR/colors.toml"
  else
    echo "${NOTE} Existing ${YELLOW}$LUCIOLE_CFG_DIR/colors.toml${RESET} kept." | tee -a "$LOG"
  fi
fi

# Superfile: if ~/.config/superfile/config.toml exists, set theme = "wallust";
# otherwise create ~/.config/superfile and copy config/superfile/config.toml.
SUPERFILE_CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/superfile"
SUPERFILE_SRC_DIR="$DOTFILES_DIR/config/superfile"
mkdir -p "$SUPERFILE_CFG_DIR/theme"
if [ -f "$SUPERFILE_CFG_DIR/config.toml" ]; then
  if grep -qE '^[[:space:]]*theme[[:space:]]*=' "$SUPERFILE_CFG_DIR/config.toml"; then
    sed -i -E 's/^[[:space:]]*theme[[:space:]]*=.*/theme = "wallust"/' "$SUPERFILE_CFG_DIR/config.toml"
  else
    sed -i '1i theme = "wallust"' "$SUPERFILE_CFG_DIR/config.toml"
  fi
  echo "${OK} Set ${YELLOW}theme = \"wallust\"${RESET} in $SUPERFILE_CFG_DIR/config.toml." | tee -a "$LOG"
elif [ -f "$SUPERFILE_SRC_DIR/config.toml" ]; then
  cp -f "$SUPERFILE_SRC_DIR/config.toml" "$SUPERFILE_CFG_DIR/config.toml"
  echo "${OK} Copied default ${YELLOW}$SUPERFILE_CFG_DIR/config.toml${RESET} with wallust theme." | tee -a "$LOG"
fi
if [ ! -e "$SUPERFILE_CFG_DIR/theme/wallust.toml" ] && [ -f "$SUPERFILE_SRC_DIR/theme/wallust.toml" ]; then
  cp -f "$SUPERFILE_SRC_DIR/theme/wallust.toml" "$SUPERFILE_CFG_DIR/theme/wallust.toml"
fi

# wallpaper stuff
PICTURES_DIR="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")"
mkdir -p "$PICTURES_DIR/wallpapers"
if cp -r "$SCRIPT_DIR/wallpapers" "$PICTURES_DIR/"; then
  echo "${OK} Some ${MAGENTA}wallpapers${RESET} copied successfully!" | tee -a "$LOG"
else
  echo "${ERROR} Failed to copy some ${YELLOW}wallpapers${RESET}" | tee -a "$LOG"
fi

# Set some files as executable
chmod +x "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/"* 2>&1 | tee -a "$LOG"
chmod +x "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/"* 2>&1 | tee -a "$LOG"
# Set executable for initial-boot.sh
chmod +x "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/initial-boot.sh" 2>&1 | tee -a "$LOG"

# Copy systemd user overrides (e.g., hyprpolkitagent)
SYSTEMD_SRC="$DOTFILES_DIR/config/systemd"
SYSTEMD_DEST="${XDG_CONFIG_HOME:-$HOME/.config}/systemd"
if [ -d "$SYSTEMD_SRC" ]; then
  mkdir -p "$SYSTEMD_DEST"
  cp -r "$SYSTEMD_SRC/." "$SYSTEMD_DEST/" 2>&1 | tee -a "$LOG"
fi

# Reload user systemd and ensure hyprpolkitagent is enabled/running
if command -v systemctl >/dev/null 2>&1; then
  if systemctl --user list-unit-files 2>/dev/null | grep -q '^hyprpolkitagent\.service'; then
    if ! pgrep -u "$UID" -f 'xfce-polkit|polkit-gnome-authentication-agent-1|polkit-kde-authentication-agent-1|hyprpolkitagent' >/dev/null 2>&1; then
      systemctl --user daemon-reload 2>&1 | tee -a "$LOG" || true
      systemctl --user enable hyprpolkitagent 2>&1 | tee -a "$LOG" || true
      systemctl --user start hyprpolkitagent 2>&1 | tee -a "$LOG" || true
    else
      echo "${NOTE} Polkit agent already running. Skipping hyprpolkitagent enable/start." | tee -a "$LOG"
    fi
  fi
  # Mask waybar.service in user scope to prevent duplicate bars on distros (e.g. Debian/Ubuntu/Zorin) that enable it globally
  if systemctl --user list-unit-files 2>/dev/null | grep -q '^waybar\.service'; then
    systemctl --user mask waybar.service 2>&1 | tee -a "$LOG" || true
    systemctl --user stop waybar.service 2>&1 | tee -a "$LOG" || true
  fi
fi

# Optional layout tracker service (the unit was copied above, it is only enabled on request)
prompt_layout_tracker "$LOG"

# Optional screen auto-rotation (convertibles/tablets): on for a Lenovo Yoga, otherwise asked, default No
prompt_autorotate "$LOG"

chassis_type=$(detect_waybar_config)
if [ "$chassis_type" = "desktop" ]; then
  config_file="$waybar_config"
  config_remove=" Laptop"
else
  config_file="$waybar_config_laptop"
  config_remove=""
fi

# Ensure waybar config uses the normalized default.
# - If the current path is not a symlink (regular file), convert it to a symlink.
# - If the symlink points somewhere else (or is broken), reset it to the new default.
WAYBAR_CONFIG_LINK="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/config"
WAYBAR_CONFIG_TARGET="$config_file"
if [ "$RUN_MODE" = "install" ]; then
  if [ -e "$WAYBAR_CONFIG_TARGET" ]; then
    if [ -L "$WAYBAR_CONFIG_LINK" ]; then
      current_target=$(readlink "$WAYBAR_CONFIG_LINK" || true)
      if [ "$current_target" != "$WAYBAR_CONFIG_TARGET" ] || [ ! -e "$WAYBAR_CONFIG_LINK" ]; then
        ln -sf "$WAYBAR_CONFIG_TARGET" "$WAYBAR_CONFIG_LINK" 2>&1 | tee -a "$LOG"
      fi
    else
      ln -sf "$WAYBAR_CONFIG_TARGET" "$WAYBAR_CONFIG_LINK" 2>&1 | tee -a "$LOG"
    fi
  else
    echo "${WARN} Waybar default config target not found at $WAYBAR_CONFIG_TARGET; leaving $WAYBAR_CONFIG_LINK as-is." 2>&1 | tee -a "$LOG"
  fi
else
  restore_upgrade_runtime_selection_state "$LOG"
fi

# Remove inappropriate waybar configs
rm -rf "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/configs/[TOP] Default$config_remove" \
  "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/configs/[BOT] Default$config_remove" \
  "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/configs/[TOP] Default$config_remove (old v1)" \
  "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/configs/[TOP] Default$config_remove (old v2)" \
  "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/configs/[TOP] Default$config_remove (old v3)" \
  "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/configs/[TOP] Default$config_remove (old v4)" 2>&1 | tee -a "$LOG" || true

printf "\n%.0s" {1..1}

# SDDM background auto-sync removed to avoid overriding user-selected themes/wallpapers.

# additional wallpapers
printf "\n%.0s" {1..1}

# The additional wallpapers come from Wallpaper-Bank. The revision that was
# installed is stored next to the wallpapers, so an existing install is
# detected and only asked about again when a newer revision is available.
WALLPAPER_BANK_REPO="${WALLPAPER_BANK_REPO:-https://github.com/LinuxBeginnings/Wallpaper-Bank.git}"
WALLPAPER_BANK_MARKER="$PICTURES_DIR/wallpapers/.wallpaper-bank-revision"
# Dynamically calculate threshold: only a few default wallpapers ship with the dots
default_wallpapers_count=$(find "$SCRIPT_DIR/wallpapers" -type f 2>/dev/null | wc -l || echo 0)
WALLPAPER_BANK_MIN_FILES=$(( ${default_wallpapers_count:-0} + 15 ))

download_wallpaper_bank() {
  local clone_dir revision clone_status
  clone_dir=$(mktemp -d "${TMPDIR:-/tmp}/wallpaper-bank.XXXXXX") || return 1
  trap 'rm -rf "$clone_dir"' EXIT INT TERM

  # --progress draws the transfer meter even though stderr is not a terminal,
  # and tee keeps the clone output in the log as well as on screen. The
  # pipeline reports tee's status, so git's exit code is read from PIPESTATUS.
  git clone --progress --depth 1 --single-branch "$WALLPAPER_BANK_REPO" "$clone_dir/Wallpaper-Bank" 2>&1 | tee -a "$LOG"
  clone_status=${PIPESTATUS[0]}
  if [ "$clone_status" -ne 0 ]; then
    echo "${ERROR} Downloading additional wallpapers failed" | tee -a "$LOG"
    trap - EXIT INT TERM
    rm -rf "$clone_dir"
    return 1
  fi

  if [ ! -d "$clone_dir/Wallpaper-Bank/wallpapers" ]; then
    echo "${ERROR} Wallpapers folder not found in repository." | tee -a "$LOG"
    trap - EXIT INT TERM
    rm -rf "$clone_dir"
    return 1
  fi

  revision=$(git -C "$clone_dir/Wallpaper-Bank" rev-parse HEAD 2>/dev/null || true)
  mkdir -p "$PICTURES_DIR/wallpapers"

  if cp -R "$clone_dir/Wallpaper-Bank/wallpapers/." "$PICTURES_DIR/wallpapers/" >>"$LOG" 2>&1; then
    if [ -n "$revision" ]; then
      printf '%s\n' "$revision" >"$WALLPAPER_BANK_MARKER" 2>/dev/null || true
    fi
    echo "${OK} Additional wallpapers copied successfully." | tee -a "$LOG"
    trap - EXIT INT TERM
    rm -rf "$clone_dir"
    return 0
  fi

  echo "${ERROR} Copying wallpapers failed" | tee -a "$LOG"
  trap - EXIT INT TERM
  rm -rf "$clone_dir"
  return 1
}

wallpaper_bank_revision=""
if [ -f "$WALLPAPER_BANK_MARKER" ]; then
  wallpaper_bank_revision=$(awk 'NF {print $1; exit}' "$WALLPAPER_BANK_MARKER" 2>/dev/null || true)
  if [[ ! "$wallpaper_bank_revision" =~ ^[0-9a-fA-F]{40,64}$ ]]; then
    wallpaper_bank_revision=""
  fi
fi

wallpaper_bank_files=0
if [ -d "$PICTURES_DIR/wallpapers" ]; then
  wallpaper_bank_files=$(find "$PICTURES_DIR/wallpapers" -type f 2>/dev/null | wc -l)
fi
wallpaper_bank_files=$(( ${wallpaper_bank_files:-0} + 0 ))

wallpaper_bank_installed=0
if [ -n "$wallpaper_bank_revision" ] || [ "$wallpaper_bank_files" -ge "$WALLPAPER_BANK_MIN_FILES" ]; then
  wallpaper_bank_installed=1
fi

if [ "${WALLPAPER_BANK_FORCE_UPDATE:-0}" -eq 1 ]; then
  echo "${NOTE} WALLPAPER_BANK_FORCE_UPDATE set: forcing additional wallpaper download..." 2>&1 | tee -a "$LOG"
  download_wallpaper_bank || true
elif [ "$EXPRESS_MODE" -eq 1 ]; then
  if [ "$wallpaper_bank_installed" -eq 1 ]; then
    echo "${NOTE} Express mode: additional wallpapers already installed. Skipping update check." 2>&1 | tee -a "$LOG"
  else
    echo "${NOTE} Express mode: skipping additional wallpaper download prompt." 2>&1 | tee -a "$LOG"
  fi
elif [ "$wallpaper_bank_installed" -eq 1 ]; then
  echo "${INFO} Checking for additional wallpaper updates..." 2>&1 | tee -a "$LOG"
  wallpaper_bank_latest=$(git -c http.connectTimeout=10 ls-remote "$WALLPAPER_BANK_REPO" HEAD 2>/dev/null | awk '{print $1; exit}' || true)
  if [[ ! "$wallpaper_bank_latest" =~ ^[0-9a-fA-F]{40,64}$ ]]; then
    wallpaper_bank_latest=""
  fi

  if [ -z "$wallpaper_bank_latest" ]; then
    echo "${WARN} Could not check for wallpaper updates (remote unreachable or offline). Keeping the installed wallpapers." 2>&1 | tee -a "$LOG"
  elif [ -z "$wallpaper_bank_revision" ]; then
    printf '%s\n' "$wallpaper_bank_latest" >"$WALLPAPER_BANK_MARKER" 2>/dev/null || true
    echo "${OK} Additional wallpapers already installed (recorded revision ${wallpaper_bank_latest:0:8}). Skipping download." 2>&1 | tee -a "$LOG"
  elif [ "$wallpaper_bank_revision" = "$wallpaper_bank_latest" ]; then
    echo "${OK} Additional wallpapers already installed and up to date (${wallpaper_bank_latest:0:8}). Skipping." 2>&1 | tee -a "$LOG"
  else
    echo "${NOTE} Wallpaper update available: installed ${wallpaper_bank_revision:0:8}, latest ${wallpaper_bank_latest:0:8}."
    while true; do
      echo -n "${CAT} Update the additional wallpapers? ${WARN} This downloads ~1GB (y/n): "
      if ! read -r WALL; then
        echo "${WARN} No input available. Keeping the installed wallpapers." 2>&1 | tee -a "$LOG"
        break
      fi

      case $WALL in
      [Yy])
        echo "${NOTE} Updating additional wallpapers..."
        if download_wallpaper_bank; then
          break
        fi
        ;;
      [Nn])
        echo "${NOTE} Keeping the installed wallpapers." 2>&1 | tee -a "$LOG"
        break
        ;;
      *)
        echo "Please enter 'y' or 'n' to proceed."
        ;;
      esac
    done
  fi
else
  echo "${MAGENTA}By default only a few wallpapers are copied${RESET}..."
  while true; do
    echo "${NOTE} A number of these wallpapers are AI generated or enhanced. Select (N/n) if this is an issue for you. "
    echo -n "${CAT} Would you like to download additional wallpapers? ${WARN} This is 1GB in size (y/n): "
    if ! read -r WALL; then
      echo "${WARN} No input available. Skipping additional wallpapers." 2>&1 | tee -a "$LOG"
      break
    fi

    case $WALL in
    [Yy])
      echo "${NOTE} Downloading additional wallpapers..."
      if download_wallpaper_bank; then
        break
      fi
      ;;
    [Nn])
      echo "${NOTE} You chose not to download additional wallpapers." 2>&1 | tee -a "$LOG"
      break
      ;;
    *)
      echo "Please enter 'y' or 'n' to proceed."
      ;;
    esac
  done
fi

# Execute the cleanup function
if [ "$EXPRESS_MODE" -eq 1 ]; then
  cleanup_backups auto "$LOG"
else
  cleanup_backups prompt "$LOG"
fi

# Ensure waybar style uses the normalized default.
# - If the current path is not a symlink (regular file), convert it to a symlink.
# - If the symlink points somewhere else (or is broken), reset it to the new default.
# Ensure waybar style uses the normalized default or valid target.
WAYBAR_STYLE_LINK="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar/style.css"
WAYBAR_STYLE_TARGET="$waybar_style"
if [ "$RUN_MODE" = "install" ]; then
  if [ -e "$WAYBAR_STYLE_TARGET" ]; then
    if [ -L "$WAYBAR_STYLE_LINK" ]; then
      current_target=$(readlink "$WAYBAR_STYLE_LINK" || true)
      if [ "$current_target" != "$WAYBAR_STYLE_TARGET" ] || [ ! -e "$WAYBAR_STYLE_LINK" ]; then
        ln -sf "$WAYBAR_STYLE_TARGET" "$WAYBAR_STYLE_LINK" 2>&1 | tee -a "$LOG"
      fi
    else
      rm -f "$WAYBAR_STYLE_LINK"
      ln -sf "$WAYBAR_STYLE_TARGET" "$WAYBAR_STYLE_LINK" 2>&1 | tee -a "$LOG"
    fi
  else
    echo "${WARN} Waybar default style target not found at $WAYBAR_STYLE_TARGET; leaving $WAYBAR_STYLE_LINK as-is." 2>&1 | tee -a "$LOG"
  fi
else
  if [ ! -e "$WAYBAR_STYLE_LINK" ] || [ ! -L "$WAYBAR_STYLE_LINK" ]; then
    if [ -f "$WAYBAR_STYLE_TARGET" ]; then
      rm -f "$WAYBAR_STYLE_LINK"
      ln -sf "$WAYBAR_STYLE_TARGET" "$WAYBAR_STYLE_LINK" 2>&1 | tee -a "$LOG"
    fi
  fi
fi

printf "\n%.0s" {1..1}

# initialize wallust to avoid config error on hyprland
wallust_args=()
# shellcheck source=/dev/null
if [ -f "$DOTFILES_DIR/config/hypr/scripts/WallustConfig.sh" ]; then
  . "$DOTFILES_DIR/config/hypr/scripts/WallustConfig.sh"
fi
if [ "$EXPRESS_MODE" -eq 1 ]; then
  echo "${NOTE} Express upgrade selected: skipping wallust run entirely." 2>&1 | tee -a "$LOG"
elif [ "$RUN_MODE" != "install" ] && [ "${KOOLDOTS_RUNTIME_THEME_RESTORED:-0}" -eq 1 ]; then
  echo "${NOTE} Preserved existing Wallust/global theme colors from pre-upgrade state; skipping wallust regeneration." 2>&1 | tee -a "$LOG"
elif palette_source_is_butterpal && butterpal_palette_from_image "$wallpaper"; then
  echo "${NOTE} Generating the palette with butterpal." 2>&1 | tee -a "$LOG"
  wallust_cs_from_palette "${wallust_args[@]}" 2>&1 | tee -a "$LOG"
else
  wallust "${wallust_args[@]}" run -s "$wallpaper" 2>&1 | tee -a "$LOG"
fi
if is_nixos && ! command -v waybar-weather >/dev/null 2>&1; then
  echo "${WARN} waybar-weather binary is missing." 2>&1 | tee -a "$LOG"
  echo "Install the current NixOS-Hyprland version to install waybar-weather applet for Waybar" 2>&1 | tee -a "$LOG"
fi

# Ensure shell profile sources /etc/profile (fixes flatpak not showing in rofi on Debian)
ensure_shell_profile_sources_etc_profile "$LOG"

# Bring back the bar that the copy took down. WaybarStartup.sh owns the Waybar
# lifecycle - one-instance lock, masked waybar.service, duplicate clean-up - so
# exactly one bar returns with the newly installed config and style.
if [ "$waybar_was_running" -eq 1 ]; then
  waybar_startup="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/WaybarStartup.sh"
  if [ -x "$waybar_startup" ]; then
    echo "${INFO} - Restarting Waybar with the installed config..." 2>&1 | tee -a "$LOG"
    "$waybar_startup" --restart 2>&1 | tee -a "$LOG" || true
    if pgrep -x waybar >/dev/null 2>&1 || pgrep -x '\.waybar-wrapped' >/dev/null 2>&1; then
      echo "${OK} - Waybar is running again." 2>&1 | tee -a "$LOG"
    else
      echo "${WARN} - Waybar did not come back. Run ${YELLOW}SUPER ALT R${RESET} and check ${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/waybar.log" 2>&1 | tee -a "$LOG"
    fi
  else
    echo "${WARN} - WaybarStartup.sh not found at $waybar_startup; start Waybar manually." 2>&1 | tee -a "$LOG"
  fi
fi

printf "\n%.0s" {1..2}
printf "${OK} GREAT! KooL's Hyprland-Dots is now Loaded & Ready !!! "
printf "\n%.0s" {1..1}
printf "${INFO} However, it is ${MAGENTA}HIGHLY SUGGESTED${RESET} to logout and re-login or better reboot to avoid any issues"
printf "\n%.0s" {1..1}
printf "${SKY_BLUE}Thank you${RESET} for using ${MAGENTA}KooL's Hyprland Configuration${RESET}... ${YELLOW}ENJOY!!!${RESET}"
printf "\n%.0s" {1..3}
