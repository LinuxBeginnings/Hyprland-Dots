#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Witty theme selector

witty_config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/witty"
primary_config="${witty_config_dir}/config.witty"
legacy_config="${witty_config_dir}/config"
config_file="$primary_config"
iDIR="${XDG_CONFIG_HOME:-$HOME/.config}/swaync/images"
rofi_theme_primary="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config-ghostty-theme.rasi"
rofi_theme_fallback="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config-edit.rasi"
wallust_theme_name="01-Wallust.conf"
wallust_palette="${witty_config_dir}/themes/${wallust_theme_name}"
wallust_option_label="Set by wallpaper"
default_option_label="Default - no color"
MARKER="👉"
wallust_refresh_script="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/WallustSwww.sh"

# Signals the terminal, never a CLI invocation of it.
# shellcheck source=/dev/null
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/TerminalSignal.sh"

notify_user() {
  local icon="$1"
  local title="$2"
  local body="$3"
  if [[ -n "$icon" && -f "$icon" ]]; then
    notify-send -u low -i "$icon" "$title" "$body"
  else
    notify-send -u low "$title" "$body"
  fi
  return 0
}

refresh_wallpaper_theme() {
  if [[ -x "$wallust_refresh_script" ]]; then
    "$wallust_refresh_script" >/dev/null 2>&1 || true
    return
  fi
  if [[ -s "$wallust_palette" ]]; then
    signal_terminal_app witty SIGUSR2 >/dev/null 2>&1 || true
  fi
}

select_config_file() {
  if [[ -f "$primary_config" && -r "$primary_config" ]]; then
    config_file="$primary_config"
    return 0
  fi
  if [[ -f "$legacy_config" && -r "$legacy_config" ]]; then
    config_file="$legacy_config"
    return 0
  fi
  return 1
}

if ! select_config_file; then
  notify_user "$iDIR/error.png" "Witty Theme" "Config not found: $primary_config"
  exit 1
fi

rofi_config_args=()
if [[ -f "$rofi_theme_primary" ]]; then
  rofi_config_args=(-config "$rofi_theme_primary")
elif [[ -f "$rofi_theme_fallback" ]]; then
  rofi_config_args=(-config "$rofi_theme_fallback")
fi

current_theme=$(
  awk -F'=' '/^[[:space:]]*theme[[:space:]]*=/ {
    val=$2
    sub(/^[[:space:]]+/, "", val)
    sub(/[[:space:]]+$/, "", val)
    gsub(/^"|"$/, "", val)
    print val
    exit
  }' "$config_file"
)

collect_themes() {
  local -a themes=()
  local line dir entry

  if command -v witty >/dev/null 2>&1; then
    while IFS= read -r line; do
      line="${line% (resources)}"
      line="${line% (custom)}"
      [[ -z "$line" || "$line" == "$wallust_theme_name" ]] && continue
      themes+=("$line")
    done < <(witty +list-themes 2>/dev/null || true)
  fi

  if ((${#themes[@]} == 0)); then
    for dir in "${witty_config_dir}/themes" "/usr/share/witty/themes"; do
      [[ -d "$dir" ]] || continue
      for entry in "$dir"/*; do
        [[ -f "$entry" ]] || continue
        line="$(basename "$entry")"
        [[ "$line" == "$wallust_theme_name" ]] && continue
        themes+=("$line")
      done
    done
  fi

  if ((${#themes[@]} > 0)); then
    printf '%s\n' "${themes[@]}" | LC_ALL=C sort -u
  fi
}

mapfile -t available_theme_names < <(collect_themes)

menu_entries=()
current_label="$default_option_label"
current_selection_index=0

if [[ -z "$current_theme" ]]; then
  menu_entries+=("$MARKER $default_option_label")
  current_label="$default_option_label"
  current_selection_index=0
else
  menu_entries+=("$default_option_label")
fi

if [[ "$current_theme" == "$wallust_theme_name" ]]; then
  menu_entries+=("$MARKER $wallust_option_label")
  current_label="$wallust_option_label"
  current_selection_index=1
else
  menu_entries+=("$wallust_option_label")
fi

for theme_name in "${available_theme_names[@]}"; do
  if [[ "$current_theme" == "$theme_name" ]]; then
    menu_entries+=("$MARKER $theme_name")
    current_label="$theme_name"
    current_selection_index=$((${#menu_entries[@]} - 1))
  else
    menu_entries+=("$theme_name")
  fi
done

choice=$(
  printf '%s\n' "${menu_entries[@]}" |
    rofi -i -dmenu -p "Witty Theme" "${rofi_config_args[@]}" \
      -mesg "Current: $current_label | Select a theme to apply" \
      -selected-row "$current_selection_index"
)

[[ -z "$choice" ]] && exit 0

selected_theme="${choice#"$MARKER "}"

format_theme_value() {
  if [[ "$1" =~ [[:space:]] ]]; then
    printf "\"%s\"" "$1"
  else
    printf "%s" "$1"
  fi
}

update_theme_line() {
  local target_value="$1"
  local formatted=""
  local tmp_file

  if [[ -n "$target_value" ]]; then
    formatted=$(format_theme_value "$target_value")
  fi

  tmp_file=$(mktemp)
  awk -v formatted="$formatted" '
  {
    if ($0 ~ /^[[:space:]]*theme[[:space:]]*=/) {
      if (!replaced && formatted != "") {
        print "theme = " formatted
        replaced=1
      } else {
        line=$0
        sub(/^[[:space:]]*theme[[:space:]]*=/, "#theme =", line)
        print line
      }
      next
    }
    print $0
  }
  END {
    if (!replaced && formatted != "") {
      print "theme = " formatted
    }
  }
  ' "$config_file" >"$tmp_file"

  if ! mv "$tmp_file" "$config_file"; then
    rm -f "$tmp_file"
    notify_user "$iDIR/error.png" "Witty Theme" "Failed to update $config_file"
    exit 1
  fi
}

if [[ "$selected_theme" == "$default_option_label" ]]; then
  [[ -z "$current_theme" ]] && exit 0
  update_theme_line ""
  signal_terminal_app witty SIGUSR2 >/dev/null 2>&1 || true
  notify_user "$iDIR/ja.png" "Witty Theme Applied" "$default_option_label"
  exit 0
fi

if [[ "$selected_theme" == "$wallust_option_label" ]]; then
  [[ "$current_theme" == "$wallust_theme_name" ]] && exit 0
  update_theme_line "$wallust_theme_name"
  refresh_wallpaper_theme
  notify_user "$iDIR/ja.png" "Witty Theme Applied" "$wallust_option_label"
  exit 0
fi

if [[ "$selected_theme" == "$current_theme" ]]; then
  exit 0
fi

update_theme_line "$selected_theme"
signal_terminal_app witty SIGUSR2 >/dev/null 2>&1 || true
notify_user "$iDIR/ja.png" "Witty Theme Applied" "$selected_theme"

exit 0
