#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Ghostty theme selector

user_ghostty_config="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/ghostty.conf"
if [ -n "${KOOLDOTS_USER_CONFIGS:-}" ] && [ -f "$KOOLDOTS_USER_CONFIGS/ghostty.conf" ]; then
  user_ghostty_config="$KOOLDOTS_USER_CONFIGS/ghostty.conf"
fi
fallback_ghostty_config="${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/config"
config_file="$user_ghostty_config"
iDIR="${XDG_CONFIG_HOME:-$HOME/.config}/swaync/images"
rofi_theme_primary="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config-ghostty-theme.rasi"
rofi_theme_fallback="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config-edit.rasi"
wallust_include_path="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/ghostty-themes/01-Wallust.conf"
wallust_option_label="Set by wallpaper"
default_option_label="Default - no color"
# Same indicator the other selection menus use. Stripped again before a row is
# read as a theme name.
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
    # WallustSwww.sh renders the palette and signals the terminal itself, so
    # there is nothing to signal here.
    "$wallust_refresh_script" >/dev/null 2>&1 || true
    return
  fi
  signal_terminal_app ghostty SIGUSR2 >/dev/null 2>&1 || true
}
ensure_managed_ghostty_config() {
  if [[ -f "$user_ghostty_config" && -r "$user_ghostty_config" ]]; then
    config_file="$user_ghostty_config"
    return 0
  fi

  if [[ -r "$fallback_ghostty_config" ]]; then
    mkdir -p "$(dirname "$user_ghostty_config")" 2>/dev/null || true
    cp -f "$fallback_ghostty_config" "$user_ghostty_config" 2>/dev/null || true
    if [[ -f "$user_ghostty_config" && -r "$user_ghostty_config" ]]; then
      config_file="$user_ghostty_config"
      return 0
    fi
  fi

  if [[ -f "${BASH_SOURCE[0]%/*}/../UserConfigs/ghostty.conf" ]]; then
    config_file="${BASH_SOURCE[0]%/*}/../UserConfigs/ghostty.conf"
    return 0
  fi

  config_file="$fallback_ghostty_config"
}
sync_runtime_ghostty_config() {
  if [[ "$config_file" != "$fallback_ghostty_config" && -r "$config_file" ]]; then
    mkdir -p "$(dirname "$fallback_ghostty_config")" 2>/dev/null || return 1
    cp -f "$config_file" "$fallback_ghostty_config" 2>/dev/null || return 1
  fi
  return 0
}

ensure_managed_ghostty_config
if [[ ! -f "$config_file" || ! -r "$config_file" ]]; then
  notify_user "$iDIR/error.png" "Ghostty Theme" "Config not found: $config_file"
  exit 1
fi
if ! sync_runtime_ghostty_config; then
  notify_user "$iDIR/error.png" "Ghostty Theme" "Unable to sync config to $fallback_ghostty_config"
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

wallust_enabled=$(
  awk '/^[[:space:]]*config-file[[:space:]]*=/ && $0 !~ /^[[:space:]]*#/ && /wallust\.conf/ {print "1"; exit}' "$config_file"
)
[[ "$wallust_enabled" != "1" ]] && wallust_enabled="0"

mapfile -t available_theme_names < <(
  awk -F'=' '/^[[:space:]]*#[[:space:]]*theme[[:space:]]*=/ {
    val=$2
    sub(/^[[:space:]]+/, "", val)
    sub(/[[:space:]]+$/, "", val)
    gsub(/^"|"$/, "", val)
    print val
  }' "$config_file"
)

if [[ ${#available_theme_names[@]} -eq 0 && -f "${BASH_SOURCE[0]%/*}/../UserConfigs/ghostty.conf" ]]; then
  mapfile -t available_theme_names < <(
    awk -F'=' '/^[[:space:]]*#[[:space:]]*theme[[:space:]]*=/ {
      val=$2
      sub(/^[[:space:]]+/, "", val)
      sub(/[[:space:]]+$/, "", val)
      gsub(/^"|"$/, "", val)
      print val
    }' "${BASH_SOURCE[0]%/*}/../UserConfigs/ghostty.conf"
  )
fi

original_theme_count=${#available_theme_names[@]}

# Only offer themes Ghostty can actually resolve. Distros that ship Ghostty
# without the bundled theme collection (Gentoo/minimal builds) would otherwise
# let a user pick a theme that fails with a configuration error at launch.
ghostty_themes_dir="${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/themes"
ghostty_theme_list=""
if command -v ghostty >/dev/null 2>&1; then
  # Ghostty tags each name with where it came from: "(resources)" for the
  # bundled collection on 1.4.0, "(user)" and "(builtin)" elsewhere. The tag
  # is always a lowercase word in parentheses, and it has to come off or the
  # exact-match below never hits and every built-in theme looks missing.
  ghostty_theme_list="$(ghostty +list-themes 2>/dev/null | sed -E 's/[[:space:]]+\([a-z][a-z-]*\)[[:space:]]*$//')"
fi
theme_is_available() {
  local name="$1"
  [[ -n "$name" ]] || return 1
  [[ -f "$ghostty_themes_dir/$name" ]] && return 0
  if [[ -n "${GHOSTTY_RESOURCES_DIR:-}" && -f "$GHOSTTY_RESOURCES_DIR/themes/$name" ]]; then
    return 0
  fi
  if [[ -n "$ghostty_theme_list" ]] && printf '%s\n' "$ghostty_theme_list" | grep -Fxq -- "$name"; then
    return 0
  fi
  return 1
}
filtered_theme_names=()
for _theme in "${available_theme_names[@]}"; do
  theme_is_available "$_theme" || continue
  # The same name can appear twice: this script comments the active theme, and
  # the template may already carry that line commented. One row is enough.
  _dup=0
  for _seen in "${filtered_theme_names[@]}"; do
    if [[ "$_seen" == "$_theme" ]]; then
      _dup=1
      break
    fi
  done
  [[ "$_dup" -eq 1 ]] && continue
  filtered_theme_names+=("$_theme")
done
available_theme_names=("${filtered_theme_names[@]}")

if [[ ${#available_theme_names[@]} -eq 0 ]]; then
  if [[ $original_theme_count -eq 0 ]]; then
    notify_user "$iDIR/error.png" "Ghostty Theme" "No commented themes found in $config_file"
    exit 1
  fi
  notify_user "$iDIR/error.png" "Ghostty Theme" "None of the listed themes are installed on this system; use 'Set by wallpaper' instead"
fi
menu_entries=("$wallust_option_label" "$default_option_label")
for t in "${available_theme_names[@]}"; do
  menu_entries+=("$t")
done
current_selection_index=0
if [[ "$wallust_enabled" == "1" ]]; then
  current_selection_index=0
elif [[ -z "$current_theme" ]]; then
  current_selection_index=1
else
  current_selection_index=1
  for i in "${!available_theme_names[@]}"; do
    if [[ "${available_theme_names[$i]}" == "$current_theme" ]]; then
      current_selection_index=$((i + 2))
      break
    fi
  done
fi

# What the message line names as current, mirroring the row chosen above.
current_label="$current_theme"
if [[ "$wallust_enabled" == "1" ]]; then
  current_label="$wallust_option_label"
elif [[ -z "$current_theme" ]]; then
  current_label="$default_option_label"
fi

format_theme_value() {
  if [[ "$1" =~ [[:space:]] ]]; then
    printf "\"%s\"" "$1"
  else
    printf "%s" "$1"
  fi
}

apply_ghostty_theme() {
  local selected_theme="$1"
  [[ -z "$selected_theme" ]] && return 0

  if [[ "$selected_theme" == "$wallust_option_label" ]]; then
    if [[ "$wallust_enabled" == "1" ]]; then
      return 0
    fi

    local tmp_file
    tmp_file=$(mktemp)
    awk -v wallust_include_path="$wallust_include_path" '
function trim(s) { sub(/^[[:space:]]+/, "", s); sub(/[[:space:]]+$/, "", s); return s }
{
  line=$0
  if ($0 ~ /^[[:space:]]*theme[[:space:]]*=/) {
    sub(/^[[:space:]]*theme[[:space:]]*=/, "#theme =", line)
    print line
    next
  }
  if ($0 ~ /^[[:space:]]*#?[[:space:]]*config-file[[:space:]]*=/ && $0 ~ /wallust\.conf/) {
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
      notify_user "$iDIR/error.png" "Ghostty Theme" "Failed to update $config_file"
      return 1
    fi
    if ! sync_runtime_ghostty_config; then
      notify_user "$iDIR/error.png" "Ghostty Theme" "Unable to sync config to $fallback_ghostty_config"
      return 1
    fi
    refresh_wallpaper_theme
    notify_user "$iDIR/ja.png" "Ghostty Theme Applied" "$wallust_option_label"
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
  if ($0 ~ /^[[:space:]]*#?[[:space:]]*config-file[[:space:]]*=/ && $0 ~ /wallust\.conf/) {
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
}' "$config_file" > "$tmp_file"
    if ! mv "$tmp_file" "$config_file"; then
      rm -f "$tmp_file"
      notify_user "$iDIR/error.png" "Ghostty Theme" "Failed to update $config_file"
      return 1
    fi
    if ! sync_runtime_ghostty_config; then
      notify_user "$iDIR/error.png" "Ghostty Theme" "Unable to sync config to $fallback_ghostty_config"
      return 1
    fi

    signal_terminal_app ghostty SIGUSR2 >/dev/null 2>&1 || true
    notify_user "$iDIR/ja.png" "Ghostty Theme Applied" "$default_option_label"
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
  if ($0 ~ /^[[:space:]]*#?[[:space:]]*config-file[[:space:]]*=/ && $0 ~ /wallust\.conf/) {
    print "#config-file = " wallust_include_path
    wallust_seen=1
    next
  }
  if ($0 ~ /^[[:space:]]*theme[[:space:]]*=/) {
    sub(/^[[:space:]]*theme[[:space:]]*=/, "#theme =", line)
    print line
    next
  }
  if ($0 ~ /^[[:space:]]*#[[:space:]]*theme[[:space:]]*=/) {
    val=$0
    sub(/^[[:space:]]*#[[:space:]]*theme[[:space:]]*=[[:space:]]*/, "", val)
    val=trim(val)
    val=strip_quotes(val)
    if (val == selected) {
      print "theme = " selected_formatted
      next
    }
  }
  print $0
}
END {
  if (!wallust_seen) {
    print "#config-file = " wallust_include_path
  }
}' "$config_file" > "$tmp_file"
  if ! mv "$tmp_file" "$config_file"; then
    rm -f "$tmp_file"
    notify_user "$iDIR/error.png" "Ghostty Theme" "Failed to update $config_file"
    return 1
  fi
  if ! sync_runtime_ghostty_config; then
    notify_user "$iDIR/error.png" "Ghostty Theme" "Unable to sync config to $fallback_ghostty_config"
    return 1
  fi

  signal_terminal_app ghostty SIGUSR2 >/dev/null 2>&1 || true
  notify_user "$iDIR/ja.png" "Ghostty Theme Applied" "$selected_theme"
  return 0
}

if [[ "${1:-}" == "--list" ]]; then
  printf '%s\n' "${menu_entries[@]}"
  exit 0
fi

if [[ "${1:-}" == "--current" ]]; then
  printf '%s\n' "$current_label"
  exit 0
fi

if [[ "${1:-}" == "--set" && -n "${2:-}" ]]; then
  apply_ghostty_theme "$2"
  exit $?
fi

# Mark the entry in effect. The marker is removed again before the choice is
# compared against the labels.
menu_entries[$current_selection_index]="$MARKER ${menu_entries[$current_selection_index]}"

"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/RofiFocusedWallpaperLink.sh" >/dev/null 2>&1 || true
choice=$(
  printf "%s\n" "${menu_entries[@]}" |
    rofi -i -dmenu -p "Ghostty Theme" "${rofi_config_args[@]}" -mesg "Current: $current_label · Select a theme to apply" -selected-row "$current_selection_index"
)

[[ -z "$choice" ]] && exit 0

choice="${choice#"$MARKER "}"
selected_theme="$choice"
apply_ghostty_theme "$selected_theme"
exit $?
