#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Manage the Foot terminal server instance and startup autostart in user_startup.lua
# Usage:
#   FootServer.sh [status|start|stop|restart|enable|disable|toggle-startup] [--json]

set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
USER_CONFIGS_DIR="${KOOLDOTS_USER_CONFIGS:-${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs}"
user_foot_config="$USER_CONFIGS_DIR/foot.ini"
user_startup_lua="$USER_CONFIGS_DIR/user_startup.lua"
fallback_foot_config="${XDG_CONFIG_HOME:-$HOME/.config}/foot/foot.ini"
iDIR="${XDG_CONFIG_HOME:-$HOME/.config}/swaync/images"
STARTUP_CMD_STR='$HOME/.config/hypr/scripts/FootServer.sh start'

notify_user() {
  local icon="$1"
  local title="$2"
  local body="$3"
  if command -v notify-send >/dev/null 2>&1; then
    if [[ -n "$icon" && -f "$icon" ]]; then
      notify-send -u normal -i "$icon" "$title" "$body"
    else
      notify-send -u normal "$title" "$body"
    fi
  fi
  return 0
}

check_foot_installed() {
  if ! command -v foot >/dev/null 2>&1; then
    last_error="Foot terminal not installed"
    notify_user "$iDIR/error.png" "Foot Server" "Foot terminal not installed"
    return 1
  fi
  return 0
}

check_foot_themes_installed() {
  if [[ -f "$SCRIPT_DIR/Foot_themes.sh" ]]; then
    if ! KOOLDOTS_USER_CONFIGS="$USER_CONFIGS_DIR" "$BASH" "$SCRIPT_DIR/Foot_themes.sh" --has-themes >/dev/null 2>&1; then
      notify_user "$iDIR/error.png" "Foot Theme" "Foot themes not installed"
      return 1
    fi
  fi
  return 0
}

ensure_foot_config() {
  if [[ ! -f "$user_foot_config" ]]; then
    mkdir -p "$(dirname "$user_foot_config")" 2>/dev/null || true
    if [[ -f "$SCRIPT_DIR/../UserConfigs/foot.ini" ]]; then
      cp -f "$SCRIPT_DIR/../UserConfigs/foot.ini" "$user_foot_config" 2>/dev/null || true
    else
      touch "$user_foot_config" 2>/dev/null || true
    fi
  fi

  mkdir -p "$(dirname "$fallback_foot_config")" 2>/dev/null || true
  if [[ ! -f "$fallback_foot_config" ]] || {
    ! grep -qF "include=$user_foot_config" "$fallback_foot_config" 2>/dev/null &&
    ! grep -qF "include=~/.config/hypr/UserConfigs/foot.ini" "$fallback_foot_config" 2>/dev/null
  }; then
    printf '# -*- conf -*-\n# /* ---- https://github.com/LinuxBeginnings ---- */\ninclude=%s\n' "$user_foot_config" >"$fallback_foot_config" 2>/dev/null || true
  fi

  # Run Foot_themes.sh --current once so any unresolvable /usr/share/foot/themes
  # path on NixOS is repaired before foot --server parses the config.
  if [[ -f "$SCRIPT_DIR/Foot_themes.sh" ]]; then
    KOOLDOTS_USER_CONFIGS="$USER_CONFIGS_DIR" "$BASH" "$SCRIPT_DIR/Foot_themes.sh" --current >/dev/null 2>&1 || true
  fi
}

is_startup_enabled() {
  [[ -f "$user_startup_lua" ]] || return 1
  grep -qE '^[[:space:]]*(exec_once\([[:space:]]*)?["'\''][^"'\'']*(FootServer\.sh|foot([[:space:]].*)?[[:space:]](--server|-s))[^"'\'']*["'\'']' "$user_startup_lua" 2>/dev/null
}

ensure_user_startup_file() {
  if [[ -f "$user_startup_lua" ]]; then
    return 0
  fi
  mkdir -p "$(dirname "$user_startup_lua")" 2>/dev/null || true
  if [[ -f "$SCRIPT_DIR/../UserConfigs/user_startup.lua" ]]; then
    cp -f "$SCRIPT_DIR/../UserConfigs/user_startup.lua" "$user_startup_lua" 2>/dev/null || true
    return 0
  fi
  cat >"$user_startup_lua" <<'EOF'
-- User startup overrides template.
local startup_commands = {
  -- "$HOME/.config/hypr/scripts/FootServer.sh start",
}
EOF
}

do_enable_startup() {
  if ! check_foot_installed; then
    return 1
  fi
  check_foot_themes_installed || true

  ensure_user_startup_file
  if [[ ! -f "$user_startup_lua" ]]; then
    last_error="user_startup.lua not found"
    return 1
  fi

  if is_startup_enabled; then
    return 0
  fi

  local tmp_file
  tmp_file="$(mktemp)"
  python3 - "$user_startup_lua" "$STARTUP_CMD_STR" >"$tmp_file" <<'PYEOF'
import re, sys

path, cmd_str = sys.argv[1], sys.argv[2]
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    lines = f.read().splitlines()

out = []
uncommented = False
pat_commented = re.compile(
    r'^(\s*)--\s*(["\'][^"\']*(?:FootServer\.sh|foot(?:\s.*)?\s(?:--server|-s))[^"\']*["\']\s*,?.*)$'
)

for line in lines:
    m = pat_commented.match(line)
    if m and not uncommented:
        out.append(f'  "{cmd_str}",')
        uncommented = True
    else:
        out.append(line)

if not uncommented:
    inserted = False
    new_out = []
    table_re = re.compile(r'^\s*(?:local\s+)?startup_commands\s*=\s*\{\s*$')
    for line in out:
        new_out.append(line)
        if not inserted and table_re.match(line):
            new_out.append(f'  "{cmd_str}",')
            inserted = True
    if not inserted:
        new_out.append(f'exec_once("{cmd_str}")')
    out = new_out

print("\n".join(out))
PYEOF

  if command -v luac >/dev/null 2>&1; then
    if ! luac -p "$tmp_file" >/dev/null 2>&1; then
      rm -f "$tmp_file"
      last_error="Lua syntax validation failed for user_startup.lua"
      return 1
    fi
  fi

  mv "$tmp_file" "$user_startup_lua"
  return 0
}

do_disable_startup() {
  [[ -f "$user_startup_lua" ]] || return 0
  if ! is_startup_enabled; then
    return 0
  fi

  local tmp_file
  tmp_file="$(mktemp)"
  python3 - "$user_startup_lua" "$STARTUP_CMD_STR" >"$tmp_file" <<'PYEOF'
import re, sys

path, cmd_str = sys.argv[1], sys.argv[2]
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    lines = f.read().splitlines()

out = []
pat_active = re.compile(
    r'^\s*(?:exec_once\(\s*)?["\'][^"\']*(?:FootServer\.sh|foot(?:\s.*)?\s(?:--server|-s))[^"\']*["\']\s*\)?\s*,?\s*$'
)
commented_one = False
for line in lines:
    if not line.lstrip().startswith("--") and pat_active.match(line):
        if not commented_one:
            if line.lstrip().startswith("exec_once"):
                out.append(f'-- exec_once("{cmd_str}")')
            else:
                out.append(f'  -- "{cmd_str}",')
            commented_one = True
    else:
        out.append(line)

print("\n".join(out))
PYEOF

  if command -v luac >/dev/null 2>&1; then
    if ! luac -p "$tmp_file" >/dev/null 2>&1; then
      rm -f "$tmp_file"
      last_error="Lua syntax validation failed for user_startup.lua"
      return 1
    fi
  fi

  mv "$tmp_file" "$user_startup_lua"
  return 0
}

foot_server_pids() {
  local pid arg has_server match_sock
  local target_sock="${KOOLDOTS_FOOT_SOCKET:-}"

  if [[ -n "${KOOLDOTS_FOOT_PID_FILE:-}" && -f "${KOOLDOTS_FOOT_PID_FILE}" ]]; then
    pid="$(cat "${KOOLDOTS_FOOT_PID_FILE}" 2>/dev/null || true)"
    if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then
      printf '%s\n' "$pid"
      return 0
    fi
  fi

  command -v pidof >/dev/null 2>&1 || return 1
  local found=0
  while IFS= read -r pid; do
    [[ "$pid" =~ ^[0-9]+$ ]] || continue
    [[ -r "/proc/$pid/cmdline" ]] || continue
    has_server=0
    match_sock=0
    while IFS= read -r -d '' arg; do
      case "$arg" in
        -s|--server|-s=*|--server=*)
          has_server=1
          if [[ -n "$target_sock" && "$arg" == *"$target_sock"* ]]; then
            match_sock=1
          fi
          ;;
      esac
    done <"/proc/$pid/cmdline"

    if [[ $has_server -eq 1 ]]; then
      if [[ -z "$target_sock" || $match_sock -eq 1 ]]; then
        printf '%s\n' "$pid"
        found=1
      fi
    fi
  done < <(pidof foot 2>/dev/null | tr ' ' '\n')

  [[ $found -eq 1 ]]
}

is_running() {
  if foot_server_pids >/dev/null 2>&1; then
    return 0
  fi
  if [[ -z "${KOOLDOTS_FOOT_SOCKET:-}" && -z "${KOOLDOTS_FOOT_PID_FILE:-}" ]] && command -v systemctl >/dev/null 2>&1; then
    if systemctl --user is-active --quiet foot-server.service 2>/dev/null; then
      return 0
    fi
  fi
  return 1
}

# Return 0 if a running foot --server currently has any active client shell
# child processes (open footclient windows).
server_has_active_clients() {
  local pid cpid comm
  while IFS= read -r pid; do
    [[ "$pid" =~ ^[0-9]+$ ]] || continue
    for cpid in $(cat "/proc/$pid"/task/*/children 2>/dev/null); do
      if [[ "$cpid" =~ ^[0-9]+$ ]] && kill -0 "$cpid" 2>/dev/null; then
        comm="$(tr -d '[:space:]' <"/proc/$cpid/comm" 2>/dev/null || true)"
        [[ "$comm" == "sleep" ]] && continue
        return 0
      fi
    done
  done < <(foot_server_pids || true)
  return 1
}

first_pid() {
  foot_server_pids 2>/dev/null | head -n1 || true
}

emit_result() {
  local action="$1" ok="$2" err="${3:-}" json_mode="$4"
  local running="false" enabled_startup="false" pid=""
  if is_running; then
    running="true"
    pid="$(first_pid)"
  fi
  if is_startup_enabled; then
    enabled_startup="true"
  fi

  if [[ "$json_mode" == "1" ]]; then
    python3 -c '
import sys, json
action, ok, running, enabled_startup, pid, cfg, err = sys.argv[1:8]
res = {
    "action": action,
    "ok": ok == "1",
    "running": running == "true",
    "enabled_on_startup": enabled_startup == "true",
    "pid": int(pid) if pid.isdigit() else None,
    "config": cfg,
}
if err:
    res["error"] = err
print(json.dumps(res))
' "$action" "$ok" "$running" "$enabled_startup" "$pid" "$user_foot_config" "$err"
  else
    if [[ -n "$err" ]]; then
      printf '%s\n' "$err" >&2
    elif [[ "$running" == "true" ]]; then
      printf 'Running%s\n' "${pid:+ (PID $pid)}"
    else
      printf 'Stopped\n'
    fi
  fi
}

do_start() {
  if ! check_foot_installed; then
    return 1
  fi
  check_foot_themes_installed || true

  ensure_foot_config

  if is_running; then
    return 0
  fi

  local runtime_dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
  if [[ -z "${WAYLAND_DISPLAY:-}" || ! -S "$runtime_dir/$WAYLAND_DISPLAY" ]]; then
    local sock
    for sock in "$runtime_dir"/wayland-[0-9]*; do
      [[ -S "$sock" ]] || continue
      case "$(basename "$sock")" in
        *awww*) continue ;;
      esac
      export WAYLAND_DISPLAY="$(basename "$sock")"
      break
    done
  fi
  export XDG_RUNTIME_DIR="$runtime_dir"

  local pid_file="${KOOLDOTS_FOOT_PID_FILE:-}"
  local need_cleanup_pid=0
  if [[ -z "$pid_file" ]]; then
    pid_file="$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/kooldots-foot-server.XXXXXX.pid")"
    need_cleanup_pid=1
  else
    rm -f "$pid_file" 2>/dev/null || true
  fi

  local -a args=("--config=$user_foot_config")
  if [[ -n "${KOOLDOTS_FOOT_SOCKET:-}" ]]; then
    args+=("--server=${KOOLDOTS_FOOT_SOCKET}")
  else
    args+=("--server")
  fi
  args+=("--print-pid=$pid_file")

  (
    foot "${args[@]}" >/dev/null 2>&1 &
    disown 2>/dev/null || true
  )

  local i
  for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
    if [[ -s "$pid_file" ]] || is_running; then
      break
    fi
    sleep 0.1
  done

  if [[ $need_cleanup_pid -eq 1 ]]; then
    rm -f "$pid_file" 2>/dev/null || true
  fi

  if is_running; then
    return 0
  fi

  last_error="Failed to start foot server (check $user_foot_config)"
  return 1
}

do_stop() {
  if [[ -z "${KOOLDOTS_FOOT_SOCKET:-}" && -z "${KOOLDOTS_FOOT_PID_FILE:-}" ]] && command -v systemctl >/dev/null 2>&1; then
    if systemctl --user is-active --quiet foot-server.service 2>/dev/null; then
      systemctl --user stop foot-server.service >/dev/null 2>&1 || true
    fi
  fi

  local pid
  while IFS= read -r pid; do
    [[ -n "$pid" ]] || continue
    kill "$pid" 2>/dev/null || true
  done < <(foot_server_pids || true)

  local i
  for i in 1 2 3 4 5 6 7 8 9 10; do
    if ! is_running; then
      break
    fi
    sleep 0.1
  done

  if is_running; then
    while IFS= read -r pid; do
      [[ -n "$pid" ]] || continue
      kill -9 "$pid" 2>/dev/null || true
    done < <(foot_server_pids || true)
    sleep 0.1
  fi

  if [[ -n "${KOOLDOTS_FOOT_PID_FILE:-}" ]]; then
    rm -f "${KOOLDOTS_FOOT_PID_FILE}" 2>/dev/null || true
  fi
  if [[ -n "${KOOLDOTS_FOOT_SOCKET:-}" ]]; then
    rm -f "${KOOLDOTS_FOOT_SOCKET}" 2>/dev/null || true
  fi

  ! is_running
}

action="status"
json_mode=0
last_error=""

for arg in "$@"; do
  case "$arg" in
    --json|-j)
      json_mode=1
      ;;
    status|--status)
      action="status"
      ;;
    start|--start)
      action="start"
      ;;
    stop|--stop)
      action="stop"
      ;;
    restart|--restart)
      action="restart"
      ;;
    reload-if-idle|--reload-if-idle)
      action="reload-if-idle"
      ;;
    enable|--enable)
      action="enable"
      ;;
    disable|--disable)
      action="disable"
      ;;
    toggle-startup|--toggle-startup)
      action="toggle-startup"
      ;;
  esac
done

ok=1
case "$action" in
  status)
    if is_running; then
      ok=1
    else
      ok=0
    fi
    emit_result "status" "$ok" "" "$json_mode"
    [[ $json_mode -eq 1 ]] && exit 0
    [[ $ok -eq 1 ]] && exit 0 || exit 1
    ;;
  start)
    if do_start; then
      emit_result "start" "1" "" "$json_mode"
      exit 0
    else
      emit_result "start" "0" "$last_error" "$json_mode"
      exit 1
    fi
    ;;
  stop)
    if do_stop; then
      emit_result "stop" "1" "" "$json_mode"
      exit 0
    else
      emit_result "stop" "0" "Failed to stop foot server" "$json_mode"
      exit 1
    fi
    ;;
  restart)
    do_stop || true
    if do_start; then
      emit_result "restart" "1" "" "$json_mode"
      exit 0
    else
      emit_result "restart" "0" "$last_error" "$json_mode"
      exit 1
    fi
    ;;
  reload-if-idle)
    if is_running && ! server_has_active_clients; then
      do_stop || true
      do_start || true
    fi
    emit_result "reload-if-idle" "1" "" "$json_mode"
    exit 0
    ;;
  enable)
    if do_enable_startup; then
      emit_result "enable" "1" "" "$json_mode"
      exit 0
    else
      emit_result "enable" "0" "$last_error" "$json_mode"
      exit 1
    fi
    ;;
  disable)
    if do_disable_startup; then
      emit_result "disable" "1" "" "$json_mode"
      exit 0
    else
      emit_result "disable" "0" "$last_error" "$json_mode"
      exit 1
    fi
    ;;
  toggle-startup)
    if is_startup_enabled; then
      if do_disable_startup; then
        emit_result "disable" "1" "" "$json_mode"
        exit 0
      else
        emit_result "disable" "0" "$last_error" "$json_mode"
        exit 1
      fi
    else
      if do_enable_startup; then
        emit_result "enable" "1" "" "$json_mode"
        exit 0
      else
        emit_result "enable" "0" "$last_error" "$json_mode"
        exit 1
      fi
    fi
    ;;
esac
