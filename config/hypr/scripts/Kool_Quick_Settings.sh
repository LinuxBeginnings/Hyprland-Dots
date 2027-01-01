#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Rofi menu for KooL Hyprland Quick Settings (SUPER SHIFT E)
# Updated for UserConfigs/configs separation

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
hypr_dir="$config_home/hypr"

# Resolve defaults file used to get terminal/editor values
lua_defaults_file="$hypr_dir/UserConfigs/user_defaults.lua"
lua_system_defaults_file="$hypr_dir/lua/user_defaults.lua"
user_env_lua="$hypr_dir/UserConfigs/user_env.lua"
system_env_lua="$hypr_dir/configs/system_env.lua"
term="${term:-${TERMINAL:-kitty}}"
edit="${edit:-${EDITOR:-}}"
visual="${visual:-${VISUAL:-}}"
# A visual editor replaces edit only when it was configured (user_defaults.lua
# or an hl.env() in user_env.lua / system_env.lua). A VISUAL inherited from the
# session must not override the editor the menu wrote.
visual_explicit=0

# 1. Parse active overrides from user_defaults.lua
if [[ -f "$lua_defaults_file" ]]; then
  lua_term=$(sed -n 's/^[[:space:]]*KOOLDOTS_DEFAULTS\.term[[:space:]]*=[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$lua_defaults_file" | tail -n1)
  lua_edit=$(sed -n 's/^[[:space:]]*KOOLDOTS_DEFAULTS\.edit[[:space:]]*=[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$lua_defaults_file" | tail -n1)
  lua_visual=$(sed -n 's/^[[:space:]]*KOOLDOTS_DEFAULTS\.visual[[:space:]]*=[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$lua_defaults_file" | tail -n1)
  [[ -n "$lua_term" ]] && term="$lua_term"
  [[ -n "$lua_edit" ]] && edit="$lua_edit"
  [[ -n "$lua_visual" ]] && { visual="$lua_visual"; visual_explicit=1; }
fi
# 2. Parse env overrides from user_env.lua / system_env.lua
for env_file in "$user_env_lua" "$system_env_lua"; do
  if [[ -f "$env_file" ]]; then
    env_edit=$(sed -n 's/^[[:space:]]*hl\.env([[:space:]]*["\x27]EDITOR["\x27][[:space:]]*,[[:space:]]*["\x27]\([^"\x27]*\)["\x27].*$/\1/p' "$env_file" | tail -n1)
    env_visual=$(sed -n 's/^[[:space:]]*hl\.env([[:space:]]*["\x27]VISUAL["\x27][[:space:]]*,[[:space:]]*["\x27]\([^"\x27]*\)["\x27].*$/\1/p' "$env_file" | tail -n1)
    [[ -n "$env_edit" ]] && edit="$env_edit"
    [[ -n "$env_visual" ]] && { visual="$env_visual"; visual_explicit=1; }
  fi
done
# 3. Fallback to system lua defaults
if [[ -z "${lua_term:-}" && -f "$lua_system_defaults_file" ]]; then
  sys_term=$(sed -n 's/^[[:space:]]*KOOLDOTS_DEFAULTS\.term[[:space:]]*=[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$lua_system_defaults_file" | tail -n1)
  [[ -n "$sys_term" ]] && term="$sys_term"
fi
if [[ -z "${edit:-}" && -f "$lua_system_defaults_file" ]]; then
  sys_edit=$(sed -n 's/^[[:space:]]*KOOLDOTS_DEFAULTS\.edit[[:space:]]*=[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$lua_system_defaults_file" | tail -n1)
  [[ -n "$sys_edit" ]] && edit="$sys_edit"
fi

# Final fallback for editor
if [[ -z "${edit:-}" ]]; then
  if command -v nvim >/dev/null 2>&1; then
    edit="nvim"
  elif command -v vim >/dev/null 2>&1; then
    edit="vim"
  else
    edit="nano"
  fi
fi
# ##################################### #

# variables
configs="$hypr_dir/configs"
UserConfigs="$hypr_dir/UserConfigs"
rofi_theme="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config-edit.rasi"
msg=' ⁉️ Choose what to do ⁉️'
iDIR="${XDG_CONFIG_HOME:-$HOME/.config}/swaync/images"
scriptsDir="$hypr_dir/scripts"
UserScripts="$hypr_dir/UserScripts"
user_defaults_lua="$UserConfigs/user_defaults.lua"
user_env_lua="$UserConfigs/user_env.lua"
user_keybinds_lua="$UserConfigs/user_keybinds.lua"
user_startup_lua="$UserConfigs/user_startup.lua"
user_window_rules_lua="$UserConfigs/user_window_rules.lua"
user_layer_rules_lua="$UserConfigs/user_layer_rules.lua"
user_settings_lua="$UserConfigs/user_settings.lua"
user_decorations_lua="$UserConfigs/user_decorations.lua"
user_animations_lua="$UserConfigs/user_animations.lua"
user_laptops_lua="$UserConfigs/user_laptops.lua"
user_monitors_lua="$UserConfigs/monitors.lua"

# Function to show info notification
show_info() {
  if [[ -f "$iDIR/info.png" ]]; then
    notify-send -i "$iDIR/info.png" "Info" "$1"
  else
    notify-send "Info" "$1"
  fi
}

check_lua_syntax() {
  local target_file="$1"
  [[ -n "$target_file" && "$target_file" == *.lua ]] || return 0
  local filename
  filename="$(basename "$target_file")"

  if ! command -v luac >/dev/null 2>&1; then
    if [[ -f "$iDIR/note.png" ]]; then
      notify-send -u normal -t 5000 -i "$iDIR/note.png" "Lua Syntax Check" "luac not found can't run syntax check on $filename"
    else
      notify-send -u normal -t 5000 "Lua Syntax Check" "luac not found can't run syntax check on $filename"
    fi
    return 0
  fi

  local err_out
  if err_out=$(luac -p "$target_file" 2>&1); then
    if [[ -f "$iDIR/note.png" ]]; then
      notify-send -u low -t 3000 -i "$iDIR/note.png" "Lua Syntax Check" "Syntax check passed for $filename"
    else
      notify-send -u low -t 3000 "Lua Syntax Check" "Syntax check passed for $filename"
    fi
  else
    if [[ -f "$iDIR/error.png" ]]; then
      notify-send -u critical -t 8000 -i "$iDIR/error.png" "Lua Syntax Error" "Failed syntax check on $filename:\n$err_out"
    else
      notify-send -u critical -t 8000 "Lua Syntax Error" "Failed syntax check on $filename:\n$err_out"
    fi
  fi
}

if [[ "${1:-}" == "--check-lua" ]]; then
  check_lua_syntax "${2:-}"
  exit 0
fi

get_context_monitor_name() {
  if ! command -v hyprctl >/dev/null 2>&1; then
    return 1
  fi
  local monitor=""
  if command -v jq >/dev/null 2>&1; then
    monitor="$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.monitor // empty' | head -n1)"
    if [[ -z "$monitor" ]]; then
      monitor="$(hyprctl monitors -j 2>/dev/null | jq -r '.[] | select(.focused) | .name' | head -n1)"
    fi
  else
    monitor="$(hyprctl monitors 2>/dev/null | awk '/^Monitor/{name=$2} /focused: yes/{print name; exit}')"
  fi
  printf '%s' "$monitor"
}

# Determine whether an editor command is terminal-based (TUI)
is_tui_editor() {
  local -a cmd=("$@")
  local bin base arg
  [[ ${#cmd[@]} -eq 0 ]] && return 1

  bin="${cmd[0]}"
  base="$(basename "$bin")"

  case "$base" in
  vi | vim | nvim | nano | hx | helix | kak | micro | emacs-nox | ttt)
    return 0
    ;;
  emacs | emacsclient)
    for arg in "${cmd[@]:1}"; do
      case "$arg" in
      -nw | --no-window-system | -t | --tty)
        return 0
        ;;
      esac
    done
    return 1
    ;;
  esac

  return 1
}

resolve_system_lua_file() {
  local file_name="$1"
  local preferred="$configs/$file_name"
  local legacy="$UserConfigs/$file_name"
  if [[ -f "$preferred" || ! -f "$legacy" ]]; then
    printf '%s' "$preferred"
  else
    printf '%s' "$legacy"
  fi
}

resolve_system_keybinds_file() {
  # configs/system_keybinds.lua is the file Hyprland loads. The old
  # lua/keybinds.lua template is NOT loaded, so it must never be offered for
  # editing unless it is genuinely all that exists on an older install.
  local canonical_system_lua="$configs/system_keybinds.lua"
  local legacy_system_lua="$UserConfigs/system_keybinds.lua"
  local old_template_lua="$hypr_dir/lua/keybinds.lua"
  if [[ -f "$canonical_system_lua" ]]; then
    printf '%s' "$canonical_system_lua"
  elif [[ -f "$legacy_system_lua" ]]; then
    printf '%s' "$legacy_system_lua"
  else
    printf '%s' "$old_template_lua"
  fi
}
rainbow_mode_file() {
  printf '%s' "$UserScripts/rainbow-borders.mode"
}

rainbow_write_mode() {
  local mode="$1"
  printf '%s\n' "$mode" >"$(rainbow_mode_file)"
}

rainbow_read_mode() {
  local mode_file rainbow_script lowcpu_script lockfile
  mode_file="$(rainbow_mode_file)"
  rainbow_script="$UserScripts/RainbowBorders.sh"
  lowcpu_script="$UserScripts/RainbowBorders-low-cpu.sh"
  lockfile="${RB_LOCKFILE:-/tmp/hypr-rainbowborders.lock}"

  if [[ -f "$mode_file" ]]; then
    tr -d '[:space:]' <"$mode_file"
    return
  fi

  # Backward-compatible detection when no mode file exists yet.
  if [[ -f "$lockfile" ]]; then
    local oldpid
    oldpid="$(cat "$lockfile" 2>/dev/null || true)"
    if [[ -n "${oldpid:-}" ]] && kill -0 "$oldpid" 2>/dev/null; then
      printf '%s' "low_cpu"
      return
    fi
  fi
  if pgrep -f 'RainbowBorders-low-cpu\.sh' >/dev/null 2>&1; then
    printf '%s' "low_cpu"
    return
  fi
  if [[ -f "$rainbow_script" ]]; then
    local effect
    effect=$(grep -E '^EFFECT_TYPE=' "$rainbow_script" 2>/dev/null | sed -E 's/^EFFECT_TYPE="?([^"]*)"?/\1/' | head -n1)
    if [[ -n "$effect" ]]; then
      printf '%s' "$effect"
      return
    fi
    printf '%s' "unknown"
    return
  fi
  printf '%s' "disabled"
}

stop_lowcpu_rainbow() {
  local lockfile="${RB_LOCKFILE:-/tmp/hypr-rainbowborders.lock}"
  local oldpid=""
  if [[ -f "$lockfile" ]]; then
    oldpid="$(cat "$lockfile" 2>/dev/null || true)"
    if [[ -n "${oldpid:-}" ]] && kill -0 "$oldpid" 2>/dev/null; then
      kill "$oldpid" >/dev/null 2>&1 || true
      sleep 0.1
      kill -0 "$oldpid" 2>/dev/null && kill -9 "$oldpid" >/dev/null 2>&1 || true
    fi
    rm -f "$lockfile" >/dev/null 2>&1 || true
  fi
  pkill -f 'RainbowBorders-low-cpu\.sh' >/dev/null 2>&1 || true
}

# The classic script animates too, and both loops write
# general:col.active_border, so switching effects has to stop the one that is
# running. The classic script holds a PID lock, so a new instance would
# otherwise exit on it and the effect would never change.
stop_classic_rainbow() {
  local lockfile="${RB_CLASSIC_LOCKFILE:-/tmp/hypr-rainbowborders-classic.lock}"
  local oldpid=""
  if [[ -f "$lockfile" ]]; then
    oldpid="$(cat "$lockfile" 2>/dev/null || true)"
    if [[ -n "${oldpid:-}" ]] && kill -0 "$oldpid" 2>/dev/null; then
      kill "$oldpid" >/dev/null 2>&1 || true
      sleep 0.1
      kill -0 "$oldpid" 2>/dev/null && kill -9 "$oldpid" >/dev/null 2>&1 || true
    fi
    rm -f "$lockfile" >/dev/null 2>&1 || true
  fi
  pkill -f 'RainbowBorders\.sh' >/dev/null 2>&1 || true
}

start_lowcpu_rainbow() {
  local lowcpu_script="$UserScripts/RainbowBorders-low-cpu.sh"
  if [[ ! -x "$lowcpu_script" ]]; then
    if [[ -f "$lowcpu_script" ]]; then
      chmod +x "$lowcpu_script" >/dev/null 2>&1 || true
    fi
  fi
  if [[ ! -x "$lowcpu_script" ]]; then
    show_info "RainbowBorders-low-cpu.sh not found in $UserScripts."
    return 1
  fi
  # Only one loop may own the border; keep the classic script disabled too so
  # Refresh won't overwrite this one.
  stop_classic_rainbow
  stop_lowcpu_rainbow
  "$lowcpu_script" >/dev/null 2>&1 &
  return 0
}

ensure_classic_rainbow_enabled() {
  local rainbow_script="$UserScripts/RainbowBorders.sh"
  local disabled_sh_bak="${rainbow_script}.bak"
  local disabled_bak_sh="$UserScripts/RainbowBorders.bak.sh"

  if [[ -f "$disabled_sh_bak" && -f "$disabled_bak_sh" ]]; then
    if [[ "$disabled_sh_bak" -nt "$disabled_bak_sh" ]]; then
      rm -f "$disabled_bak_sh"
    else
      rm -f "$disabled_sh_bak"
    fi
  fi

  if [[ -f "$rainbow_script" ]]; then
    return 0
  fi
  if [[ -f "$disabled_sh_bak" ]]; then
    mv "$disabled_sh_bak" "$rainbow_script" || return 1
    return 0
  fi
  if [[ -f "$disabled_bak_sh" ]]; then
    mv "$disabled_bak_sh" "$rainbow_script" || return 1
    return 0
  fi
  return 1
}

disable_classic_rainbow() {
  local rainbow_script="$UserScripts/RainbowBorders.sh"
  local disabled_sh_bak="${rainbow_script}.bak"
  if [[ -f "$rainbow_script" ]]; then
    mv "$rainbow_script" "$disabled_sh_bak" || return 1
  fi
  return 0
}

set_classic_effect_type() {
  local rainbow_script="$UserScripts/RainbowBorders.sh"
  local mode="$1"
  if grep -q '^EFFECT_TYPE=' "$rainbow_script" 2>/dev/null; then
    sed -i 's/^EFFECT_TYPE=.*/EFFECT_TYPE="'"$mode"'"/' "$rainbow_script"
  else
    if head -n1 "$rainbow_script" | grep -q '^#!'; then
      sed -i '1a EFFECT_TYPE="'"$mode"'"' "$rainbow_script"
    else
      sed -i '1i EFFECT_TYPE="'"$mode"'"' "$rainbow_script"
    fi
  fi
}

# Function to toggle Rainbow Borders script availability and refresh UI components
toggle_rainbow_borders() {
  local rainbow_script="$UserScripts/RainbowBorders.sh"
  local refresh_script="$scriptsDir/Refresh.sh"
  local status=""
  local current

  current="$(rainbow_read_mode)"
  if [[ "$current" == "disabled" ]]; then
    # Prefer restoring classic script; if missing, start low-cpu when available.
    if ensure_classic_rainbow_enabled; then
      rainbow_write_mode "gradient_flow"
      set_classic_effect_type "gradient_flow"
      status="enabled"
    elif [[ -x "$UserScripts/RainbowBorders-low-cpu.sh" || -f "$UserScripts/RainbowBorders-low-cpu.sh" ]]; then
      if start_lowcpu_rainbow; then
        rainbow_write_mode "low_cpu"
        status="enabled (low cpu)"
      else
        return
      fi
    else
      show_info "RainbowBorders script not found in $UserScripts (checked .sh, .sh.bak, .bak.sh, low-cpu)."
      return
    fi
  else
    stop_lowcpu_rainbow
    stop_classic_rainbow
    disable_classic_rainbow || true
    rainbow_write_mode "disabled"
    status="disabled"
    if command -v hyprctl &>/dev/null; then
      hyprctl reload >/dev/null 2>&1 || true
    fi
  fi

  # Run refresh if available, otherwise apply borders directly
  if [[ -x "$refresh_script" ]]; then
    "$refresh_script" >/dev/null 2>&1 &
  elif [[ "$status" == enabled* ]]; then
    current="$(rainbow_read_mode)"
    if [[ "$current" == "low_cpu" ]]; then
      start_lowcpu_rainbow >/dev/null 2>&1 || true
    elif [[ -x "$rainbow_script" ]]; then
      "$rainbow_script" >/dev/null 2>&1 &
    fi
  fi

  if [[ -n "$status" ]]; then
    show_info "Rainbow Borders ${status}."
  fi
}

# Submenu to choose Rainbow Borders mode
# (disable, wallust_random, rainbow, gradient_flow, low_cpu)
rainbow_borders_menu() {
  local rainbow_script="$UserScripts/RainbowBorders.sh"
  local lowcpu_script="$UserScripts/RainbowBorders-low-cpu.sh"
  local refresh_script="$scriptsDir/Refresh.sh"

  # Determine current mode/status (internal)
  local current
  current="$(rainbow_read_mode)"

  # Map internal mode to friendly display
  local current_display="$current"
  local active_option=""
  case "$current" in
  wallust_random)
    current_display="Wallust Color"
    active_option="Wallust Color"
    ;;
  rainbow)
    current_display="Original Rainbow"
    active_option="Original Rainbow"
    ;;
  gradient_flow)
    current_display="Gradient Flow"
    active_option="Gradient Flow"
    ;;
  low_cpu)
    current_display="Low CPU Rainbow"
    active_option="Low CPU Rainbow"
    ;;
  disabled)
    current_display="Disabled"
    active_option="Disable Rainbow Borders"
    ;;
  esac

  # Build options and mark the active one
  local raw_options=(
    "Disable Rainbow Borders"
    "Wallust Color"
    "Original Rainbow"
    "Gradient Flow"
    "Low CPU Rainbow"
  )

  local default_row=0
  local MARKER="👉"
  local menu_options=("${raw_options[@]}")
  for i in "${!menu_options[@]}"; do
    if [[ "${menu_options[i]}" == "$active_option" ]]; then
      menu_options[i]="$MARKER ${menu_options[i]}"
      default_row=$i
      break
    fi
  done

  local choice
  "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/RofiFocusedWallpaperLink.sh" >/dev/null 2>&1 || true
  choice=$(printf "%s\n" "${menu_options[@]}" | rofi -i -dmenu -config "$rofi_theme" -mesg "Rainbow Borders: current = $current_display" -selected-row "$default_row")

  [[ -z "$choice" ]] && return

  choice="${choice#"$MARKER "}"

  case "$choice" in
  "Disable Rainbow Borders")
    stop_lowcpu_rainbow
    stop_classic_rainbow
    disable_classic_rainbow || true
    rainbow_write_mode "disabled"
    current="disabled"
    if command -v hyprctl &>/dev/null; then
      hyprctl reload >/dev/null 2>&1 || true
    fi
    ;;
  "Wallust Color" | "Original Rainbow" | "Gradient Flow")
    local mode=""
    case "$choice" in
    "Wallust Color") mode="wallust_random" ;;
    "Original Rainbow") mode="rainbow" ;;
    "Gradient Flow") mode="gradient_flow" ;;
    esac

    stop_lowcpu_rainbow
    stop_classic_rainbow
    if ! ensure_classic_rainbow_enabled; then
      show_info "RainbowBorders script not found in $UserScripts."
      return
    fi
    set_classic_effect_type "$mode"
    rainbow_write_mode "$mode"
    current="$mode"
    ;;
  "Low CPU Rainbow")
    # Animated low-overhead loop from RainbowBorders-low-cpu.sh
    if [[ ! -f "$lowcpu_script" ]]; then
      show_info "RainbowBorders-low-cpu.sh not found in $UserScripts."
      return
    fi
    # Keep classic one-shot disabled while low-cpu animation owns the border.
    disable_classic_rainbow || true
    if ! start_lowcpu_rainbow; then
      return
    fi
    rainbow_write_mode "low_cpu"
    current="low_cpu"
    ;;
  *)
    return
    ;;
  esac

  # Run refresh if available (Refresh.sh honors rainbow-borders.mode)
  if [[ -x "$refresh_script" ]]; then
    "$refresh_script" >/dev/null 2>&1 &
  fi

  # Apply mode immediately (in case refresh doesn't trigger it)
  if [[ "$current" == "low_cpu" ]]; then
    # already started above; ensure still running
    if ! pgrep -f 'RainbowBorders-low-cpu\.sh' >/dev/null 2>&1; then
      start_lowcpu_rainbow >/dev/null 2>&1 || true
    fi
  elif [[ "$current" != "disabled" && -x "$rainbow_script" ]]; then
    "$rainbow_script" >/dev/null 2>&1 &
  fi

  # No notifications; mode is shown in the menu
}

# Submenu to choose which tool extracts the wallpaper palette.
# (butterpal, wallust)
palette_source_menu() {
  local state_file refresh_script current
  state_file="$(palette_source_state_file)"
  refresh_script="$scriptsDir/WallustSwww.sh"
  current="$(palette_source_current)"

  # Map the resolved source onto the friendly label and the row to mark.
  local current_display="Butterpal"
  local active_option="Butterpal"
  case "$current" in
  wallust)
    current_display="Wallust"
    active_option="Wallust"
    ;;
  esac

  # Build options and mark the active one
  local raw_options=(
    "Butterpal"
    "Wallust"
  )

  local default_row=0
  local MARKER="👉"
  local menu_options=("${raw_options[@]}")
  for i in "${!menu_options[@]}"; do
    if [[ "${menu_options[i]}" == "$active_option" ]]; then
      menu_options[i]="$MARKER ${menu_options[i]}"
      default_row=$i
      break
    fi
  done

  local choice
  "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/RofiFocusedWallpaperLink.sh" >/dev/null 2>&1 || true
  choice=$(printf "%s\n" "${menu_options[@]}" | rofi -i -dmenu -config "$rofi_theme" -mesg "Wallpaper Palette: current = $current_display" -selected-row "$default_row")

  [[ -z "$choice" ]] && return

  choice="${choice#"$MARKER "}"

  local selected=""
  case "$choice" in
  "Butterpal") selected="butterpal" ;;
  "Wallust") selected="wallust" ;;
  *) return ;;
  esac

  # Nothing to do when the row already in effect is picked again.
  [[ "$selected" == "$current" ]] && return

  if [[ "$selected" == "butterpal" ]] && ! command -v butterpal >/dev/null 2>&1; then
    show_info "butterpal is not installed, so the palette source was left unchanged."
    return
  fi

  mkdir -p "$(dirname "$state_file")"
  printf '%s\n' "$selected" >"$state_file"

  # Regenerate and reload so the change is visible at once. WallustSwww.sh
  # owns the render and the Waybar/cava/border reloads, so this is the same
  # path a wallpaper change takes.
  if [[ -x "$refresh_script" ]]; then
    "$refresh_script" >/dev/null 2>&1 &
  fi

  # No notifications; source is shown in the menu
}

handle_choice() {
  local choice="$1"
  local quick_settings_monitor="$2"
  local file=""
  local qs_state_dir="" qs_discard="" qs_nwg_pid=""

  case "$choice" in
  "Manage User Defaults" | "Configure User Defaults" | "Set User Defaults")
    if [[ -x "$scriptsDir/RofiUserDefaults.sh" ]]; then
      "$scriptsDir/RofiUserDefaults.sh"
    elif [[ -x "${BASH_SOURCE[0]%/*}/RofiUserDefaults.sh" ]]; then
      "${BASH_SOURCE[0]%/*}/RofiUserDefaults.sh"
    fi
    ;;
  "Edit User Defaults")
    file="$user_defaults_lua"
    ;;
  "Edit User ENV variables" | "Set User ENV variables")
    file="$user_env_lua"
    ;;
  "Edit User Keybinds" | "Set User Keybinds")
    file="$user_keybinds_lua"
    ;;
  "Edit User Startup Apps (overlay)")
    file="$user_startup_lua"
    ;;
  "Edit User Window Rules (overlay)")
    file="$user_window_rules_lua"
    ;;
  "Edit User Layer Rules (overlay)")
    file="$user_layer_rules_lua"
    ;;
  "Edit User Settings")
    file="$user_settings_lua"
    ;;
  "Edit User Decorations" | "Set User Decorations")
    file="$user_decorations_lua"
    ;;
  "Edit User Animations")
    file="$user_animations_lua"
    ;;
  "Edit User Laptop Settings")
    file="$user_laptops_lua"
    ;;
  "Select Hyprview Layout")
    "$scriptsDir/select-hyprview-layout.sh"
    ;;
  "Edit System Default Keybinds")
    file="$(resolve_system_keybinds_file)"
    ;;
  "Edit System Default Startup Apps")
    file="$(resolve_system_lua_file system_startup.lua)"
    ;;
  "Edit System Default Window Rules")
    file="$(resolve_system_lua_file system_window_rules.lua)"
    ;;
  "Edit System Default Layer Rules")
    file="$(resolve_system_lua_file system_layer_rules.lua)"
    ;;
  "Edit System Default Settings")
    file="$(resolve_system_lua_file system_settings.lua)"
    ;;
  "Change Starship Prompt") "$scriptsDir/ChangeStarshipPrompt.sh" ;;
  "Set SDDM Wallpaper")
    if [[ -n "$quick_settings_monitor" ]]; then
      "$scriptsDir/sddm_wallpaper.sh" --normal "$quick_settings_monitor"
    else
      "$scriptsDir/sddm_wallpaper.sh" --normal
    fi
    ;;
  # The same Quickshell deck SUPER W opens, in front of the rofi menu it falls
  # back to, so both entry points reach one code path.
  "Wallpaper Carousel") "$scriptsDir/QsWallpaper.sh select" ;;
  "Choose Kitty Terminal Theme") "$scriptsDir/Kitty_themes.sh" ;;
  "Choose Ghostty Terminal Theme") "$scriptsDir/Ghostty_themes.sh" ;;
  "Choose Witty Terminal Theme") "$scriptsDir/Witty_themes.sh" ;;
  "Choose Foot Terminal Theme") "$scriptsDir/Foot_themes.sh" ;;
  "Choose Superfile Theme") "$scriptsDir/Superfile_themes.sh" ;;
  "Choose Wlogout Theme") "$scriptsDir/RofiWlogoutTheme.sh" ;;
  "Choose Wlogout Wallpaper") "$scriptsDir/RofiWlogoutWallust.sh" ;;
  "Edit User Monitor config")
    file="$user_monitors_lua"
    ;;
  "Arrange Monitors (nwg-displays)")
    if ! command -v nwg-displays &>/dev/null; then
      notify-send -i "$iDIR/error.png" "E-R-R-O-R" "Install nwg-displays first"
      return
    fi
    # nwg-displays writes a hyprlang monitors.conf that this Lua config never
    # reads, and it applies its own arrangement with `hyprctl reload` - which
    # re-runs the Lua config and puts the STORED layout back on screen. So it is
    # pointed at a discard path in the runtime state directory, and what it wrote
    # is imported afterwards: that both applies the drag and persists it to
    # UserConfigs/monitors.lua, which the Lua config DOES read.
    #
    # The path keeps its .conf suffix on purpose: nwg derives the Lua sibling it
    # also writes from it (removesuffix(".conf") + ".lua"), and a path that does
    # not end in .conf makes it fall back to ~/.config/hypr/monitors.lua instead.
    qs_state_dir="${XDG_RUNTIME_DIR:-/tmp}/kooldots-display-profiles"
    qs_discard="$qs_state_dir/nwg-monitors.discard.conf"
    mkdir -p -- "$qs_state_dir"
    rm -f -- "$qs_discard" "$qs_state_dir/nwg-monitors.discard.lua"
    # Pause BEFORE the GUI starts, with our own PID: nwg's reload emits monitor
    # events, and the watcher would re-apply the stored layout over the drag.
    # Writing the pause file after the fork would leave that window open.
    printf '%s\n' "$$" >"$qs_state_dir/pause"
    nwg-displays -m "$qs_discard" 9>&- &
    qs_nwg_pid=$!
    printf '%s\n' "$qs_nwg_pid" >"$qs_state_dir/pause"
    wait "$qs_nwg_pid" || true
    rm -f -- "$qs_state_dir/pause"
    if [[ -s $qs_discard ]] && grep -q '^[[:space:]]*monitor=' "$qs_discard" 2>/dev/null; then
      "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/DisplayProfile.sh" import-nwg "$qs_discard" \
        >/dev/null 2>&1 || true
    elif [[ -s "$qs_state_dir/nwg-monitors.discard.lua" ]] && grep -q 'hl\.monitor' "$qs_state_dir/nwg-monitors.discard.lua" 2>/dev/null; then
      "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/DisplayProfile.sh" import-nwg "$qs_state_dir/nwg-monitors.discard.lua" \
        >/dev/null 2>&1 || true
    fi
    rm -f -- "$qs_discard" "$qs_state_dir/nwg-monitors.discard.lua"
    notify-send -i "$iDIR/ja.png" "Monitors" \
      "To keep this arrangement: SUPER+ALT+D then 'Save current state as...'"
    ;;
  "GTK Settings (nwg-look)")
    if ! command -v nwg-look &>/dev/null; then
      notify-send -i "$iDIR/error.png" "E-R-R-O-R" "Install nwg-look first"
      return
    fi
    nwg-look
    ;;
  "QT Apps Settings (qt6ct)")
    if ! command -v qt6ct &>/dev/null; then
      notify-send -i "$iDIR/error.png" "E-R-R-O-R" "Install qt6ct first"
      return
    fi
    qt6ct
    ;;
  "QT Apps Settings (qt5ct)")
    if ! command -v qt5ct &>/dev/null; then
      notify-send -i "$iDIR/error.png" "E-R-R-O-R" "Install qt5ct first"
      return
    fi
    qt5ct
    ;;
  "Set Hyprlock Wallpaper" | "Set Hyprlock paper")
    if [[ -n "$quick_settings_monitor" ]]; then
      "$scriptsDir/HyprlockWallpaperSelect.sh" "$quick_settings_monitor"
    else
      "$scriptsDir/HyprlockWallpaperSelect.sh"
    fi
    ;;
  "Choose Hyprland Animations") "$scriptsDir/Animations.sh" ;;
  "Choose Monitor Profiles") "$scriptsDir/MonitorProfiles.sh" ;;
  "Choose Rofi Themes") "$scriptsDir/RofiThemeSelector.sh" ;;
  "Search for Keybinds") "$scriptsDir/KeyBinds.sh" ;;
  "Choose Palette Source") palette_source_menu ;;
  "Toggle Waybar Weather units"* | "Toggle Waybar Weather units (C/F)") "$scriptsDir/Toggle-weather-waybar-units.sh" ;;
  "Toggle Waybar Clock (12H/24H)") "$scriptsDir/ToggleWaybarTime.sh" ;;
  "Waybar Font & Scaling Settings" | "Waybar Font Settings") "$scriptsDir/WaybarFontSelector.sh" ;;
  "Toggle Game Mode") "$scriptsDir/GameMode.sh" ;;
  "Toggle Window Wobble"*) "$scriptsDir/ToggleWobble.sh" ;;
  "Rainbow Borders Mode") rainbow_borders_menu ;;
  *) return ;;
  esac

  if [ -n "$file" ]; then
    local -a edit_cmd term_cmd visual_cmd selected_cmd
    read -r -a edit_cmd <<<"$edit"
    read -r -a term_cmd <<<"$term"
    [[ -n "$visual" ]] && read -r -a visual_cmd <<<"$visual"
    selected_cmd=("${edit_cmd[@]}")
    # A configured visual editor replaces edit only when it is a GUI editor.
    # A visual that is itself terminal-based (e.g. visual = "nvim") cannot be
    # opened any way but through edit, so it must not shadow it. See the
    # visual_explicit note at the top of the script.
    if [[ $visual_explicit -eq 1 && ${#visual_cmd[@]} -gt 0 ]] && ! is_tui_editor "${visual_cmd[@]}"; then
      selected_cmd=("${visual_cmd[@]}")
    fi

    (
      if is_tui_editor "${selected_cmd[@]}"; then
        if [[ -x "$scriptsDir/LaunchTerminal.sh" ]]; then
          "$scriptsDir/LaunchTerminal.sh" "$term" "${selected_cmd[*]} '$file'; '$scriptsDir/Kool_Quick_Settings.sh' --check-lua '$file'"
        elif command -v kitty >/dev/null 2>&1; then
          kitty "${selected_cmd[@]}" "$file"
          check_lua_syntax "$file"
        elif command -v ghostty >/dev/null 2>&1; then
          ghostty -e "${selected_cmd[@]}" "$file"
          check_lua_syntax "$file"
        elif command -v alacritty >/dev/null 2>&1; then
          alacritty -e "${selected_cmd[@]}" "$file"
          check_lua_syntax "$file"
        elif command -v "${term_cmd[0]}" >/dev/null 2>&1; then
          "${term_cmd[@]}" -e "${selected_cmd[@]}" "$file"
          check_lua_syntax "$file"
        fi
      else
        "${selected_cmd[@]}" "$file"
        check_lua_syntax "$file"
      fi
    ) >/dev/null 2>&1 &
  fi
}

get_weather_units_label() {
  local unit="metric"
  local env_lua="$UserConfigs/user_env.lua"
  local waybar_cfg="${XDG_CONFIG_HOME:-$HOME/.config}/waybar-weather/config.toml"

  if [[ -f "$env_lua" ]]; then
    local val
    val=$(awk -F'[,()]' '/^[[:space:]]*hl\.env/ && /WEATHER_UNITS/ { val=$3; gsub(/[^a-zA-Z0-9_-]/, "", val); print val }' "$env_lua" | tail -n1)
    [[ -n "$val" ]] && unit="$val"
  elif [[ -f "$waybar_cfg" ]]; then
    local val
    val=$(awk -F'=' '/^[[:space:]]*units/ { val=$2; sub(/#.*$/, "", val); gsub(/[^a-zA-Z0-9_-]/, "", val); print val }' "$waybar_cfg" | tail -n1)
    [[ -n "$val" ]] && unit="$val"
  elif [[ -n "${WEATHER_UNITS:-}" ]]; then
    unit="$WEATHER_UNITS"
  fi

  unit=$(echo "$unit" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')
  if [[ "$unit" == "imperial" || "$unit" == "fahrenheit" || "$unit" == "f" ]]; then
    echo "Imperial (°F)"
  else
    echo "Metric (°C)"
  fi
}

get_wobble_label() {
  # Delegated to the toggle script so the wobble parsing lives in exactly one
  # place. --status is read-only and has no side effects, so it is safe to call
  # every time a menu is drawn.
  local script="$scriptsDir/ToggleWobble.sh"
  local label=""

  if [[ -x "$script" ]]; then
    label="$("$script" --status 2>/dev/null)"
  fi

  printf '%s\n' "${label:-Unknown}"
}

get_palette_source_label() {
  case "$(palette_source_current)" in
  butterpal) printf 'Butterpal' ;;
  wallust) printf 'Wallust' ;;
  *) printf 'Unknown' ;;
  esac
}

# Wallpaper palette source: butterpal, or wallust's own extraction.
#
# Delegated to WallustConfig.sh so the state-file path and the resolution
# order (environment, then state file, then auto-detect) live in exactly one
# place. It is sourced in a subshell so its globals - wallust_args and friends
# - do not leak into this script.
palette_source_state_file() {
  local config="$scriptsDir/WallustConfig.sh"
  local state_file=""

  if [[ -f "$config" ]]; then
    state_file="$(
      . "$config" >/dev/null 2>&1
      wallust_palette_source_file
    )"
  fi

  printf '%s' "${state_file:-${XDG_STATE_HOME:-$HOME/.local/state}/hypr/palette_source}"
}

palette_source_current() {
  local config="$scriptsDir/WallustConfig.sh"
  local source=""

  if [[ -f "$config" ]]; then
    source="$(
      . "$config" >/dev/null 2>&1
      printf '%s' "$palette_source"
    )"
  fi

  printf '%s' "${source:-wallust}"
}

show_category_menu() {
  local category="$1"
  local quick_settings_monitor="$2"
  local options=""

  case "$category" in
  "[[ User Settings ]]")
    options=$(
      cat <<EOF
Manage User Defaults
Edit User Defaults
Edit User Keybinds
Edit User ENV variables
Edit User Startup Apps (overlay)
Edit User Window Rules (overlay)
Edit User Layer Rules (overlay)
Edit User Settings
Edit User Decorations
Edit User Animations
Edit User Laptop Settings
Edit User Monitor config
Select Hyprview Layout
EOF
    )
    ;;
  "[[ System Settings ]]")
    options=$(
      cat <<EOF
Edit System Default Keybinds
Edit System Default Startup Apps
Edit System Default Window Rules
Edit System Default Layer Rules
Edit System Default Settings
EOF
    )
    ;;
  "[[ Toggle Options ]]")
    local weather_label
    weather_label="$(get_weather_units_label)"
    local wobble_label
    wobble_label="$(get_wobble_label)"
    options=$(
      cat <<EOF
Toggle Waybar Weather units [Current: $weather_label]
Toggle Waybar Clock (12H/24H)
Toggle Game Mode
Toggle Window Wobble [Current: $wobble_label]
EOF
    )
    ;;
  "[[ Misc ]]")
    options=$(
      cat <<EOF
Change Starship Prompt
Set SDDM Wallpaper
Wallpaper Carousel
Choose Kitty Terminal Theme
Choose Ghostty Terminal Theme
Choose Witty Terminal Theme
Choose Foot Terminal Theme
Choose Superfile Theme
Choose Wlogout Theme
Choose Wlogout Wallpaper
Arrange Monitors (nwg-displays)
GTK Settings (nwg-look)
QT Apps Settings (qt6ct)
QT Apps Settings (qt5ct)
Set Hyprlock Wallpaper
Choose Hyprland Animations
Choose Monitor Profiles
Choose Rofi Themes
Search for Keybinds
Choose Palette Source
Waybar Font & Scaling Settings
Rainbow Borders Mode
EOF
    )
    ;;
  *)
    return
    ;;
  esac

  local sub_choice=""
  "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/RofiFocusedWallpaperLink.sh" >/dev/null 2>&1 || true
  sub_choice=$(
    {
      printf "%s\n" "$options"
      printf "\n"
      printf "[ SUPER+SHIFT+E to return to main menu ]\n"
    } | rofi -i -dmenu -config "$rofi_theme" \
      -mesg "$category" \
      -theme-str 'listview { lines: 8; }'
  )
  [[ -z "$sub_choice" ]] && return
  [[ "$sub_choice" == "[ SUPER+SHIFT+E to return to main menu ]" ]] && return
  handle_choice "$sub_choice" "$quick_settings_monitor"
}

show_main_menu() {
  local weather_label
  weather_label="$(get_weather_units_label)"
  local wobble_label
  wobble_label="$(get_wobble_label)"
  printf '%s\n' "[ Settings ]"
  printf '%b\n' "[[ User Settings ]]\x00meta\x1fManage User Defaults Edit User Defaults Edit User Keybinds Edit User ENV variables Edit User Startup Apps overlay Edit User Window Rules overlay Edit User Layer Rules overlay Edit User Settings Edit User Decorations Edit User Animations Edit User Laptop Settings Edit User Monitor config Select Hyprview Layout"
  printf '%b\n' "[[ System Settings ]]\x00meta\x1fEdit System Default Keybinds Edit System Default Startup Apps Edit System Default Window Rules Edit System Default Layer Rules Edit System Default Settings"
  printf '%b\n' "[[ Toggle Options ]]\x00meta\x1fToggle Waybar Weather units C F Toggle Waybar Clock 12H 24H Toggle Game Mode Toggle Window Wobble On Off"
  printf '%b\n' "[[ Misc ]]\x00meta\x1fChange Starship Prompt Set SDDM Wallpaper Wallpaper Carousel Choose Kitty Terminal Theme Choose Ghostty Terminal Theme Choose Witty Terminal Theme Choose Foot Terminal Theme Choose Superfile Theme Choose Wlogout Theme Choose Wlogout Wallpaper Arrange Monitors nwg-displays GTK Settings nwg-look QT Apps Settings qt6ct QT Apps Settings qt5ct Set Hyprlock Wallpaper Choose Hyprland Animations Choose Monitor Profiles Choose Rofi Themes Search for Keybinds Choose Palette Source Waybar Font Settings Rainbow Borders Mode"
  printf '%s\n' "[ Quick Links]"
  printf '%s\n' "Manage User Defaults"
  printf '%s\n' "Set User Keybinds"
  printf '%s\n' "Set User Decorations"
  printf '%s\n' "Set Hyprlock paper"
  printf '%s\n' "Set User ENV variables"
  printf '%s\n' "Edit User Defaults"
  printf '%s\n' "Edit User Keybinds"
  printf '%s\n' "Edit User ENV variables"
  printf '%s\n' "Edit User Startup Apps (overlay)"
  printf '%s\n' "Edit User Window Rules (overlay)"
  printf '%s\n' "Edit User Layer Rules (overlay)"
  printf '%s\n' "Edit User Settings"
  printf '%s\n' "Edit User Decorations"
  printf '%s\n' "Edit User Animations"
  printf '%s\n' "Edit User Laptop Settings"
  printf '%s\n' "Edit User Monitor config"
  printf '%s\n' "Select Hyprview Layout"
  printf '%s\n' "Edit System Default Keybinds"
  printf '%s\n' "Edit System Default Startup Apps"
  printf '%s\n' "Edit System Default Window Rules"
  printf '%s\n' "Edit System Default Layer Rules"
  printf '%s\n' "Edit System Default Settings"
  printf '%s\n' "Toggle Waybar Weather units [Current: $weather_label]"
  printf '%s\n' "Toggle Waybar Clock (12H/24H)"
  printf '%s\n' "Toggle Game Mode"
  printf '%s\n' "Toggle Window Wobble [Current: $wobble_label]"
  printf '%s\n' "Change Starship Prompt"
  printf '%s\n' "Set SDDM Wallpaper"
  printf '%s\n' "Wallpaper Carousel"
  printf '%s\n' "Choose Kitty Terminal Theme"
  printf '%s\n' "Choose Ghostty Terminal Theme"
  printf '%s\n' "Choose Witty Terminal Theme"
  printf '%s\n' "Choose Foot Terminal Theme"
  printf '%s\n' "Choose Superfile Theme"
  printf '%s\n' "Choose Wlogout Theme"
  printf '%s\n' "Choose Wlogout Wallpaper"
  printf '%s\n' "Arrange Monitors (nwg-displays)"
  printf '%s\n' "GTK Settings (nwg-look)"
  printf '%s\n' "QT Apps Settings (qt6ct)"
  printf '%s\n' "QT Apps Settings (qt5ct)"
  printf '%s\n' "Set Hyprlock Wallpaper"
  printf '%s\n' "Choose Hyprland Animations"
  printf '%s\n' "Choose Monitor Profiles"
  printf '%s\n' "Choose Rofi Themes"
  printf '%s\n' "Search for Keybinds"
  printf '%s\n' "Choose Palette Source"
  printf '%s\n' "Waybar Font & Scaling Settings"
  printf '%s\n' "Rainbow Borders Mode"
}

main() {
  local quick_settings_monitor choice
  quick_settings_monitor="$(get_context_monitor_name)"
  "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/RofiFocusedWallpaperLink.sh" >/dev/null 2>&1 || true

  choice=$(
    show_main_menu | rofi -i -dmenu -config "$rofi_theme" \
      -mesg "Left: Categories • Right: Quick Links" \
      -theme-str 'listview { columns: 2; lines: 5; }'
  )

  case "$choice" in
  "[[ User Settings ]]" | "[[ System Settings ]]" | "[[ Toggle Options ]]" | "[[ Misc ]]")
    show_category_menu "$choice" "$quick_settings_monitor"
    ;;
  "[ Settings ]" | "[[ Quick Links]]")
    return
    ;;
  "Set User Keybinds" | "Set User Decorations" | "Set Hyprlock paper" | "Set User ENV variables")
    handle_choice "$choice" "$quick_settings_monitor"
    ;;
  *)
    handle_choice "$choice" "$quick_settings_monitor"
    ;;
  esac
}

# Check if rofi is already running
if pidof rofi >/dev/null; then
  pkill rofi
fi

# Direct entry point for the Rainbow Borders mode menu (SUPER SHIFT B), so the
# menu is one keypress away instead of main menu -> [[ Misc ]]. It calls the
# same rainbow_borders_menu the main menu reaches, so the mode marker and the
# apply path cannot drift between the two entry points.
if [[ "${1:-}" == "--rainbow-borders" ]]; then
  rainbow_borders_menu
  exit 0
fi

main
