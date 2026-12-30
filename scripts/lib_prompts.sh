#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# User interaction helpers extracted from copy.sh. Each helper echoes state or sets
# globals deliberately to minimize side effects.

# Detect keyboard layout via localectl or setxkbmap.
prompt_detect_layout() {
  if command -v localectl >/dev/null 2>&1; then
    local layout
    layout=$(localectl status --no-pager 2>/dev/null | awk -F': ' '/X11 Layout/ {print $2}' | xargs)
    [ -n "$layout" ] && [ "$layout" != "(unset)" ] && { echo "$layout"; return; }
  fi
  if command -v setxkbmap >/dev/null 2>&1; then
    local layout
    layout=$(setxkbmap -query 2>/dev/null | awk '/layout/ {print $2}')
    [ -n "$layout" ] && { echo "$layout"; return; }
  fi
  echo "us"
}

# Detect keyboard variant via localectl or setxkbmap.
prompt_detect_variant() {
  if command -v localectl >/dev/null 2>&1; then
    local variant
    variant=$(localectl status --no-pager 2>/dev/null | awk -F': ' '/X11 Variant/ {print $2}' | xargs)
    [ -n "$variant" ] && [ "$variant" != "(unset)" ] && { echo "$variant"; return; }
  fi
  if command -v setxkbmap >/dev/null 2>&1; then
    local variant
    variant=$(setxkbmap -query 2>/dev/null | awk '/variant/ {print $2}')
    [ -n "$variant" ] && { echo "$variant"; return; }
  fi
  echo ""
}

# Detect keyboard model via localectl or setxkbmap.
prompt_detect_model() {
  if command -v localectl >/dev/null 2>&1; then
    local model
    model=$(localectl status --no-pager 2>/dev/null | awk -F': ' '/X11 Model/ {print $2}' | xargs)
    [ -n "$model" ] && [ "$model" != "(unset)" ] && { echo "$model"; return; }
  fi
  if command -v setxkbmap >/dev/null 2>&1; then
    local model
    model=$(setxkbmap -query 2>/dev/null | awk '/model/ {print $2}')
    [ -n "$model" ] && { echo "$model"; return; }
  fi
  echo ""
}

# Set keyboard layout in the Lua user and system config files.
set_keyboard_layout_configs() {
  local new_kb="$1"
  local new_var="${2:-}"
  local new_mod="${3:-}"
  local log="${4:-/dev/null}"
  local base="${DOTFILES_DIR:-.}"
  local cfg_home="${XDG_CONFIG_HOME:-$HOME/.config}"

  export KOOLDOTS_SELECTED_KB_LAYOUT="$new_kb"
  export KOOLDOTS_SELECTED_KB_VARIANT="$new_var"
  export KOOLDOTS_SELECTED_KB_MODEL="$new_mod"

  # 1. Update active target user_settings.lua only (never inside repository)
  local user_lua_files=()
  if [ -f "$cfg_home/hypr/UserConfigs/user_settings.lua" ]; then
    user_lua_files+=("$cfg_home/hypr/UserConfigs/user_settings.lua")
  fi

  for file in "${user_lua_files[@]}"; do
    if [ -f "$file" ]; then
      if grep -q '^[[:space:]]*input[[:space:]]*=' "$file"; then
        if grep -q '^[[:space:]]*kb_layout[[:space:]]*=' "$file"; then
          sed -i "s/^[[:space:]]*kb_layout[[:space:]]*=.*/    kb_layout = \"$new_kb\",/" "$file"
        else
          sed -i "/^[[:space:]]*input[[:space:]]*=/a\\    kb_layout = \"$new_kb\"," "$file"
        fi
        if grep -q '^[[:space:]]*kb_variant[[:space:]]*=' "$file"; then
          sed -i "s/^[[:space:]]*kb_variant[[:space:]]*=.*/    kb_variant = \"$new_var\",/" "$file"
        else
          sed -i "/^[[:space:]]*kb_layout[[:space:]]*=/a\\    kb_variant = \"$new_var\"," "$file"
        fi
        if grep -q '^[[:space:]]*kb_model[[:space:]]*=' "$file"; then
          sed -i "s/^[[:space:]]*kb_model[[:space:]]*=.*/    kb_model = \"$new_mod\",/" "$file"
        else
          sed -i "/^[[:space:]]*kb_variant[[:space:]]*=/a\\    kb_model = \"$new_mod\"," "$file"
        fi
      else
        cat >>"$file" <<EOF

hl.config({
  input = {
    kb_layout = "$new_kb",
    kb_variant = "$new_var",
    kb_model = "$new_mod",
    kb_options = "",
    kb_rules = "",
    repeat_rate = 50,
    repeat_delay = 300,
    sensitivity = 0,
    numlock_by_default = true,
    left_handed = false,
    follow_mouse = 1,
    float_switch_override_focus = false,
    touchpad = {
      disable_while_typing = true,
      natural_scroll = true,
      clickfinger_behavior = false,
      middle_button_emulation = false,
      tap_to_click = true,
      drag_lock = false,
    },
    touchdevice = {
      enabled = true,
    },
    tablet = {
      transform = 0,
      left_handed = 0,
    },
  },
})
EOF
      fi
      echo "${NOTE} Configured keyboard settings in $file" 2>&1 | tee -a "$log"
    fi
  done

  # 2. Update active target lua/settings.lua only (never inside repository)
  local settings_lua_files=()
  if [ -f "$cfg_home/hypr/lua/settings.lua" ]; then
    settings_lua_files+=("$cfg_home/hypr/lua/settings.lua")
  fi
  for file in "${settings_lua_files[@]}"; do
    if [ -f "$file" ]; then
      sed -i "s/^[[:space:]]*kb_layout[[:space:]]*=.*/    kb_layout = \"$new_kb\",/" "$file"
      sed -i "s/^[[:space:]]*kb_variant[[:space:]]*=.*/    kb_variant = \"$new_var\",/" "$file"
      sed -i "s/^[[:space:]]*kb_model[[:space:]]*=.*/    kb_model = \"$new_mod\",/" "$file"
    fi
  done
}

# Confirm or set keyboard layout, variant, and model; writes to UserConfigs/user_settings.lua and lua/settings.lua.
prompt_keyboard_layout() {
  local layout="${1:-us}"
  local variant="${2:-}"
  local model="${3:-}"
  local log="$4"
  local base="${DOTFILES_DIR:-.}"

  [ "$layout" = "(unset)" ] && layout="us"

  printf "\n${NOTE} Detected keyboard settings:\n"
  printf "  ${INFO} Layout  : ${MAGENTA}%s${RESET}\n" "$layout"
  printf "  ${INFO} Variant : ${MAGENTA}%s${RESET}\n" "${variant:-(none)}"
  printf "  ${INFO} Model   : ${MAGENTA}%s${RESET}\n" "${model:-(none)}"

  while true; do
    echo -n "${CAT} Are these settings correct? [Y/n]: "
    read -r confirm
    confirm=$(echo "$confirm" | tr '[:upper:]' '[:lower:]')
    case "$confirm" in
      y|yes|"")
        set_keyboard_layout_configs "$layout" "$variant" "$model" "$log"
        echo "${NOTE} Keyboard configured: layout='$layout', variant='$variant', model='$model'." 2>&1 | tee -a "$log"
        break
        ;;
      n|no)
        printf "\n%.0s" {1..1}
        print_color $WARNING "\n    █▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀█
            CONFIGURE KEYBOARD
    █▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄█

    !!! IMPORTANT WARNING !!!

Setting an invalid Keyboard Layout can cause Hyprland input issues.
If unsure, use ${YELLOW}us${RESET}.
${SKYBLUE}You can change these anytime in ${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/user_settings.lua${RESET}

${MAGENTA} NOTE:${RESET}
• Multiple layouts can be comma-separated: ${YELLOW}us,gb${RESET} or ${YELLOW}us,de${RESET}
"
        echo -n "${CAT} Enter keyboard layout [${layout}]: "
        read -r new_layout
        [ -n "$new_layout" ] && layout="$new_layout"

        echo -n "${CAT} Enter keyboard variant (optional, leave blank for none) [${variant}]: "
        read -r new_variant
        if [ -n "$new_variant" ]; then
          variant="$new_variant"
        fi

        echo -n "${CAT} Enter keyboard model (optional, leave blank for none) [${model}]: "
        read -r new_model
        if [ -n "$new_model" ]; then
          model="$new_model"
        fi

        set_keyboard_layout_configs "$layout" "$variant" "$model" "$log"
        echo "${OK} Keyboard configured: layout='$layout', variant='$variant', model='$model'." 2>&1 | tee -a "$log"
        break
        ;;
      *)
        echo "${ERROR} Please enter 'y' or 'n'."
        ;;
    esac
  done
}

# Prompt for resolution choice; echoes "< 1440p" or "≥ 1440p".
prompt_resolution_choice() {
  local choice
  while true; do
    echo "${INFO:-[INFO]} Select monitor resolution for scaling:"
    echo "  1) < 1440p   (lower DPI; smaller displays)"
    echo "  2) ≥ 1440p   (default; 1440p/2k/4k)"

    if ! read -r -p "${CAT} Enter the number of your choice (1 or 2): " choice </dev/tty; then
      echo "${ERROR} Unable to read input (tty unavailable)."
      continue
    fi
    echo "${INFO:-[INFO]} You entered: '$choice'"
    case "$choice" in
      1) echo "< 1440p"; return ;;
      2) echo "≥ 1440p"; return ;;
      *) echo "${ERROR} Invalid choice. Please enter 1 for < 1440p or 2 for ≥ 1440p." ;;
    esac
  done
}

# Prompt for the clock format and apply it to the Waybar clocks, the hyprlock
# hour label and - for the 12H answer - SDDM.
#
# The Waybar half is delegated to ToggleWaybarTime.sh, which owns the 12H/24H
# format pairs. Both answers are applied, so the format a fresh copy happens to
# ship cannot decide the outcome. The inline sed block this replaces only ever
# edited for 12H, and its patterns had drifted off the modules files, so the
# 24H answer changed nothing at all.
prompt_clock_format() {
  local log="$1"
  local base="${DOTFILES_DIR:-.}"

  if [ "${EXPRESS_MODE:-0}" -eq 1 ] || [ "${RUN_MODE:-}" = "express" ]; then
    echo "${NOTE:-[NOTE]} Express mode: keeping existing clock format (change anytime via Quick Settings -> Toggle Waybar Clock)." 2>&1 | tee -a "$log"
    return 0
  fi

  if [ "${RUN_MODE:-}" = "upgrade" ]; then
    echo "${NOTE:-[NOTE]} Upgrade mode: keeping existing clock format (change anytime via Quick Settings -> Toggle Waybar Clock)." 2>&1 | tee -a "$log"
    return 0
  fi

  local answer mode
  while true; do
    echo -e "${NOTE} ${SKY_BLUE} By default, KooL's Dots are configured in 24H clock format."
    echo -n "$CAT Do you want 24H or 12H (AM/PM) clock format? [24H]: "
    read -r answer
    answer=$(echo "$answer" | tr '[:upper:]' '[:lower:]')
    case "$answer" in
      "" | 24 | 24h | h24) mode="24h"; break ;;
      12 | 12h | h12 | am | pm | ampm) mode="12h"; break ;;
      *) echo "${ERROR} Please enter 24H or 12H." ;;
    esac
  done

  export KOOLDOTS_SELECTED_CLOCK_FORMAT="$mode"
  apply_waybar_clock_format "$base" "$mode" "$log"
  apply_hyprlock_clock_format "$base" "$mode" "$log"

  if [ "$mode" = "12h" ]; then
    if [ "${EXPRESS_MODE:-0}" -eq 0 ]; then
      apply_sddm_12h_format "/usr/share/sddm/themes/simple-sddm" "$log"
      apply_sddm_12h_format "/usr/share/sddm/themes/simple_sddm_2" "$log"
      apply_sddm_12h_format_sequoia "/usr/share/sddm/themes/sequoia_2" "$log"
    else
      echo "${NOTE:-[NOTE]} Express mode: skipping SDDM 12H edits to avoid sudo prompts." 2>&1 | tee -a "$log"
    fi
  fi

  echo "${OK} ${mode^^} format set on waybar clocks successfully." 2>&1 | tee -a "$log"
}

# Hand the Waybar half to ToggleWaybarTime.sh, the same script the Quick
# Settings entry runs, so the project keeps one 12H/24H format list.
#
# --dir points at the dotfiles tree, which is edited before it is copied, and
# --no-restart because Waybar is not running yet.
apply_waybar_clock_format() {
  local base="$1" mode="$2" log="$3"
  local cfg_home="${XDG_CONFIG_HOME:-$HOME/.config}"
  local toggle="$cfg_home/hypr/scripts/ToggleWaybarTime.sh"
  [ -f "$toggle" ] || toggle="$base/config/hypr/scripts/ToggleWaybarTime.sh"

  if [ ! -f "$toggle" ]; then
    echo "${WARN:-[WARN]} ToggleWaybarTime.sh not found; Waybar clocks left as shipped." 2>&1 | tee -a "$log"
    return 0
  fi

  local target_dirs=()
  if [ -d "$base/config/hypr/waybar" ] && [ ! -d "$base/.git" ] && [ ! -f "$base/copy.sh" ]; then
    target_dirs+=("$base/config/hypr/waybar")
  elif [ -d "$cfg_home/hypr/waybar" ]; then
    target_dirs+=("$cfg_home/hypr/waybar")
  fi

  for wdir in "${target_dirs[@]}"; do
    bash "$toggle" --dir "$wdir" --set "$mode" --no-restart 2>&1 | tee -a "$log" || true
  done
  return 0
}

# Point the hyprlock hour label at the chosen format.
#
# Only the installed target hyprlock files are edited (never repository files).
apply_hyprlock_clock_format() {
  local base="$1" mode="$2" log="$3"
  local cfg_home="${XDG_CONFIG_HOME:-$HOME/.config}"
  local f disc
  local target_hypr="$cfg_home/hypr"

  if [ -d "$base/config/hypr" ] && [ ! -d "$base/.git" ] && [ ! -f "$base/copy.sh" ]; then
    target_hypr="$base/config/hypr"
  fi

  # %H is the 24H hour, %I the 12H one. %S is deliberately not matched: that is
  # the seconds label inside a commented-out block, not the hour.
  if [ "$mode" = "12h" ]; then disc="I"; else disc="H"; fi

  for f in "$target_hypr/hyprlock.conf" \
    "$target_hypr/hyprlock-1080p.conf" \
    "$target_hypr/hyprlock-2k.conf"; do
    [ -f "$f" ] || continue
    # Comment whichever hour line is live, then enable the one we want. Both
    # anchors are state-aware, so this works from either starting point and
    # leaves a line that is already correct alone.
    sed -i -E 's|^([[:space:]]*)(text = cmd\[update:1000\] echo "\$[(]date \+"%[HI])|# \1\2|' "$f"
    sed -i -E "s|^#[[:space:]]*([[:space:]]*text = cmd\[update:1000\] echo \"\\\$[(]date \+\"%${disc})|\1|" "$f"
  done

  echo "${OK} ${mode^^} format set on the hyprlock hour label." 2>&1 | tee -a "$log"
}

apply_sddm_12h_format() {
  local sddm_directory="$1"
  local log="$2"
  if [ -d "$sddm_directory" ]; then
    echo "Editing ${SKY_BLUE}$sddm_directory${RESET} to 12H format" 2>&1 | tee -a "$log"
    if ! sudo -n sed -i 's|^## HourFormat="hh:mm AP"|HourFormat="hh:mm AP"|' "$sddm_directory/theme.conf" 2>&1 | tee -a "$log"; then
      echo "${WARN:-[WARN]} Skipping SDDM 12H edit (sudo password required)." 2>&1 | tee -a "$log"
      return
    fi
    sudo -n sed -i 's|^HourFormat="HH:mm"|## HourFormat="HH:mm"|' "$sddm_directory/theme.conf" 2>&1 | tee -a "$log" || true
  fi
}

apply_sddm_12h_format_sequoia() {
  local sddm_directory="$1"
  local log="$2"
  if [ -d "$sddm_directory" ]; then
    echo "${YELLOW}sddm sequoia_2${RESET} theme exists. Editing to 12H format" 2>&1 | tee -a "$log"
    if ! sudo -n sed -i 's|^clockFormat="HH:mm"|## clockFormat="HH:mm"|' "$sddm_directory/theme.conf" 2>&1 | tee -a "$log"; then
      echo "${WARN:-[WARN]} Skipping sequoia SDDM 12H edit (sudo password required)." 2>&1 | tee -a "$log"
      return
    fi
    if ! grep -q 'clockFormat="hh:mm AP"' "$sddm_directory/theme.conf"; then
      sudo -n sed -i '/^clockFormat=/a clockFormat="hh:mm AP"' "$sddm_directory/theme.conf" 2>&1 | tee -a "$log" || true
    fi
    echo "${OK} 12H format set to SDDM successfully." 2>&1 | tee -a "$log"
  fi
}


# Confirm Hyprlang -> Lua migration during upgrade/express workflows.
# Hyprlang (.conf) is no longer supported; the migration archives the old files.
# Sets MIGRATE_HYPR_TO_LUA=1 (default yes) or 0 when the user declines.
prompt_lua_migration() {
  local log="${1:-/dev/null}"
  local hypr_dir
  hypr_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"

  MIGRATE_HYPR_TO_LUA=1

  # Already on Lua entrypoint: still refresh/migrate overlays after upgrade copy.
  if [ -f "$hypr_dir/hyprland.lua" ]; then
    echo "${NOTE:-[NOTE]} Existing Hyprland Lua config detected; migration will refresh Lua overlays after upgrade." 2>&1 | tee -a "$log"
    export MIGRATE_HYPR_TO_LUA
    return 0
  fi

  printf "\n%.0s" {1..1}
  echo "${WARNING:-[WARN]} Hyprlang (.conf) is no longer supported.${RESET:-}"
  echo "${NOTE:-[NOTE]} This upgrade migrates your Hyprlang (.conf) configuration to LUA (.lua)."
  echo "${NOTE:-[NOTE]} A backup is made first; the old .conf files move to LegacyConfigs/."
  while true; do
    if ! read -r -p "${CAT:-[ACTION]} Configuration will be migrated to LUA. Continue? (Y/n): " lua_migrate_choice </dev/tty; then
      echo "${WARN:-[WARN]} Unable to read input; defaulting to migrate to LUA." 2>&1 | tee -a "$log"
      break
    fi
    case "$lua_migrate_choice" in
    [Yy] | [Yy][Ee][Ss] | "")
      MIGRATE_HYPR_TO_LUA=1
      echo "${INFO:-[INFO]} LUA migration approved for this upgrade." 2>&1 | tee -a "$log"
      break
      ;;
    [Nn] | [Nn][Oo])
      MIGRATE_HYPR_TO_LUA=0
      echo "${WARN:-[WARN]} Skipping LUA migration; the Hyprlang (.conf) config is not loaded." 2>&1 | tee -a "$log"
      echo "${NOTE:-[NOTE]} You can migrate later with: scripts/migrate-hypr-to-lua.sh" 2>&1 | tee -a "$log"
      break
      ;;
    *)
      echo "${WARN:-[WARN]} Please answer Y or n."
      ;;
    esac
  done

  export MIGRATE_HYPR_TO_LUA
}

# Express upgrade confirmation; may set EXPRESS_MODE=1.
prompt_express_upgrade() {
  local express_supported="$1"
  local log="$2"
  if [ "$EXPRESS_MODE" -eq 1 ] && [ "$express_supported" -eq 0 ]; then
    echo "${NOTE} Express mode requires installed dotfiles v${MIN_EXPRESS_VERSION} or newer. Continuing with standard upgrade prompts." 2>&1 | tee -a "$log"
    EXPRESS_MODE=0
    return
  fi
  if [ "$UPGRADE_MODE" -eq 1 ] && [ "$EXPRESS_MODE" -eq 0 ]; then
    if [ "$express_supported" -eq 0 ]; then
      echo "${NOTE} Express mode requires installed dotfiles v${MIN_EXPRESS_VERSION} or newer. Continuing with standard upgrade prompts." 2>&1 | tee -a "$log"
    else
      while true; do
        echo "${NOTE} Express mode skips config restore prompts, SDDM/background questions, and trims old backups."
        if ! read -r -p "${CAT} Do you want to continue with EXPRESS upgrade mode? (y/N): " express_choice </dev/tty; then
          echo "${ERROR} Unable to read input for express choice; defaulting to standard prompts." 2>&1 | tee -a "$log"
          break
        fi
        case "$express_choice" in
          [Yy])
            EXPRESS_MODE=1
            echo "${INFO} Express mode enabled for this upgrade." 2>&1 | tee -a "$log"
            break
            ;;
          [Nn] | "")
            echo "${NOTE} Continuing with standard upgrade prompts." 2>&1 | tee -a "$log"
            break
            ;;
          *)
            echo "${WARN} Please answer y or n."
            ;;
        esac
      done
    fi
  fi
}

# Optional: run the layout tracker as a user service from login, instead of
# from the first per-window toggle. Off unless asked for, because it makes every
# window keep its own layout, including after the global ALT + SHIFT switch.
# Adapted from tak0-layout, the original project:
# https://github.com/tak0dan/QoL-Script-For-Hyprland-By-Tak00/tree/main/layout-tracker
prompt_layout_tracker() {
  local log="$1"
  local unit="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/tak0-layout-tracker.service"
  local choice=""

  command -v systemctl >/dev/null 2>&1 || return 0
  command -v python3 >/dev/null 2>&1 || return 0
  [ -f "$unit" ] || return 0

  if [ "${LAYOUT_TRACKER:-0}" -eq 1 ]; then
    choice="y"
  elif [ "${EXPRESS_MODE:-0}" -eq 1 ] || [ "${RUN_MODE:-}" = "upgrade" ]; then
    echo "${NOTE:-[NOTE]} Keeping the layout tracker service as it is (pass --layout-tracker to enable it)." 2>&1 | tee -a "$log"
    return 0
  else
    while true; do
      echo "${NOTE:-[NOTE]} The layout tracker keeps a keyboard layout per window and opens new windows in the layout you use most in that app."
      if ! read -r -p "${CAT:-[ACTION]} Run it as a service from login? (y/N): " choice; then
        choice="n"
        break
      fi
      case "$choice" in
        [Yy] | [Nn] | "") break ;;
        *) echo "${WARN:-[WARN]} Please answer y or n." ;;
      esac
    done
  fi

  case "$choice" in
    [Yy])
      pkill -f "Tak0-Layout-Tracker\.py daemon" 2>/dev/null || true
      pkill -f "Tak0-Per-Window-Switch\.sh.*--listener" 2>/dev/null || true
      systemctl --user daemon-reload 2>&1 | tee -a "$log" || true
      if systemctl --user enable --now tak0-layout-tracker.service 2>&1 | tee -a "$log"; then
        echo "${OK:-[OK]} Layout tracker service enabled." 2>&1 | tee -a "$log"
      else
        echo "${WARN:-[WARN]} Could not enable the layout tracker service; it still starts on the first per-window toggle." 2>&1 | tee -a "$log"
      fi
      ;;
    *)
      echo "${NOTE:-[NOTE]} Skipping the layout tracker service. It still starts on the first per-window toggle." 2>&1 | tee -a "$log"
      ;;
  esac
}

# Screen auto-rotation (AutoRotate.py + autorotate.service). Opt-in: enabled without asking on a Lenovo Yoga, otherwise asked (default: No).
# --autorotate / --no-autorotate (AUTOROTATE=1 / AUTOROTATE=0) answer it up front; upgrades keep whatever is set.
prompt_autorotate() {
  local log="$1"
  local cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
  local unit="$cfg/systemd/user/autorotate.service"
  local script="$cfg/hypr/scripts/AutoRotate.py"
  local choice=""

  command -v systemctl >/dev/null 2>&1 || return 0
  command -v python3 >/dev/null 2>&1 || return 0
  [ -f "$unit" ] && [ -f "$script" ] || return 0

  if [ "${AUTOROTATE:-}" = "1" ]; then
    choice="y"
  elif [ "${AUTOROTATE:-}" = "0" ]; then
    choice="n"
  elif [ "${EXPRESS_MODE:-0}" -eq 1 ] || [ "${RUN_MODE:-}" = "upgrade" ]; then
    echo "${NOTE:-[NOTE]} Keeping the auto-rotation setting as it is (pass --autorotate to enable it)." 2>&1 | tee -a "$log"
    return 0
  elif python3 "$script" is-yoga 2>/dev/null; then
    echo "${NOTE:-[NOTE]} Lenovo Yoga detected: auto-rotation turns the screen, touch and pen with the device in tablet mode."
    while true; do
      # Yes is the default here (Y/n), but it is still an answer: a wrong DMI
      # match no longer switches a service on without the user seeing it.
      if ! read -r -p "${CAT:-[ACTION]} Enable it? (Y/n): " choice; then
        choice="y"
        break
      fi
      case "$choice" in
        [Yy] | "") choice="y"; break ;;
        [Nn]) choice="n"; break ;;
        *) echo "${WARN:-[WARN]} Please answer y or n." ;;
      esac
    done
  else
    while true; do
      echo "${NOTE:-[NOTE]} Auto-rotation turns the screen, touch and pen with the device (convertibles and tablets)."
      if ! read -r -p "${CAT:-[ACTION]} Enable it? (y/N): " choice; then
        choice="n"
        break
      fi
      case "$choice" in
        [Yy] | [Nn] | "") break ;;
        *) echo "${WARN:-[WARN]} Please answer y or n." ;;
      esac
    done
  fi

  case "$choice" in
    [Yy])
      python3 "$script" enable 2>&1 | tee -a "$log" || true
      systemctl --user daemon-reload 2>&1 | tee -a "$log" || true
      if systemctl --user enable --now autorotate.service 2>&1 | tee -a "$log"; then
        echo "${OK:-[OK]} Auto-rotation enabled (AutoRotate.py toggle freezes and resumes it)." 2>&1 | tee -a "$log"
      else
        echo "${WARN:-[WARN]} Could not enable the auto-rotation service." 2>&1 | tee -a "$log"
      fi
      ;;
    *)
      # --no-autorotate is explicit, so on an upgrade it takes effect instead of
      # leaving a service that an earlier install enabled.
      if [ "${AUTOROTATE:-}" = "0" ] && { [ "${RUN_MODE:-}" = "upgrade" ] || [ "${EXPRESS_MODE:-0}" -eq 1 ]; }; then
        python3 "$script" disable 2>&1 | tee -a "$log" || true
        systemctl --user disable --now autorotate.service 2>&1 | tee -a "$log" || true
        echo "${NOTE:-[NOTE]} Auto-rotation disabled." 2>&1 | tee -a "$log"
      else
        echo "${NOTE:-[NOTE]} Skipping auto-rotation." 2>&1 | tee -a "$log"
      fi
      ;;
  esac
}
