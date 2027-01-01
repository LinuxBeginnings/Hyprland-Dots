#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Superfile (spf) Theme Selector

superfile_dir="${KOOLDOTS_SUPERFILE_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/superfile}"
superfile_themes_dir="$superfile_dir/theme"
superfile_config="$superfile_dir/config.toml"
repo_superfile_config="${BASH_SOURCE[0]%/*}/../../superfile/config.toml"
iDIR="${XDG_CONFIG_HOME:-$HOME/.config}/swaync/images"
rofi_theme_for_this_script="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config-superfile-theme.rasi"
if [ ! -f "$rofi_theme_for_this_script" ] && [ -f "${BASH_SOURCE[0]%/*}/../rofi/config-superfile-theme.rasi" ]; then
  rofi_theme_for_this_script="${BASH_SOURCE[0]%/*}/../rofi/config-superfile-theme.rasi"
fi
wallust_refresh_script="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/WallustSwww.sh"
debug_log="${XDG_CACHE_HOME:-$HOME/.cache}/kooldots-superfile-themes.log"
wallust_option_label="Set by wallpaper"
MARKER="👉"

BUILTIN_SUPERFILE_THEMES=(
  "0x96f"
  "ayu-dark"
  "blood"
  "catppuccin-frappe"
  "catppuccin-latte"
  "catppuccin-macchiato"
  "catppuccin-mocha"
  "dracula"
  "everforest-dark-hard"
  "everforest-dark-medium"
  "gruvbox"
  "gruvbox-dark-hard"
  "hacks"
  "kaolin"
  "monokai"
  "nord"
  "onedark"
  "poimandres"
  "rose-pine"
  "rose-pine-dawn"
  "rose-pine-moon"
  "sugarplum"
  "tokyonight"
)

notify_user() {
  local icon="$1"
  local title="$2"
  local body="$3"
  if [ -n "$icon" ] && [ -f "$icon" ]; then
    notify-send -u low -i "$icon" "$title" "$body"
  else
    notify-send -u low "$title" "$body"
  fi
}

log_debug() {
  mkdir -p "$(dirname "$debug_log")" 2>/dev/null || true
  printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$debug_log" 2>/dev/null || true
}

ensure_superfile_config() {
  mkdir -p "$superfile_themes_dir" 2>/dev/null || true
  if [ -f "$superfile_config" ] && [ -r "$superfile_config" ]; then
    return 0
  fi
  if [ -f "$repo_superfile_config" ]; then
    cp -f "$repo_superfile_config" "$superfile_config" 2>/dev/null || true
  else
    printf 'theme = "wallust"\n' >"$superfile_config" 2>/dev/null || true
  fi
}

collect_superfile_themes() {
  local -a themes=()
  local file name

  if [ -n "${FAKE_SUPERFILE_THEMES:-}" ]; then
    while IFS= read -r name; do
      name="${name%.toml}"
      [ -z "$name" ] || [ "$name" = "wallust" ] && continue
      themes+=("$name")
    done <<<"$FAKE_SUPERFILE_THEMES"
  else
    if [ -d "$superfile_themes_dir" ]; then
      for file in "$superfile_themes_dir"/*.toml; do
        [ -f "$file" ] || continue
        name="$(basename "$file" .toml)"
        [ "$name" = "wallust" ] && continue
        themes+=("$name")
      done
    fi
    if [ "${#themes[@]}" -eq 0 ]; then
      themes+=("${BUILTIN_SUPERFILE_THEMES[@]}")
    fi
  fi

  if [ "${#themes[@]}" -gt 0 ]; then
    printf '%s\n' "${themes[@]}" | LC_ALL=C sort -u
  fi
}

read_active_theme() {
  local raw=""
  if [ -f "$superfile_config" ]; then
    raw=$(
      awk -F'=' '/^[[:space:]]*theme[[:space:]]*=/ {
        val=$2
        sub(/#.*$/, "", val)
        sub(/^[[:space:]]+/, "", val)
        sub(/[[:space:]]+$/, "", val)
        gsub(/^["'\'']|["'\'']$/, "", val)
        print val
        exit
      }' "$superfile_config"
    )
  fi
  if [ -z "$raw" ] || [ "$raw" = "wallust" ]; then
    printf '%s' "$wallust_option_label"
  else
    printf '%s' "$raw"
  fi
}

resolve_theme_selection() {
  local rofi_output="$1"
  local idx

  rofi_output="${rofi_output//$'\r'/}"
  rofi_output="${rofi_output//$'\n'/}"
  rofi_output="${rofi_output#"$MARKER "}"

  if [[ "$rofi_output" =~ ^[0-9]+$ ]] && [ "$rofi_output" -lt "${#available_theme_names[@]}" ]; then
    current_selection_index="$rofi_output"
    theme_to_preview_now="${available_theme_names[$current_selection_index]}"
    return 0
  fi

  for idx in "${!available_theme_names[@]}"; do
    if [[ "${available_theme_names[$idx]}" == "$rofi_output" ]]; then
      current_selection_index="$idx"
      theme_to_preview_now="${available_theme_names[$current_selection_index]}"
      return 0
    fi
  done

  return 1
}

apply_superfile_theme_to_config() {
  local theme_name_to_apply="$1"
  local apply_mode="${2:-preview}"
  if [ -z "$theme_name_to_apply" ]; then
    echo "Error: No theme name provided to apply_superfile_theme_to_config." >&2
    return 1
  fi

  theme_name_to_apply="${theme_name_to_apply#"$MARKER "}"
  local config_theme_val="$theme_name_to_apply"
  if [ "$theme_name_to_apply" = "$wallust_option_label" ] || [ "$theme_name_to_apply" = "wallust" ]; then
    config_theme_val="wallust"
  fi

  ensure_superfile_config
  local temp_cfg
  temp_cfg=$(mktemp)
  if grep -qE '^[[:space:]]*theme[[:space:]]*=' "$superfile_config" 2>/dev/null; then
    sed -E "s|^[[:space:]]*theme[[:space:]]*=.*|theme = \"$config_theme_val\"|" "$superfile_config" >"$temp_cfg"
  else
    {
      printf 'theme = "%s"\n' "$config_theme_val"
      cat "$superfile_config" 2>/dev/null || true
    } >"$temp_cfg"
  fi

  if ! cp "$temp_cfg" "$superfile_config"; then
    rm -f "$temp_cfg"
    notify_user "$iDIR/error.png" "Superfile Theme" "Failed to update $superfile_config"
    return 1
  fi
  rm -f "$temp_cfg"

  if [ "$config_theme_val" = "wallust" ] && [ -x "$wallust_refresh_script" ]; then
    "$wallust_refresh_script" >/dev/null 2>&1 &
    log_debug "wallust_refresh_background_started"
  fi

  if [ "$apply_mode" = "apply" ]; then
    local display_name="$theme_name_to_apply"
    [ "$config_theme_val" = "wallust" ] && display_name="$wallust_option_label"
    notify_user "$iDIR/ja.png" "Superfile Theme Applied" "$display_name (restart spf if open)"
  fi
  return 0
}

ensure_superfile_config
if [ ! -f "$superfile_config" ] || [ ! -r "$superfile_config" ]; then
  notify_user "$iDIR/error.png" "E-R-R-O-R" "Superfile config not found: $superfile_config"
  exit 1
fi

original_superfile_config_backup=$(cat "$superfile_config")

mapfile -t discovered_themes < <(collect_superfile_themes)
available_theme_names=("$wallust_option_label" "${discovered_themes[@]}")

current_active_theme_name="$(read_active_theme)"
if [ "$current_active_theme_name" != "$wallust_option_label" ]; then
  found_active=0
  for name in "${available_theme_names[@]}"; do
    if [ "$name" = "$current_active_theme_name" ]; then
      found_active=1
      break
    fi
  done
  if [ "$found_active" -eq 0 ]; then
    available_theme_names+=("$current_active_theme_name")
  fi
fi

if [[ "${1:-}" == "--list" ]]; then
  printf '%s\n' "${available_theme_names[@]}"
  exit 0
fi

if [[ "${1:-}" == "--current" ]]; then
  printf '%s\n' "$current_active_theme_name"
  exit 0
fi

if [[ "${1:-}" == "--set" && -n "${2:-}" ]]; then
  apply_superfile_theme_to_config "$2" "apply"
  exit $?
fi

if [ ! -f "$rofi_theme_for_this_script" ]; then
  notify_user "$iDIR/error.png" "Rofi Config Missing" "Rofi theme for Superfile selector not found at: $rofi_theme_for_this_script."
  exit 1
fi

current_selection_index=0
if [ -n "$current_active_theme_name" ]; then
  for i in "${!available_theme_names[@]}"; do
    if [[ "${available_theme_names[$i]}" == "$current_active_theme_name" ]]; then
      current_selection_index=$i
      break
    fi
  done
fi
theme_to_preview_now="${available_theme_names[$current_selection_index]}"

while true; do
  rofi_input_list=""
  for i in "${!available_theme_names[@]}"; do
    if [[ "$i" -eq "$current_selection_index" ]]; then
      rofi_input_list+="$MARKER ${available_theme_names[$i]}"$'\n'
    else
      rofi_input_list+="${available_theme_names[$i]}"$'\n'
    fi
  done
  rofi_input_list_trimmed="${rofi_input_list%$'\n'}"

  "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/RofiFocusedWallpaperLink.sh" >/dev/null 2>&1 || true
  chosen_selection_from_rofi=$(printf '%s\n' "$rofi_input_list_trimmed" |
    rofi -dmenu -i \
      -no-custom \
      -format 'i' \
      -p "Superfile Theme" \
      -mesg "Current: ${available_theme_names[$current_selection_index]} | Enter: Select | Ctrl+S (or Alt+1): Apply & Exit | Esc: Cancel" \
      -config "$rofi_theme_for_this_script" \
      -selected-row "$current_selection_index" \
      -kb-custom-1 "Control+s,Control+S,Alt+1")

  rofi_exit_code=$?
  log_debug "rofi_exit=$rofi_exit_code rofi_output='${chosen_selection_from_rofi}' current_index=$current_selection_index current_theme='${available_theme_names[$current_selection_index]}'"

  if [ $rofi_exit_code -eq 0 ]; then
    if resolve_theme_selection "$chosen_selection_from_rofi"; then
      log_debug "resolved_enter index=$current_selection_index theme='${theme_to_preview_now}'"
      if ! apply_superfile_theme_to_config "$theme_to_preview_now" "preview"; then
        printf '%s\n' "$original_superfile_config_backup" >"$superfile_config"
        notify_user "$iDIR/error.png" "Preview Error" "Failed to apply $theme_to_preview_now. Reverted."
        exit 1
      fi
      continue
    fi
  elif [ $rofi_exit_code -eq 1 ]; then
    notify_user "$iDIR/note.png" "Superfile Theme" "Selection cancelled. Reverting to original theme."
    printf '%s\n' "$original_superfile_config_backup" >"$superfile_config"
    break
  elif [ $rofi_exit_code -ge 10 ] && [ $rofi_exit_code -le 28 ]; then
    resolve_theme_selection "$chosen_selection_from_rofi" || true
    log_debug "resolved_custom index=$current_selection_index theme='${theme_to_preview_now}' exit=$rofi_exit_code"
    apply_superfile_theme_to_config "$theme_to_preview_now" "apply"
    break
  else
    notify_user "$iDIR/error.png" "Rofi Error" "Unexpected Rofi exit ($rofi_exit_code). Reverting."
    printf '%s\n' "$original_superfile_config_backup" >"$superfile_config"
    break
  fi
done

exit 0
