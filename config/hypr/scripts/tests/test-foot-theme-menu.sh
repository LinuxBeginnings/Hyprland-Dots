#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   Tests for Foot_themes.sh and FootServer.sh:
#     - managing ~/.config/hypr/UserConfigs/foot.ini
#     - syncing runtime config ~/.config/foot/foot.ini
#     - discovering themes dynamically (including NixOS store paths via readlink -f
#       and XDG_DATA_DIRS) without hardcoding /usr/share/foot/themes
#     - repairing /usr/share/foot/themes/<name> to the NixOS store path
#     - marking active theme with 👉 and stripping marker on apply
#     - Set by wallpaper (01-Wallust.ini) and Default - no color
#     - notifying "Foot themes not installed" when no themes exist
#     - notifying "Foot terminal not installed" and refusing to enable in
#       user_startup.lua when foot is missing
#     - enabling and disabling FootServer.sh start in user_startup.lua
#     - starting, checking status, restarting, and stopping foot --server
#       with custom config ~/.config/hypr/UserConfigs/foot.ini

set -uo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"

THEME_SCRIPT="$HERE/../Foot_themes.sh"
SERVER_SCRIPT="$HERE/../FootServer.sh"
WORK="$(mktemp -d)"; trap 'rm -rf -- "$WORK"' EXIT

CFG="$WORK/cfg"
BIN="$WORK/bin"
NIX_STORE="$WORK/nix/store/xyz123-foot-1.20.0"
USER_CONFIG="$CFG/hypr/UserConfigs/foot.ini"
USER_STARTUP="$CFG/hypr/UserConfigs/user_startup.lua"
RUNTIME_CONFIG="$CFG/foot/foot.ini"
ROWS_FILE="$WORK/rows.txt"
ROFI_LOG="$WORK/rofi.log"
NOTIFY_LOG="$WORK/notify.log"
WALLUST_LOG="$WORK/wallust.log"
QUEUE="$WORK/queue.txt"
FOOT_SOCK="$WORK/foot-test.sock"
FOOT_PID_FILE="$WORK/foot-test.pid"
export ROWS_FILE ROFI_LOG NOTIFY_LOG WALLUST_LOG QUEUE FOOT_SOCK FOOT_PID_FILE

mkdir -p "$CFG/hypr/UserConfigs/foot-themes" "$CFG/hypr/rofi" "$CFG/hypr/scripts" \
         "$BIN" "$NIX_STORE/bin" "$NIX_STORE/share/foot/themes"
: >"$CFG/hypr/rofi/config-foot-theme.rasi"

# Seed NixOS store themes (no /usr/share/foot/themes needed)
cat >"$NIX_STORE/share/foot/themes/catppuccin-mocha" <<'EOS'
[colors]
foreground=cdd6f4
background=1e1e2e
EOS
cat >"$NIX_STORE/share/foot/themes/dracula" <<'EOS'
[colors]
foreground=f8f8f2
background=282a36
EOS
cat >"$NIX_STORE/share/foot/themes/nord" <<'EOS'
[colors]
foreground=d8dee9
background=2e3440
EOS

# Stub foot binary inside simulated Nix store, symlinked into $BIN/foot
cat >"$NIX_STORE/bin/foot" <<'EOS'
#!/usr/bin/env bash
pid_file=""
is_server=0
for arg in "$@"; do
  case "$arg" in
    --print-pid=*) pid_file="${arg#--print-pid=}" ;;
    -s|--server|-s=*|--server=*) is_server=1 ;;
  esac
done
if [[ $is_server -eq 1 ]]; then
  if [[ -n "$pid_file" ]]; then
    printf '%s\n' "$$" >"$pid_file"
  fi
  sleep 30
  exit 0
fi
exit 0
EOS
chmod +x "$NIX_STORE/bin/foot"
ln -sf "$NIX_STORE/bin/foot" "$BIN/foot"

# Dummy Wallust refresh script
cat >"$CFG/hypr/scripts/WallustSwww.sh" <<'EOS'
#!/usr/bin/env bash
printf 'wallust-refresh\n' >>"$WALLUST_LOG"
exit 0
EOS
chmod +x "$CFG/hypr/scripts/WallustSwww.sh"

# Dummy RofiFocusedWallpaperLink script
cat >"$CFG/hypr/scripts/RofiFocusedWallpaperLink.sh" <<'EOS'
#!/usr/bin/env bash
printf 'rofi-focused-link\n' >>"$ROFI_LOG"
exit 0
EOS
chmod +x "$CFG/hypr/scripts/RofiFocusedWallpaperLink.sh"

# Fake rofi
cat >"$BIN/rofi" <<'EOS'
#!/usr/bin/env bash
printf 'rofi %s\n' "$*" >>"$ROFI_LOG"
cat >"$ROWS_FILE"
if [[ -s "$QUEUE" ]]; then
  entry="$(head -n1 "$QUEUE")"
  tail -n +2 "$QUEUE" >"$QUEUE.rest" && mv "$QUEUE.rest" "$QUEUE"
  if [[ "$entry" != "__ESCAPE__" ]]; then
    printf '%s\n' "${entry#*:}"
    exit "${entry%%:*}"
  fi
fi
exit 1
EOS

cat >"$BIN/notify-send" <<'EOS'
#!/usr/bin/env bash
printf 'notify-send %s\n' "$*" >>"$NOTIFY_LOG"
exit 0
EOS

chmod +x "$BIN/rofi" "$BIN/notify-send"

# Seed foot.ini with /usr/share/foot/themes/catppuccin-mocha to verify NixOS repair
cat >"$USER_CONFIG" <<'EOS'
# -*- conf -*-
# Set theme
include=/usr/share/foot/themes/catppuccin-mocha

[cursor]
style=beam
EOS

cat >"$USER_STARTUP" <<'EOS'
local startup_commands = {
  -- "kdeconnect-app",
  -- "$HOME/.config/hypr/scripts/FootServer.sh start",
  "$HOME/.config/hypr/scripts/MonitorWatcher.sh",
}
EOS

run_menu() {
  : >"$ROWS_FILE"; : >"$ROFI_LOG"; : >"$NOTIFY_LOG"; : >"$WALLUST_LOG"
  printf '%s\n' "$@" >"$QUEUE"
  env PATH="$BIN:$PATH" \
    XDG_CONFIG_HOME="$CFG" \
    XDG_DATA_HOME="$WORK/data" \
    XDG_DATA_DIRS="$WORK/empty-share" \
    FOOT_THEMES_DIR="$NIX_STORE/share/foot/themes" \
    KOOLDOTS_FOOT_NO_SYSTEM_THEMES=1 \
    timeout 30 bash "$THEME_SCRIPT" >"$WORK/out.txt" 2>&1
  return $?
}

# --- 1. NixOS theme discovery & automatic include path repair -----------------
it "discovers themes from NixOS store and repairs unresolvable include path"
run_menu __ESCAPE__
assert_contains "$USER_CONFIG" "include=$NIX_STORE/share/foot/themes/catppuccin-mocha" \
  "include path was repaired to NixOS store path"
assert_contains "$ROWS_FILE" '👉 catppuccin-mocha' "active theme carries marker"
assert_contains "$ROWS_FILE" 'dracula' "dracula discovered from NixOS store"
assert_contains "$ROWS_FILE" 'nord' "nord discovered from NixOS store" && pass_msg

it "runtime config ~/.config/foot/foot.ini includes UserConfigs/foot.ini"
assert_contains "$RUNTIME_CONFIG" "include=" "runtime config has include directive"
assert_contains "$RUNTIME_CONFIG" "UserConfigs/foot.ini" "runtime config points to UserConfigs/foot.ini" && pass_msg

it "choosing a marked row strips the marker and applies the theme"
run_menu '0:👉 dracula'
assert_contains "$USER_CONFIG" "include=$NIX_STORE/share/foot/themes/dracula" "dracula applied"
assert_not_contains "$USER_CONFIG" '👉' "marker not written to foot.ini" && pass_msg

it "choosing Set by wallpaper applies 01-Wallust.ini and refreshes"
run_menu '0:Set by wallpaper'
assert_contains "$USER_CONFIG" 'foot-themes/01-Wallust.ini' "01-Wallust.ini applied"
assert_contains "$WALLUST_LOG" 'wallust-refresh' "Wallust refresh triggered" && pass_msg

it "choosing Default - no color comments out the theme include"
run_menu '0:Default - no color'
assert_contains "$USER_CONFIG" '#include=' "include line commented out" && pass_msg

# --- 2. Missing foot themes notification --------------------------------------
it "notifies 'Foot themes not installed' when no themes are found"
: >"$NOTIFY_LOG"
env PATH="$BIN:$PATH" \
  XDG_CONFIG_HOME="$CFG" \
  XDG_DATA_HOME="$WORK/data" \
  XDG_DATA_DIRS="$WORK/empty-share" \
  FOOT_THEMES_DIR="$WORK/nonexistent-themes" \
  KOOLDOTS_FOOT_NO_SYSTEM_THEMES=1 \
  bash "$THEME_SCRIPT" --list >/dev/null 2>&1
assert_contains "$NOTIFY_LOG" 'Foot themes not installed' \
  "missing themes notification was not sent" && pass_msg

# --- 3. FootServer.sh startup enablement & missing binary/theme checks --------
it "notifies 'Foot terminal not installed' and does not enable when foot is missing"
: >"$NOTIFY_LOG"
rm -f "$BIN/foot"
if env PATH="$BIN:/usr/bin:/bin" \
     KOOLDOTS_USER_CONFIGS="$CFG/hypr/UserConfigs" \
     XDG_CONFIG_HOME="$CFG" \
     bash -c '
       # Hide foot by overriding command -v in a restricted PATH dir
       ONLY_BIN="'"$WORK"'/only-bin"
       mkdir -p "$ONLY_BIN"
       for tool in bash env grep sed awk python3 mktemp mv rm cat chmod mkdir cp touch head tr; do
         p=$(command -v "$tool" 2>/dev/null || true)
         [[ -n "$p" ]] && ln -sf "$p" "$ONLY_BIN/$tool"
       done
       ln -sf "'"$BIN"'/notify-send" "$ONLY_BIN/notify-send"
       PATH="$ONLY_BIN" KOOLDOTS_USER_CONFIGS="'"$CFG"'/hypr/UserConfigs" XDG_CONFIG_HOME="'"$CFG"'" \
         "$ONLY_BIN/bash" "'"$SERVER_SCRIPT"'" enable >/dev/null 2>&1
     '; then
  fail "enable should fail when foot is not installed"
else
  pass_msg
fi
assert_contains "$NOTIFY_LOG" 'Foot terminal not installed' \
  "missing foot terminal notification was not sent"
assert_contains "$USER_STARTUP" '-- "$HOME/.config/hypr/scripts/FootServer.sh start",' \
  "user_startup.lua should remain commented out when foot is missing" && pass_msg

# Restore foot symlink in $BIN
ln -sf "$NIX_STORE/bin/foot" "$BIN/foot"

it "notifies 'Foot themes not installed' when enabling startup without themes"
: >"$NOTIFY_LOG"
env PATH="$BIN:$PATH" \
  XDG_CONFIG_HOME="$CFG" \
  KOOLDOTS_USER_CONFIGS="$CFG/hypr/UserConfigs" \
  FOOT_THEMES_DIR="$WORK/nonexistent-themes" \
  KOOLDOTS_FOOT_NO_SYSTEM_THEMES=1 \
  bash "$SERVER_SCRIPT" enable --json >/dev/null 2>&1
assert_contains "$NOTIFY_LOG" 'Foot themes not installed' \
  "missing themes notification not sent during enable" && pass_msg

it "enables and disables FootServer.sh start in user_startup.lua"
assert_contains "$USER_STARTUP" '  "$HOME/.config/hypr/scripts/FootServer.sh start",' \
  "FootServer.sh start was not uncommented in user_startup.lua"
disable_out=$(env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" KOOLDOTS_USER_CONFIGS="$CFG/hypr/UserConfigs" \
  bash "$SERVER_SCRIPT" disable --json)
assert_contains "$disable_out" '"enabled_on_startup": false' "disable did not report false"
assert_contains "$USER_STARTUP" '  -- "$HOME/.config/hypr/scripts/FootServer.sh start",' \
  "FootServer.sh start was not commented out in user_startup.lua"
enable_out=$(env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" KOOLDOTS_USER_CONFIGS="$CFG/hypr/UserConfigs" \
  FOOT_THEMES_DIR="$NIX_STORE/share/foot/themes" KOOLDOTS_FOOT_NO_SYSTEM_THEMES=1 \
  bash "$SERVER_SCRIPT" enable --json)
assert_contains "$enable_out" '"enabled_on_startup": true' "enable did not report true"
assert_contains "$USER_STARTUP" '  "$HOME/.config/hypr/scripts/FootServer.sh start",' \
  "FootServer.sh start was not enabled in user_startup.lua" && pass_msg

# --- 4. FootServer.sh start / status / restart / stop -------------------------
it "starts, reports running status, restarts, and stops foot server with UserConfigs/foot.ini"
start_json=$(env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" KOOLDOTS_USER_CONFIGS="$CFG/hypr/UserConfigs" \
  FOOT_THEMES_DIR="$NIX_STORE/share/foot/themes" KOOLDOTS_FOOT_NO_SYSTEM_THEMES=1 \
  KOOLDOTS_FOOT_SOCKET="$FOOT_SOCK" KOOLDOTS_FOOT_PID_FILE="$FOOT_PID_FILE" \
  bash "$SERVER_SCRIPT" start --json)
assert_contains "$start_json" '"running": true' "foot server did not start"
assert_contains "$start_json" "UserConfigs/foot.ini" "custom foot.ini path not used"

restart_json=$(env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" KOOLDOTS_USER_CONFIGS="$CFG/hypr/UserConfigs" \
  FOOT_THEMES_DIR="$NIX_STORE/share/foot/themes" KOOLDOTS_FOOT_NO_SYSTEM_THEMES=1 \
  KOOLDOTS_FOOT_SOCKET="$FOOT_SOCK" KOOLDOTS_FOOT_PID_FILE="$FOOT_PID_FILE" \
  bash "$SERVER_SCRIPT" restart --json)
assert_contains "$restart_json" '"running": true' "foot server did not restart"

stop_json=$(env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" KOOLDOTS_USER_CONFIGS="$CFG/hypr/UserConfigs" \
  KOOLDOTS_FOOT_SOCKET="$FOOT_SOCK" KOOLDOTS_FOOT_PID_FILE="$FOOT_PID_FILE" \
  bash "$SERVER_SCRIPT" stop --json)
assert_contains "$stop_json" '"running": false' "foot server did not stop" && pass_msg

it "reloads idle foot server and passes active theme overrides to footclient via LaunchTerminal.sh"
start_json=$(env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" KOOLDOTS_USER_CONFIGS="$CFG/hypr/UserConfigs" \
  FOOT_THEMES_DIR="$NIX_STORE/share/foot/themes" KOOLDOTS_FOOT_NO_SYSTEM_THEMES=1 \
  KOOLDOTS_FOOT_SOCKET="$FOOT_SOCK" KOOLDOTS_FOOT_PID_FILE="$FOOT_PID_FILE" \
  bash "$SERVER_SCRIPT" start --json)
old_pid=$(cat "$FOOT_PID_FILE" 2>/dev/null || echo "")

# Applying a theme when the server is idle should restart the server (new PID)
env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" KOOLDOTS_USER_CONFIGS="$CFG/hypr/UserConfigs" \
  FOOT_THEMES_DIR="$NIX_STORE/share/foot/themes" KOOLDOTS_FOOT_NO_SYSTEM_THEMES=1 \
  KOOLDOTS_FOOT_SOCKET="$FOOT_SOCK" KOOLDOTS_FOOT_PID_FILE="$FOOT_PID_FILE" \
  bash "$THEME_SCRIPT" --set dracula >/dev/null 2>&1
new_pid=$(cat "$FOOT_PID_FILE" 2>/dev/null || echo "")
if [[ -n "$old_pid" && -n "$new_pid" && "$old_pid" != "$new_pid" ]]; then
  pass_msg
else
  fail "idle foot server was not restarted on theme change (old=$old_pid new=$new_pid)"
fi

# Verify build_foot_osc_sequences emits non-empty OSC 10/11/4 escape codes under system awk (mawk/gawk)
osc_out=$(bash -c "source <(sed -n '36,110p' \"$THEME_SCRIPT\"); build_foot_osc_sequences \"$NIX_STORE/share/foot/themes/dracula\"" | cat -v)
assert_contains "$osc_out" ']10;#f8f8f2' "OSC 10 foreground sequence missing"
assert_contains "$osc_out" ']11;#282a36' "OSC 11 background sequence missing"

# Verify LaunchTerminal.sh passes -o colors.* overrides to footclient
FC_LOG="$WORK/footclient.log"
cat >"$BIN/footclient" <<EOS
#!/usr/bin/env bash
printf '%s\n' "\$*" >"$FC_LOG"
exit 0
EOS
chmod +x "$BIN/footclient"
env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" \
  bash "$HERE/../LaunchTerminal.sh" "footclient" >/dev/null 2>&1
assert_contains "$FC_LOG" 'colors.background=282a36' "footclient did not receive theme background override"
assert_contains "$FC_LOG" 'colors.foreground=f8f8f2' "footclient did not receive theme foreground override"

env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" KOOLDOTS_USER_CONFIGS="$CFG/hypr/UserConfigs" \
  KOOLDOTS_FOOT_SOCKET="$FOOT_SOCK" KOOLDOTS_FOOT_PID_FILE="$FOOT_PID_FILE" \
  bash "$SERVER_SCRIPT" stop --json >/dev/null 2>&1 && pass_msg

summary "test-foot-theme-menu"
