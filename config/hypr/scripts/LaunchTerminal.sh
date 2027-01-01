#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Launch preferred terminal with fallback handling.
# Usage:
#   LaunchTerminal.sh "<preferred-terminal-cmd>" [payload-command]
# Examples:
#   LaunchTerminal.sh "kitty"
#   LaunchTerminal.sh "ghostty" "yazi"

set -u

if [[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/kitty.conf" ]]; then
  export KITTY_CONFIG_DIRECTORY="${KITTY_CONFIG_DIRECTORY:-${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs}"
fi

notify_msg() {
  local urgency="${1:-normal}"
  local body="${2:-}"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -u "$urgency" "KooL Launchers" "$body"
  fi
}

trim() {
  local value="${1:-}"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

shell_quote() {
  local value="${1:-}"
  printf "'%s'" "${value//\'/\'\\\'\'}"
}

command_bin_from_string() {
  local cmd
  cmd="$(trim "${1:-}")"
  [[ -n "$cmd" ]] || return 1
  (
    eval "set -- $cmd"
    printf '%s' "${1:-}"
  ) 2>/dev/null
}

command_exists_from_string() {
  local bin
  bin="$(command_bin_from_string "${1:-}" 2>/dev/null || true)"
  [[ -n "$bin" ]] || return 1
  command -v "$bin" >/dev/null 2>&1
}

launch_command_string() {
  local cmd
  cmd="$(trim "${1:-}")"
  [[ -n "$cmd" ]] || return 1

  if ! command_exists_from_string "$cmd"; then
    return 127
  fi

  (
    eval "exec $cmd"
  ) >/dev/null 2>&1 &
  local pid=$!

  sleep 0.35
  if kill -0 "$pid" >/dev/null 2>&1; then
    disown "$pid" >/dev/null 2>&1 || true
    return 0
  fi

  wait "$pid"
  local rc=$?
  [[ $rc -eq 0 ]]
}

# Extract active color options from foot.ini and its included theme so
# footclient -o <key>=<val> can apply the latest theme to new client windows
# even if a running foot --server was started with an older theme.
build_footclient_color_args() {
  local cfg_file="$1"
  [[ -f "$cfg_file" && -r "$cfg_file" ]] || return 0

  local foot_ver_minor=0
  if command -v foot >/dev/null 2>&1; then
    foot_ver_minor="$(foot --version 2>/dev/null | awk '{
      if (match($0, /[0-9]+\.[0-9]+/)) {
        s = substr($0, RSTART, RLENGTH)
        split(s, v, ".")
        print (v[1] * 1000) + v[2]
      }
    }' || echo 0)"
  fi
  local color_sec="colors"
  if [[ "$foot_ver_minor" =~ ^[0-9]+$ ]] && (( foot_ver_minor >= 1023 )); then
    color_sec="colors-dark"
  fi

  local inc_file
  inc_file=$(awk -F'=' '/^[[:space:]]*include[[:space:]]*=/ {
    val=$2
    sub(/^[[:space:]]+/, "", val)
    sub(/[[:space:]]+$/, "", val)
    gsub(/^"|"$/, "", val)
    if (val !~ /UserConfigs\/foot\.ini$/) {
      print val
      exit
    }
  }' "$cfg_file")

  if [[ -z "$inc_file" ]]; then
    return 0
  fi
  if [[ "$inc_file" == "~/"* ]]; then
    inc_file="$HOME/${inc_file#\~/}"
  fi
  [[ -f "$inc_file" && -r "$inc_file" ]] || return 0

  awk -v default_color_sec="$color_sec" '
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
    /^[[:space:]]*\[/ {
      sec = $0
      sub(/^[[:space:]]*\[/, "", sec)
      sub(/\].*$/, "", sec)
      sec = tolower(trim(sec))
      if (sec == "colors" || sec == "colors-dark" || sec == "colors-light") {
        sec = default_color_sec
      }
      next
    }
    /^[[:space:]]*#/ || /^[[:space:]]*$/ { next }
    index($0, "=") > 0 {
      eq = index($0, "=")
      key = tolower(trim(substr($0, 1, eq - 1)))
      val = strip_comment(substr($0, eq + 1))
      if (val == "") next
      if (sec == default_color_sec || sec == "cursor") {
        gsub(/"/, "", val)
        printf "-o \"%s.%s=%s\" ", sec, key, val
      }
    }
  ' "$inc_file"
}

build_terminal_command() {
  local term_cmd payload bin q_payload user_kitty_cfg user_witty_cfg user_foot_cfg
  term_cmd="$(trim "${1:-}")"
  payload="$(trim "${2:-}")"
  bin="$(command_bin_from_string "$term_cmd" 2>/dev/null || true)"
  user_kitty_cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/kitty.conf"
  user_witty_cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/witty.conf"
  user_foot_cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/foot.ini"

  if [[ -z "$payload" ]]; then
    if [[ "$bin" == "kitty" && "$term_cmd" != *"--config"* && "$term_cmd" != *"-c "* && -f "$user_kitty_cfg" ]]; then
      printf '%s --config "%s"' "$term_cmd" "$user_kitty_cfg"
      return 0
    fi
    if [[ "$bin" == "witty" && "$term_cmd" != *"--config-file"* && -f "$user_witty_cfg" ]]; then
      printf '%s --config-file="%s"' "$term_cmd" "$user_witty_cfg"
      return 0
    fi
    if [[ "$bin" == "foot" && "$term_cmd" != *"--config"* && "$term_cmd" != *"-c "* && -f "$user_foot_cfg" ]]; then
      printf '%s --config="%s"' "$term_cmd" "$user_foot_cfg"
      return 0
    fi
    if [[ "$bin" == "footclient" && "$term_cmd" != *"-o "* && "$term_cmd" != *"--override"* && -f "$user_foot_cfg" ]]; then
      local fc_opts
      fc_opts="$(build_footclient_color_args "$user_foot_cfg")"
      if [[ -n "$fc_opts" ]]; then
        printf '%s %s' "$term_cmd" "${fc_opts% }"
        return 0
      fi
    fi
    printf '%s' "$term_cmd"
    return 0
  fi

  q_payload="$(shell_quote "$payload")"

  case "$bin" in
  kitty)
    local kitty_cfg_arg=""
    if [[ "$term_cmd" != *"--config"* && "$term_cmd" != *"-c "* && -f "$user_kitty_cfg" ]]; then
      kitty_cfg_arg="--config \"$user_kitty_cfg\" "
    fi
    printf '%s %s-- sh -c %s' "$term_cmd" "$kitty_cfg_arg" "$q_payload"
    ;;
  witty)
    local witty_cfg_arg=""
    if [[ "$term_cmd" != *"--config-file"* && -f "$user_witty_cfg" ]]; then
      witty_cfg_arg="--config-file=\"$user_witty_cfg\" "
    fi
    printf '%s %s-e sh -c %s' "$term_cmd" "$witty_cfg_arg" "$q_payload"
    ;;
  ghostty)
    printf '%s -e sh -c %s' "$term_cmd" "$q_payload"
    ;;
  alacritty)
    printf '%s -e sh -c %s' "$term_cmd" "$q_payload"
    ;;
  gnome-terminal)
    printf '%s -- sh -c %s' "$term_cmd" "$q_payload"
    ;;
  wezterm)
    case "$term_cmd" in
    *" start "* | "wezterm start")
      printf '%s -- sh -c %s' "$term_cmd" "$q_payload"
      ;;
    *)
      printf '%s start -- sh -c %s' "$term_cmd" "$q_payload"
      ;;
    esac
    ;;
  foot)
    local foot_cfg_arg=""
    if [[ "$term_cmd" != *"--config"* && "$term_cmd" != *"-c "* && -f "$user_foot_cfg" ]]; then
      foot_cfg_arg="--config=\"$user_foot_cfg\" "
    fi
    printf '%s %ssh -c %s' "$term_cmd" "$foot_cfg_arg" "$q_payload"
    ;;
  footclient)
    local fc_opts=""
    if [[ "$term_cmd" != *"-o "* && "$term_cmd" != *"--override"* && -f "$user_foot_cfg" ]]; then
      fc_opts="$(build_footclient_color_args "$user_foot_cfg")"
    fi
    printf '%s %ssh -c %s' "$term_cmd" "$fc_opts" "$q_payload"
    ;;
  *)
    printf '%s -e sh -c %s' "$term_cmd" "$q_payload"
    ;;
  esac
}

append_unique_candidate() {
  local candidate
  candidate="$(trim "${1:-}")"
  [[ -n "$candidate" ]] || return 0
  local existing
  for existing in "${CANDIDATES[@]}"; do
    [[ "$existing" == "$candidate" ]] && return 0
  done
  CANDIDATES+=("$candidate")
}

preferred_term="$(trim "${1:-${TERMINAL:-}}")"
payload_cmd="$(trim "${2:-}")"

if [[ "$preferred_term" == '$term' || "$preferred_term" == '${term}' || "$preferred_term" == '$TERMINAL' || "$preferred_term" == '${TERMINAL}' ]]; then
  preferred_term="${term:-${TERMINAL:-kitty}}"
fi

declare -a CANDIDATES=()
append_unique_candidate "$preferred_term"
append_unique_candidate "kitty"
append_unique_candidate "ghostty"
append_unique_candidate "witty"
append_unique_candidate "foot"
append_unique_candidate "alacritty"
append_unique_candidate "wezterm"
append_unique_candidate "konsole"
append_unique_candidate "gnome-terminal"

reported_preferred_issue=0
candidate_cmd=""

for candidate in "${CANDIDATES[@]}"; do
  candidate_cmd="$(build_terminal_command "$candidate" "$payload_cmd")"
  if launch_command_string "$candidate_cmd"; then
    exit 0
  fi

  if [[ $reported_preferred_issue -eq 0 && -n "$preferred_term" && "$candidate" == "$preferred_term" ]]; then
    if ! command_exists_from_string "$preferred_term"; then
      notify_msg normal "Preferred terminal '$preferred_term' is not installed. Falling back."
    else
      notify_msg normal "Preferred terminal '$preferred_term' failed to launch. Falling back."
    fi
    reported_preferred_issue=1
  fi
done

if [[ -n "$payload_cmd" ]]; then
  notify_msg critical "Unable to launch terminal for command '$payload_cmd'."
else
  notify_msg critical "Unable to launch terminal. Install one of: kitty, ghostty, witty, foot, alacritty, wezterm, konsole, gnome-terminal."
fi

exit 1
