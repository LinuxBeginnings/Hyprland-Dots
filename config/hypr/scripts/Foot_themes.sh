#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Foot terminal theme selector (NixOS & FHS compatible)

user_foot_config="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/foot.ini"
if [ -n "${KOOLDOTS_USER_CONFIGS:-}" ] && [ -f "$KOOLDOTS_USER_CONFIGS/foot.ini" ]; then
  user_foot_config="$KOOLDOTS_USER_CONFIGS/foot.ini"
fi
fallback_foot_config="${XDG_CONFIG_HOME:-$HOME/.config}/foot/foot.ini"
config_file="$user_foot_config"
iDIR="${XDG_CONFIG_HOME:-$HOME/.config}/swaync/images"
rofi_theme_primary="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config-foot-theme.rasi"
rofi_theme_fallback="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/config-edit.rasi"
wallust_include_path="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/foot-themes/01-Wallust.ini"
if [ -n "${KOOLDOTS_USER_CONFIGS:-}" ] && [ -d "$KOOLDOTS_USER_CONFIGS/foot-themes" ]; then
  wallust_include_path="$KOOLDOTS_USER_CONFIGS/foot-themes/01-Wallust.ini"
fi
wallust_option_label="Set by wallpaper"
default_option_label="Default - no color"
MARKER="👉"
wallust_refresh_script="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/WallustSwww.sh"
foot_server_script="${BASH_SOURCE[0]%/*}/FootServer.sh"
if [[ ! -f "$foot_server_script" && -f "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/FootServer.sh" ]]; then
  foot_server_script="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/FootServer.sh"
fi

# Generate OSC 4 / 10 / 11 / 12 / 104 / 110 / 111 / 112 escape sequences for a
# foot theme file and write them to all open PTYs belonging to running foot
# and foot --server instances so existing foot and footclient windows update
# their colors live without closing.
build_foot_osc_sequences() {
  local theme_file="${1:-}"
  if [[ -z "$theme_file" || ! -f "$theme_file" ]]; then
    # Default starlight palette (foot built-in defaults)
    printf '\033]10;#ffffff\007\033]11;#242424\007\033]112\007'
    printf '\033]4;0;#242424\007\033]4;1;#f62b5a\007\033]4;2;#47b413\007\033]4;3;#e3c401\007'
    printf '\033]4;4;#24acd4\007\033]4;5;#f2affd\007\033]4;6;#13c299\007\033]4;7;#e6e6e6\007'
    printf '\033]4;8;#616161\007\033]4;9;#ff4d51\007\033]4;10;#35d450\007\033]4;11;#e9e836\007'
    printf '\033]4;12;#5dc5f8\007\033]4;13;#feabf2\007\033]4;14;#24dfc4\007\033]4;15;#ffffff\007'
    return 0
  fi

  awk '
    function trim(s) {
      sub(/^[[:space:]]+/, "", s)
      sub(/[[:space:]]+$/, "", s)
      return s
    }
    function strip_comment(s,    idx) {
      idx = index(s, "#")
      if (idx > 0) s = substr(s, 1, idx - 1)
      return trim(s)
    }
    function hex6(s) {
      gsub(/^#/, "", s)
      if (length(s) >= 6) return substr(s, 1, 6)
      return ""
    }
    /^[[:space:]]*\[/ {
      sec = $0
      sub(/^[[:space:]]*\[/, "", sec)
      sub(/\].*$/, "", sec)
      sec = tolower(trim(sec))
      next
    }
    /^[[:space:]]*#/ || /^[[:space:]]*$/ { next }
    index($0, "=") > 0 {
      eq = index($0, "=")
      key = tolower(trim(substr($0, 1, eq - 1)))
      val = strip_comment(substr($0, eq + 1))
      if (sec ~ /^colors/) {
        if (key == "foreground") fg = hex6(val)
        else if (key == "background") bg = hex6(val)
        else if (key ~ /^regular[0-7]$/) {
          idx = substr(key, 8) + 0
          pal[idx] = hex6(val)
        } else if (key ~ /^bright[0-7]$/) {
          idx = substr(key, 7) + 8
          pal[idx] = hex6(val)
        } else if (key ~ /^[0-9]+$/) {
          idx = key + 0
          if (idx >= 0 && idx <= 255) pal[idx] = hex6(val)
        }
      } else if (sec == "cursor") {
        if (key == "color") {
          n = split(val, parts, /[[:space:]]+/)
          if (n >= 2) cur = hex6(parts[2])
          else if (n == 1) cur = hex6(parts[1])
        }
      }
    }
    END {
      if (fg != "") printf "%c]10;#%s%c", 27, fg, 7
      if (bg != "") printf "%c]11;#%s%c", 27, bg, 7
      if (cur != "") printf "%c]12;#%s%c", 27, cur, 7
      else printf "%c]112%c", 27, 7
      for (i = 0; i < 256; i++) {
        if ((i in pal) && pal[i] != "") {
          printf "%c]4;%d;#%s%c", 27, i, pal[i], 7
        }
      }
    }
  ' "$theme_file"
}

broadcast_osc_to_foot_ptys() {
  local theme_file="${1:-}"
  local osc_seq
  osc_seq="$(build_foot_osc_sequences "$theme_file" 2>/dev/null || true)"
  [[ -n "$osc_seq" ]] || return 0

  local -A target_ptys=()
  local fpid cpid fdinfo tty_idx pty_dev

  if command -v pidof >/dev/null 2>&1; then
    for fpid in $(pidof foot 2>/dev/null); do
      [[ "$fpid" =~ ^[0-9]+$ ]] || continue
      for fdinfo in "/proc/$fpid"/fdinfo/*; do
        [[ -r "$fdinfo" ]] || continue
        tty_idx="$(awk '/^tty-index:/ {print $2; exit}' "$fdinfo" 2>/dev/null || true)"
        if [[ "$tty_idx" =~ ^[0-9]+$ ]]; then
          pty_dev="/dev/pts/$tty_idx"
          if [[ -w "$pty_dev" ]]; then
            target_ptys["$pty_dev"]=1
          fi
        fi
      done
      for cpid in $(cat "/proc/$fpid"/task/*/children 2>/dev/null); do
        [[ "$cpid" =~ ^[0-9]+$ ]] || continue
        pty_dev="$(readlink "/proc/$cpid/fd/0" 2>/dev/null || true)"
        if [[ "$pty_dev" == /dev/pts/* && -w "$pty_dev" ]]; then
          target_ptys["$pty_dev"]=1
        fi
      done
    done
  fi

  local pty
  for pty in "${!target_ptys[@]}"; do
    printf '%s' "$osc_seq" >"$pty" 2>/dev/null || true
  done
}

# Reload foot --server when its config changes:
# 1. Broadcast OSC palette escape codes to any currently open foot/footclient PTYs.
# 2. If foot --server is running with no open client windows (0 child shells),
#    restart the server daemon so future `footclient` windows inherit the new
#    theme from foot.ini without killing any active terminal sessions.
reload_foot_instances() {
  local theme_file="${1:-}"
  broadcast_osc_to_foot_ptys "$theme_file"

  if [[ -f "$foot_server_script" && -z "${KOOLDOTS_FOOT_NO_SYSTEM_THEMES:-}" ]]; then
    KOOLDOTS_USER_CONFIGS="${KOOLDOTS_USER_CONFIGS:-$(dirname "$user_foot_config")}" \
      "$BASH" "$foot_server_script" reload-if-idle >/dev/null 2>&1 || true
  elif [[ -f "$foot_server_script" && -n "${KOOLDOTS_FOOT_SOCKET:-}" ]]; then
    KOOLDOTS_USER_CONFIGS="${KOOLDOTS_USER_CONFIGS:-$(dirname "$user_foot_config")}" \
      "$BASH" "$foot_server_script" reload-if-idle >/dev/null 2>&1 || true
  fi
}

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
  fi
}

# Discover foot theme directories dynamically across FHS distros and NixOS
# (where themes live in the nix store or profile share directories, not /usr/share).
foot_theme_dirs() {
  local -a candidates=()
  local dir d foot_bin foot_prefix foot_real foot_real_prefix

  if [[ -n "${FOOT_THEMES_DIR:-}" ]]; then
    IFS=':' read -r -a candidates <<<"$FOOT_THEMES_DIR"
  fi

  if [[ "${KOOLDOTS_FOOT_NO_SYSTEM_THEMES:-0}" != "1" ]]; then
    candidates+=(
      "${XDG_CONFIG_HOME:-$HOME/.config}/foot/themes"
      "${XDG_DATA_HOME:-$HOME/.local/share}/foot/themes"
    )

    local xdg_dirs="${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
    local -a xdg_arr=()
    IFS=':' read -r -a xdg_arr <<<"$xdg_dirs"
    for d in "${xdg_arr[@]}"; do
      [[ -n "$d" ]] && candidates+=("${d%/}/foot/themes")
    done

    foot_bin="$(command -v foot 2>/dev/null || true)"
    if [[ -n "$foot_bin" ]]; then
      foot_prefix="$(cd "$(dirname "$foot_bin")/.." 2>/dev/null && pwd || true)"
      [[ -n "$foot_prefix" ]] && candidates+=("$foot_prefix/share/foot/themes")
      foot_real="$(readlink -f "$foot_bin" 2>/dev/null || true)"
      if [[ -n "$foot_real" ]]; then
        foot_real_prefix="$(cd "$(dirname "$foot_real")/.." 2>/dev/null && pwd || true)"
        [[ -n "$foot_real_prefix" ]] && candidates+=("$foot_real_prefix/share/foot/themes")
      fi
    fi

    candidates+=(
      "/run/current-system/sw/share/foot/themes"
      "/etc/profiles/per-user/${USER:-$(id -un 2>/dev/null || true)}/share/foot/themes"
      "$HOME/.nix-profile/share/foot/themes"
      "/nix/var/nix/profiles/default/share/foot/themes"
      "/usr/local/share/foot/themes"
      "/usr/share/foot/themes"
      "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/foot-themes"
      "${BASH_SOURCE[0]%/*}/../UserConfigs/foot-themes"
    )
    if [[ -n "${KOOLDOTS_USER_CONFIGS:-}" ]]; then
      candidates+=("$KOOLDOTS_USER_CONFIGS/foot-themes")
    fi
  fi

  local -A seen=()
  for dir in "${candidates[@]}"; do
    [[ -n "$dir" && -d "$dir" ]] || continue
    if [[ -z "${seen[$dir]:-}" ]]; then
      seen["$dir"]=1
      printf '%s\n' "$dir"
    fi
  done
}

resolve_theme_path() {
  local name="$1"
  [[ -n "$name" ]] || return 1
  local dir
  while IFS= read -r dir; do
    [[ -n "$dir" ]] || continue
    if [[ -f "$dir/$name" ]]; then
      printf '%s\n' "$dir/$name"
      return 0
    fi
  done < <(foot_theme_dirs)
  return 1
}

ensure_managed_foot_config() {
  if [[ -f "$user_foot_config" && -r "$user_foot_config" ]]; then
    config_file="$user_foot_config"
    return 0
  fi

  if [[ -f "${BASH_SOURCE[0]%/*}/../UserConfigs/foot.ini" ]]; then
    mkdir -p "$(dirname "$user_foot_config")" 2>/dev/null || true
    cp -f "${BASH_SOURCE[0]%/*}/../UserConfigs/foot.ini" "$user_foot_config" 2>/dev/null || true
    if [[ -f "$user_foot_config" && -r "$user_foot_config" ]]; then
      config_file="$user_foot_config"
      return 0
    fi
    config_file="${BASH_SOURCE[0]%/*}/../UserConfigs/foot.ini"
    return 0
  fi

  if [[ -r "$fallback_foot_config" ]] && ! grep -qF "UserConfigs/foot.ini" "$fallback_foot_config" 2>/dev/null; then
    mkdir -p "$(dirname "$user_foot_config")" 2>/dev/null || true
    cp -f "$fallback_foot_config" "$user_foot_config" 2>/dev/null || true
    if [[ -f "$user_foot_config" && -r "$user_foot_config" ]]; then
      config_file="$user_foot_config"
      return 0
    fi
  fi

  mkdir -p "$(dirname "$user_foot_config")" 2>/dev/null || true
  touch "$user_foot_config" 2>/dev/null || true
  if [[ -f "$user_foot_config" && -r "$user_foot_config" ]]; then
    config_file="$user_foot_config"
    return 0
  fi

  config_file="$fallback_foot_config"
}

sync_runtime_foot_config() {
  mkdir -p "$(dirname "$fallback_foot_config")" 2>/dev/null || return 1
  if ! grep -qF "include=$user_foot_config" "$fallback_foot_config" 2>/dev/null && \
     ! grep -qF "include=~/.config/hypr/UserConfigs/foot.ini" "$fallback_foot_config" 2>/dev/null; then
    printf '# -*- conf -*-\n# /* ---- https://github.com/LinuxBeginnings ---- */\ninclude=%s\n' "$user_foot_config" >"$fallback_foot_config" 2>/dev/null || return 1
  fi
  return 0
}

# If foot.ini contains an active theme include path that does not exist on this
# system (e.g. /usr/share/foot/themes/<name> on NixOS), resolve it dynamically
# or comment it out if foot themes are not installed.
repair_theme_include_if_needed() {
  [[ -f "$config_file" && -w "$config_file" ]] || return 0
  local inc_line expanded_path theme_name resolved_path tmp_file
  inc_line=$(awk -F'=' '/^[[:space:]]*include[[:space:]]*=/ {
    val=$2
    sub(/^[[:space:]]+/, "", val)
    sub(/[[:space:]]+$/, "", val)
    if (val !~ /UserConfigs\/foot\.ini$/) {
      print val
      exit
    }
  }' "$config_file")
  [[ -n "$inc_line" ]] || return 0

  expanded_path="$inc_line"
  if [[ "$expanded_path" == "~/"* ]]; then
    expanded_path="$HOME/${expanded_path#\~/}"
  fi
  if [[ "${KOOLDOTS_FOOT_NO_SYSTEM_THEMES:-0}" != "1" && -f "$expanded_path" ]]; then
    return 0
  fi

  theme_name="$(basename "$inc_line")"
  [[ "$theme_name" == "01-Wallust.ini" || "$theme_name" == "01-Wallust.conf" ]] && return 0

  tmp_file=$(mktemp)
  if resolved_path="$(resolve_theme_path "$theme_name")"; then
    awk -v new_inc="include=$resolved_path" '
      !done && /^[[:space:]]*include[[:space:]]*=/ && $0 !~ /UserConfigs\/foot\.ini/ {
        print new_inc
        done=1
        next
      }
      { print }
    ' "$config_file" >"$tmp_file" && mv "$tmp_file" "$config_file" || rm -f "$tmp_file"
  else
    awk '
      !done && /^[[:space:]]*include[[:space:]]*=/ && $0 !~ /UserConfigs\/foot\.ini/ {
        print "#" $0
        done=1
        next
      }
      { print }
    ' "$config_file" >"$tmp_file" && mv "$tmp_file" "$config_file" || rm -f "$tmp_file"
  fi
}

ensure_managed_foot_config
if [[ ! -f "$config_file" || ! -r "$config_file" ]]; then
  notify_user "$iDIR/error.png" "Foot Theme" "Config not found: $config_file"
  exit 1
fi
repair_theme_include_if_needed
sync_runtime_foot_config

rofi_config_args=()
if [[ -f "$rofi_theme_primary" ]]; then
  rofi_config_args=(-config "$rofi_theme_primary")
elif [[ -f "$rofi_theme_fallback" ]]; then
  rofi_config_args=(-config "$rofi_theme_fallback")
fi

active_include=$(
  awk -F'=' '/^[[:space:]]*include[[:space:]]*=/ {
    val=$2
    sub(/^[[:space:]]+/, "", val)
    sub(/[[:space:]]+$/, "", val)
    gsub(/^"|"$/, "", val)
    if (val !~ /UserConfigs\/foot\.ini$/) {
      print val
      exit
    }
  }' "$config_file"
)

wallust_enabled="0"
current_theme=""
if [[ -n "$active_include" ]]; then
  inc_base="$(basename "$active_include")"
  if [[ "$inc_base" == "01-Wallust.ini" || "$inc_base" == "01-Wallust.conf" ]]; then
    wallust_enabled="1"
  else
    current_theme="$inc_base"
  fi
fi

collect_themes() {
  local -a themes=()
  local dir entry name

  while IFS= read -r dir; do
    [[ -d "$dir" ]] || continue
    for entry in "$dir"/*; do
      [[ -f "$entry" ]] || continue
      name="$(basename "$entry")"
      case "$name" in
        01-Wallust.ini|01-Wallust.conf|00-Default.ini|00-Default.conf|*.bak|.*) continue ;;
      esac
      themes+=("$name")
    done
  done < <(foot_theme_dirs)

  if ((${#themes[@]} > 0)); then
    printf '%s\n' "${themes[@]}" | LC_ALL=C sort -u
  fi
}

mapfile -t available_theme_names < <(collect_themes)

if [[ "${1:-}" == "--has-themes" ]]; then
  ((${#available_theme_names[@]} > 0))
  exit $?
fi

if ((${#available_theme_names[@]} == 0)) && [[ "${1:-}" != "--current" && "${1:-}" != "--list" ]]; then
  notify_user "$iDIR/error.png" "Foot Theme" "Foot themes not installed"
fi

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
if [[ "$wallust_enabled" != "1" && -n "$current_theme" ]]; then
  current_label="$current_theme"
fi

write_foot_include() {
  local new_line="$1"
  local tmp_file
  tmp_file=$(mktemp)
  awk -v target_line="$new_line" '
    BEGIN { replaced = 0 }
    /^[[:space:]]*#?[[:space:]]*include[[:space:]]*=/ && ($0 ~ /\/themes\// || $0 ~ /foot-themes\// || $0 ~ /01-Wallust/) {
      if (!replaced) {
        print target_line
        replaced = 1
      }
      next
    }
    {
      if (!replaced && /^[[:space:]]*\[/) {
        print target_line
        print ""
        replaced = 1
      }
      print $0
    }
    END {
      if (!replaced) {
        print target_line
      }
    }
  ' "$config_file" >"$tmp_file"

  if ! mv "$tmp_file" "$config_file"; then
    rm -f "$tmp_file"
    return 1
  fi
  return 0
}

apply_foot_theme() {
  local selected_theme="$1"
  [[ -z "$selected_theme" ]] && return 0

  if [[ "$selected_theme" == "$wallust_option_label" ]]; then
    mkdir -p "$(dirname "$wallust_include_path")" 2>/dev/null || true
    if [[ ! -f "$wallust_include_path" ]]; then
      if [[ -f "${BASH_SOURCE[0]%/*}/../UserConfigs/foot-themes/01-Wallust.ini" ]]; then
        cp -f "${BASH_SOURCE[0]%/*}/../UserConfigs/foot-themes/01-Wallust.ini" "$wallust_include_path" 2>/dev/null || true
      else
        printf '[colors]\n' >"$wallust_include_path" 2>/dev/null || true
      fi
    fi
    if ! write_foot_include "include=$wallust_include_path"; then
      notify_user "$iDIR/error.png" "Foot Theme" "Failed to update $config_file"
      return 1
    fi
    sync_runtime_foot_config
    refresh_wallpaper_theme
    reload_foot_instances "$wallust_include_path"
    notify_user "$iDIR/ja.png" "Foot Theme Applied" "$wallust_option_label"
    return 0
  fi

  if [[ "$selected_theme" == "$default_option_label" ]]; then
    local comment_target="${active_include:-$wallust_include_path}"
    if ! write_foot_include "#include=$comment_target"; then
      notify_user "$iDIR/error.png" "Foot Theme" "Failed to update $config_file"
      return 1
    fi
    sync_runtime_foot_config
    reload_foot_instances ""
    notify_user "$iDIR/ja.png" "Foot Theme Applied" "$default_option_label"
    return 0
  fi

  local resolved_theme_path=""
  if ! resolved_theme_path="$(resolve_theme_path "$selected_theme")"; then
    notify_user "$iDIR/error.png" "Foot Theme" "Foot themes not installed"
    return 1
  fi

  if ! write_foot_include "include=$resolved_theme_path"; then
    notify_user "$iDIR/error.png" "Foot Theme" "Failed to update $config_file"
    return 1
  fi
  sync_runtime_foot_config
  reload_foot_instances "$resolved_theme_path"
  notify_user "$iDIR/ja.png" "Foot Theme Applied" "$selected_theme"
  return 0
}

if [[ "${1:-}" == "--reload-only" ]]; then
  if [[ "$wallust_enabled" == "1" && -f "$wallust_include_path" ]]; then
    reload_foot_instances "$wallust_include_path"
  elif [[ -n "$active_include" ]]; then
    exp_inc="$active_include"
    [[ "$exp_inc" == "~/"* ]] && exp_inc="$HOME/${exp_inc#\~/}"
    if [[ -f "$exp_inc" ]]; then
      reload_foot_instances "$exp_inc"
    elif resolved_inc="$(resolve_theme_path "$(basename "$active_include")" 2>/dev/null)"; then
      reload_foot_instances "$resolved_inc"
    else
      reload_foot_instances ""
    fi
  else
    reload_foot_instances ""
  fi
  exit 0
fi

if [[ "${1:-}" == "--list" ]]; then
  if ((${#available_theme_names[@]} == 0)); then
    notify_user "$iDIR/error.png" "Foot Theme" "Foot themes not installed"
  fi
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
  apply_foot_theme "$2"
  exit $?
fi

"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/RofiFocusedWallpaperLink.sh" >/dev/null 2>&1 || true
choice=$(
  printf '%s\n' "${menu_entries[@]}" |
    rofi -i -dmenu -p "Foot Theme" "${rofi_config_args[@]}" \
      -mesg "Current: $current_label | Select a theme to apply" \
      -selected-row "$current_selection_index"
)

[[ -z "$choice" ]] && exit 0

selected_theme="${choice#"$MARKER "}"
apply_foot_theme "$selected_theme"
exit $?
