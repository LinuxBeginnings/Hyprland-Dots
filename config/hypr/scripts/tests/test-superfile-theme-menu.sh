#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   Tests for Superfile_themes.sh (--list, --current, --set, and Rofi preview/apply/cancel).
set -uo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"

SCRIPT="$HERE/../Superfile_themes.sh"
WORK="$(mktemp -d)"; trap 'rm -rf -- "$WORK"' EXIT

CFG="$WORK/cfg"
BIN="$WORK/bin"
SPF_DIR="$CFG/superfile"
SPF_CONFIG="$SPF_DIR/config.toml"
ROWS_FILE="$WORK/rows.txt"
ROFI_LOG="$WORK/rofi.log"
NOTIFY_LOG="$WORK/notify.log"
WALLUST_LOG="$WORK/wallust.log"
QUEUE="$WORK/queue.txt"
export ROWS_FILE ROFI_LOG NOTIFY_LOG WALLUST_LOG QUEUE

mkdir -p "$SPF_DIR/theme" "$CFG/hypr/rofi" "$CFG/hypr/scripts" "$BIN"
: >"$CFG/hypr/rofi/config-superfile-theme.rasi"

cat >"$CFG/hypr/scripts/WallustSwww.sh" <<'EOS'
#!/usr/bin/env bash
printf 'wallust-refresh\n' >>"$WALLUST_LOG"
exit 0
EOS
chmod +x "$CFG/hypr/scripts/WallustSwww.sh"

cat >"$CFG/hypr/scripts/RofiFocusedWallpaperLink.sh" <<'EOS'
#!/usr/bin/env bash
printf 'rofi-focused-link\n' >>"$ROFI_LOG"
exit 0
EOS
chmod +x "$CFG/hypr/scripts/RofiFocusedWallpaperLink.sh"

for t in catppuccin-mocha dracula nord wallust; do
  printf 'code_syntax_highlight = "native"\n' >"$SPF_DIR/theme/$t.toml"
done

cat >"$SPF_CONFIG" <<'EOS'
theme = "dracula"
[open_with]
EOS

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

chmod +x "$BIN"/*

run_menu() {
  : >"$ROWS_FILE"; : >"$ROFI_LOG"; : >"$NOTIFY_LOG"; : >"$WALLUST_LOG"
  printf '%s\n' "$@" >"$QUEUE"
  env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" KOOLDOTS_SUPERFILE_DIR="$SPF_DIR" \
    timeout 30 bash "$SCRIPT" >"$WORK/out.txt" 2>&1
  return $?
}

it "--current reports the active theme name"
cur_out=$(env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" KOOLDOTS_SUPERFILE_DIR="$SPF_DIR" bash "$SCRIPT" --current)
assert_eq "--current reports dracula" "dracula" "$cur_out"

it "--list includes Set by wallpaper and discovered themes without wallust.toml"
list_out=$(env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" KOOLDOTS_SUPERFILE_DIR="$SPF_DIR" bash "$SCRIPT" --list)
assert_contains "$list_out" 'Set by wallpaper' "Set by wallpaper listed"
assert_contains "$list_out" 'dracula' "dracula listed"
assert_not_contains "$list_out" 'wallust' "raw wallust.toml filename excluded" && pass_msg

it "the active theme is marked and its row is pre-selected in Rofi"
run_menu __ESCAPE__
assert_contains "$ROWS_FILE" '👉 dracula' "active theme carries marker"
assert_not_contains "$ROWS_FILE" '👉 nord' "inactive theme has no marker"
assert_contains "$ROFI_LOG" '-selected-row 2' "marked row is pre-selected"
assert_contains "$ROFI_LOG" 'Current: dracula' "message line shows active theme"

it "Enter previews and Escape reverts to original theme"
run_menu '0:3' '__ESCAPE__'
assert_contains "$SPF_CONFIG" 'theme = "dracula"' "reverted to dracula after Escape"

it "Ctrl+S applies selected theme and strips marker"
run_menu '10:👉 nord'
assert_contains "$SPF_CONFIG" 'theme = "nord"' "nord applied to config.toml"
assert_not_contains "$SPF_CONFIG" '👉' "no marker written to config.toml"
assert_contains "$NOTIFY_LOG" 'Superfile Theme Applied' "notification sent on apply"

it "choosing Set by wallpaper writes theme = \"wallust\" and triggers refresh"
run_menu '10:0'
assert_contains "$SPF_CONFIG" 'theme = "wallust"' "wallust written to config.toml"
for _ in 1 2 3 4 5; do
  [[ -s "$WALLUST_LOG" ]] && break
  sleep 0.05
done
assert_contains "$WALLUST_LOG" 'wallust-refresh' "WallustSwww.sh triggered"

cur_wallust=$(env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" KOOLDOTS_SUPERFILE_DIR="$SPF_DIR" bash "$SCRIPT" --current)
assert_eq "--current maps wallust to Set by wallpaper" "Set by wallpaper" "$cur_wallust"

summary "test-superfile-theme-menu"
