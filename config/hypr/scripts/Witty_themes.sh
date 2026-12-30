#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Witty theme selector

user_witty_config="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/witty.conf"
if [ -n "${KOOLDOTS_USER_CONFIGS:-}" ] && [ -f "$KOOLDOTS_USER_CONFIGS/witty.conf" ]; then
  user_witty_config="$KOOLDOTS_USER_CONFIGS/witty.conf"
fi
fallback_witty_config="${XDG_CONFIG_HOME:-$HOME/.config}/witty/config.witty"
legacy_witty_config="${XDG_CONFIG_HOME:-$HOME/.config}/witty/config"
config_file="$user_witty_config"
iDIR="${XDG_CONFIG_HOME:-$HOME/.config}/swaync/images"
rofi_theme_primary="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config-witty-theme.rasi"
rofi_theme_fallback="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config-edit.rasi"
wallust_include_path="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/witty-themes/01-Wallust.conf"
wallust_option_label="Set by wallpaper"
default_option_label="Default - no color"
MARKER="👉"
wallust_refresh_script="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/WallustSwww.sh"

# Signals the terminal, never a CLI invocation of it.
# shellcheck source=/dev/null
if [ -f "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/TerminalSignal.sh" ]; then
  . "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/TerminalSignal.sh"
elif [ -f "${BASH_SOURCE[0]%/*}/TerminalSignal.sh" ]; then
  . "${BASH_SOURCE[0]%/*}/TerminalSignal.sh"
fi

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
  if [[ -s "$wallust_include_path" ]]; then
    signal_terminal_app witty SIGUSR2 >/dev/null 2>&1 || true
  fi
}

ensure_managed_witty_config() {
  if [[ -f "$user_witty_config" && -r "$user_witty_config" ]]; then
    config_file="$user_witty_config"
    return 0
  fi

  if [[ -r "$fallback_witty_config" ]]; then
    mkdir -p "$(dirname "$user_witty_config")" 2>/dev/null || true
    cp -f "$fallback_witty_config" "$user_witty_config" 2>/dev/null || true
    if [[ -f "$user_witty_config" && -r "$user_witty_config" ]]; then
      config_file="$user_witty_config"
      return 0
    fi
  elif [[ -r "$legacy_witty_config" ]]; then
    mkdir -p "$(dirname "$user_witty_config")" 2>/dev/null || true
    cp -f "$legacy_witty_config" "$user_witty_config" 2>/dev/null || true
    if [[ -f "$user_witty_config" && -r "$user_witty_config" ]]; then
      config_file="$user_witty_config"
      return 0
    fi
  elif [[ -f "${BASH_SOURCE[0]%/*}/../UserConfigs/witty.conf" ]]; then
    config_file="${BASH_SOURCE[0]%/*}/../UserConfigs/witty.conf"
    return 0
  fi

  mkdir -p "$(dirname "$user_witty_config")" 2>/dev/null || true
  touch "$user_witty_config" 2>/dev/null || true
  if [[ -f "$user_witty_config" && -r "$user_witty_config" ]]; then
    config_file="$user_witty_config"
    return 0
  fi

  config_file="$fallback_witty_config"
}

sync_runtime_witty_config() {
  mkdir -p "$(dirname "$fallback_witty_config")" 2>/dev/null || return 1
  if ! grep -qF "config-file = $user_witty_config" "$fallback_witty_config" 2>/dev/null && \
     ! grep -qF "config-file = ~/.config/hypr/UserConfigs/witty.conf" "$fallback_witty_config" 2>/dev/null; then
    printf '# /* ---- https://github.com/LinuxBeginnings ---- */\nconfig-file = %s\n' "$user_witty_config" >"$fallback_witty_config" 2>/dev/null || return 1
  fi
  return 0
}

ensure_managed_witty_config
if [[ ! -f "$config_file" || ! -r "$config_file" ]]; then
  notify_user "$iDIR/error.png" "Witty Theme" "Config not found: $config_file"
  exit 1
fi
sync_runtime_witty_config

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

wallust_enabled=$(
  awk '/^[[:space:]]*config-file[[:space:]]*=/ && $0 !~ /^[[:space:]]*#/ && /[Ww]allust\.conf/ {print "1"; exit}' "$config_file"
)
[[ "$wallust_enabled" != "1" ]] && wallust_enabled="0"

collect_themes() {
  local -a themes=()
  local line dir entry

  if command -v witty >/dev/null 2>&1; then
    while IFS= read -r line; do
      line="${line% (resources)}"
      line="${line% (custom)}"
      [[ -z "$line" || "$line" == "01-Wallust.conf" ]] && continue
      themes+=("$line")
    done < <(witty +list-themes 2>/dev/null || true)
  fi

  if ((${#themes[@]} == 0)); then
    for dir in "${XDG_CONFIG_HOME:-$HOME/.config}/witty/themes" "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/witty-themes" "${BASH_SOURCE[0]%/*}/../UserConfigs/witty-themes" "/usr/share/witty/themes"; do
      [[ -d "$dir" ]] || continue
      for entry in "$dir"/*; do
        [[ -f "$entry" ]] || continue
        line="$(basename "$entry")"
        [[ "$line" == "01-Wallust.conf" ]] && continue
        themes+=("$line")
      done
    done
  fi

  if [[ -f "$config_file" ]]; then
    while IFS= read -r line; do
      [[ -z "$line" || "$line" == "01-Wallust.conf" ]] && continue
      themes+=("$line")
    done < <(
      awk -F'=' '/^[[:space:]]*#[[:space:]]*theme[[:space:]]*=/ {
        val=$2
        sub(/^[[:space:]]+/, "", val)
        sub(/[[:space:]]+$/, "", val)
        gsub(/^"|"$/, "", val)
        if (length(val) > 0) print val
      }' "$config_file"
    )
  fi

  if ((${#themes[@]} > 0)); then
    printf '%s\n' "${themes[@]}" | LC_ALL=C sort -u
  fi
}

mapfile -t available_theme_names < <(collect_themes)

menu_entries=()
current_label="$default_option_label"
current_selection_index=0

if [[ "$wallust_enabled" == "1" ]]; then
  menu_entries+=("$MARKER $wallust_option_label")
  current_label="$wallust_option_label"
  current_selection_index=0
else
  menu_entries+=("$wallust_option_label")
fi

if [[ "$wallust_enabled" != "1" && -z "$current_theme" ]]; then
  menu_entries+=("$MARKER $default_option_label")
  current_label="$default_option_label"
  current_selection_index=1
else
  menu_entries+=("$default_option_label")
fi

for theme_name in "${available_theme_names[@]}"; do
  if [[ "$wallust_enabled" != "1" && "$current_theme" == "$theme_name" ]]; then
    menu_entries+=("$MARKER $theme_name")
    current_label="$theme_name"
    current_selection_index=$((${#menu_entries[@]} - 1))
  else
    menu_entries+=("$theme_name")
  fi
done

format_theme_value() {
  if [[ "$1" =~ [[:space:]] ]]; then
    printf "\"%s\"" "$1"
  else
    printf "%s" "$1"
  fi
}

apply_witty_theme() {
  local selected_theme="$1"
  [[ -z "$selected_theme" ]] && return 0

  if [[ "$selected_theme" == "$wallust_option_label" ]]; then
    [[ "$wallust_enabled" == "1" ]] && return 0

    local tmp_file
    tmp_file=$(mktemp)
    awk -v wallust_include_path="$wallust_include_path" '
    {
      line=$0
      if ($0 ~ /^[[:space:]]*theme[[:space:]]*=/) {
        sub(/^[[:space:]]*theme[[:space:]]*=/, "#theme =", line)
        print line
        next
      }
      if ($0 ~ /^[[:space:]]*#?[[:space:]]*config-file[[:space:]]*=/ && $0 ~ /[Ww]allust\.conf/) {
        print "config-file = " wallust_include_path
        wallust_set=1
        next
      }
      print $0
    }
    END {
      if (!wallust_set) {
        print "config-file = " wallust_include_path
      }
    }
    ' "$config_file" > "$tmp_file"

    if ! mv "$tmp_file" "$config_file"; then
      rm -f "$tmp_file"
      notify_user "$iDIR/error.png" "Witty Theme" "Failed to update $config_file"
      return 1
    fi
    sync_runtime_witty_config
    refresh_wallpaper_theme
    notify_user "$iDIR/ja.png" "Witty Theme Applied" "$wallust_option_label"
    return 0
  fi

  if [[ "$selected_theme" == "$default_option_label" ]]; then
    if [[ "$wallust_enabled" != "1" && -z "$current_theme" ]]; then
      return 0
    fi

    local tmp_file
    tmp_file=$(mktemp)
    awk -v wallust_include_path="$wallust_include_path" '
    {
      line=$0
      if ($0 ~ /^[[:space:]]*theme[[:space:]]*=/) {
        sub(/^[[:space:]]*theme[[:space:]]*=/, "#theme =", line)
        print line
        next
      }
      if ($0 ~ /^[[:space:]]*#?[[:space:]]*config-file[[:space:]]*=/ && $0 ~ /[Ww]allust\.conf/) {
        print "#config-file = " wallust_include_path
        wallust_seen=1
        next
      }
      print $0
    }
    END {
      if (!wallust_seen) {
        print "#config-file = " wallust_include_path
      }
    }
    ' "$config_file" > "$tmp_file"

    if ! mv "$tmp_file" "$config_file"; then
      rm -f "$tmp_file"
      notify_user "$iDIR/error.png" "Witty Theme" "Failed to update $config_file"
      return 1
    fi
    sync_runtime_witty_config
    signal_terminal_app witty SIGUSR2 >/dev/null 2>&1 || true
    notify_user "$iDIR/ja.png" "Witty Theme Applied" "$default_option_label"
    return 0
  fi

  if [[ "$wallust_enabled" != "1" && -n "$current_theme" && "$selected_theme" == "$current_theme" ]]; then
    return 0
  fi

  local selected_formatted tmp_file
  selected_formatted=$(format_theme_value "$selected_theme")

  tmp_file=$(mktemp)
  awk -v selected="$selected_theme" -v selected_formatted="$selected_formatted" -v wallust_include_path="$wallust_include_path" '
  function trim(s) { sub(/^[[:space:]]+/, "", s); sub(/[[:space:]]+$/, "", s); return s }
  function strip_quotes(s) { gsub(/^"|"$/, "", s); return s }
  {
    line=$0
    if ($0 ~ /^[[:space:]]*#?[[:space:]]*config-file[[:space:]]*=/ && $0 ~ /[Ww]allust\.conf/) {
      print "#config-file = " wallust_include_path
      wallust_seen=1
      next
    }
    if ($0 ~ /^[[:space:]]*theme[[:space:]]*=/) {
      if (!theme_set) {
        print "theme = " selected_formatted
        theme_set=1
      } else {
        sub(/^[[:space:]]*theme[[:space:]]*=/, "#theme =", line)
        print line
      }
      next
    }
    if ($0 ~ /^[[:space:]]*#[[:space:]]*theme[[:space:]]*=/) {
      val=$0
      sub(/^[[:space:]]*#[[:space:]]*theme[[:space:]]*=[[:space:]]*/, "", val)
      val=trim(val)
      val=strip_quotes(val)
      if (val == selected && !theme_set) {
        print "theme = " selected_formatted
        theme_set=1
        next
      }
    }
    print $0
  }
  END {
    if (!theme_set) {
      print "theme = " selected_formatted
    }
  }
  ' "$config_file" > "$tmp_file"

  if ! mv "$tmp_file" "$config_file"; then
    rm -f "$tmp_file"
    notify_user "$iDIR/error.png" "Witty Theme" "Failed to update $config_file"
    return 1
  fi
  sync_runtime_witty_config
  signal_terminal_app witty SIGUSR2 >/dev/null 2>&1 || true
  notify_user "$iDIR/ja.png" "Witty Theme Applied" "$selected_theme"
  return 0
}

if [[ "${1:-}" == "--list" ]]; then
  for entry in "${menu_entries[@]}"; do
    printf '%s\n' "${entry#"$MARKER "}"
  done
  exit 0
fi

if [[ "${1:-}" == "--current" ]]; then
  printf '%s\n' "$current_label"
  exit 0
fi

if [[ "${1:-}" == "--set" && -n "${2:-}" ]]; then
  apply_witty_theme "$2"
  exit $?
fi

"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/RofiFocusedWallpaperLink.sh" >/dev/null 2>&1 || true
choice=$(
  printf '%s\n' "${menu_entries[@]}" |
    rofi -i -dmenu -p "Witty Theme" "${rofi_config_args[@]}" \
      -mesg "Current: $current_label | Select a theme to apply" \
      -selected-row "$current_selection_index"
)

[[ -z "$choice" ]] && exit 0

selected_theme="${choice#"$MARKER "}"
apply_witty_theme "$selected_theme"
exit $?
