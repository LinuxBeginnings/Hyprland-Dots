#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   Tests for the indicator the Witty theme menu puts on the entry that is in
#   effect, and for the marker never reaching the `theme =` line.
#
#   This menu reads its choices back as text - the labels and the theme names
#   are compared after rofi returns - so the strip is what keeps a marked row
#   from being read as a theme called "👉 Nord".
#
#   It also covers:
#     - managing ~/.config/hypr/UserConfigs/witty.conf
#     - syncing runtime config ~/.config/witty/config.witty
#     - stripping source tags such as `(resources)` and `(custom)` from witty +list-themes
#     - reading themes from UserConfigs/witty-themes/ or witty/themes/ when witty command is missing
#     - reading commented #theme = lines from witty.conf
#     - toggling config-file = ~/.config/hypr/UserConfigs/witty-themes/01-Wallust.conf for Set by wallpaper
#     - refreshing wallpaper theme when "Set by wallpaper" is selected
# No `set -e`: the assertion helpers return non-zero on failure, and exiting on
# the first one would hide every later check in the run.
set -uo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"

SCRIPT="$HERE/../Witty_themes.sh"
WORK="$(mktemp -d)"; trap 'rm -rf -- "$WORK"' EXIT

CFG="$WORK/cfg"
BIN="$WORK/bin"
USER_CONFIG="$CFG/hypr/UserConfigs/witty.conf"
RUNTIME_CONFIG="$CFG/witty/config.witty"
ROWS_FILE="$WORK/rows.txt"
ROFI_LOG="$WORK/rofi.log"
NOTIFY_LOG="$WORK/notify.log"
WALLUST_LOG="$WORK/wallust.log"
QUEUE="$WORK/queue.txt"
export ROWS_FILE ROFI_LOG NOTIFY_LOG WALLUST_LOG QUEUE

mkdir -p "$CFG/hypr/UserConfigs/witty-themes" "$CFG/witty/themes" "$CFG/hypr/rofi" "$CFG/hypr/scripts" "$BIN"
: >"$CFG/hypr/rofi/config-witty-theme.rasi"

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

# Dracula is active; commented lines are also offered
cat >"$USER_CONFIG" <<'EOS'
theme = Dracula
#theme = Nord
EOS

# Fake rofi: records arguments, saves rows, returns QUEUE entry or cancels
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

cat >"$BIN/witty" <<'EOS'
#!/usr/bin/env bash
if [[ "${1:-}" == "+list-themes" && -n "${FAKE_WITTY_THEMES:-}" ]]; then
  printf '%s\n' "$FAKE_WITTY_THEMES"
fi
exit 0
EOS

chmod +x "$BIN"/*

run_menu() {
  : >"$ROWS_FILE"; : >"$ROFI_LOG"; : >"$NOTIFY_LOG"; : >"$WALLUST_LOG"
  printf '%s\n' "$@" >"$QUEUE"
  env PATH="$BIN:$PATH" XDG_CONFIG_HOME="$CFG" \
    FAKE_WITTY_THEMES="${FAKE_WITTY_THEMES:-}" \
    timeout 30 bash "$SCRIPT" >"$WORK/out.txt" 2>&1
  return $?
}

# --- the active theme is marked and its row is pre-selected -----------------
it "the active theme is marked and its row is pre-selected"
FAKE_WITTY_THEMES=$'Dracula (resources)\nNord (custom)'
run_menu __ESCAPE__
assert_contains "$ROWS_FILE" '👉 Dracula' "the active theme carries the marker"
assert_not_contains "$ROWS_FILE" '👉 Nord' "an inactive theme is left alone"
assert_contains "$ROFI_LOG" '-selected-row 2' "the marked row is pre-selected"
assert_contains "$ROFI_LOG" 'Current: Dracula' "the message line names it"
assert_contains "$ROFI_LOG" 'rofi-focused-link' "RofiFocusedWallpaperLink.sh was invoked"

# --- runtime config points to UserConfigs/witty.conf -----------------------
it "runtime config points to UserConfigs/witty.conf"
assert_contains "$RUNTIME_CONFIG" 'config-file = ' "runtime config sources UserConfigs"
assert_contains "$RUNTIME_CONFIG" 'UserConfigs/witty.conf' "path points to witty.conf"

# --- Escape leaves the config alone ----------------------------------------
it "Escape leaves the config alone"
run_menu __ESCAPE__
assert_contains "$USER_CONFIG" 'theme = Dracula' "the active theme is unchanged"
assert_not_contains "$USER_CONFIG" '👉' "no marker reached the config"

# --- choosing a marked row applies the bare theme name ---------------------
it "the marker is stripped before the choice is read as a theme name"
run_menu '0:👉 Nord'
assert_contains "$USER_CONFIG" 'theme = Nord' "the chosen theme was applied"
assert_not_contains "$USER_CONFIG" '👉' "the marker was not written into the config"

# --- a theme advertised with resource tags has the tag stripped ------------
it "tags from +list-themes are stripped from the displayed theme name"
FAKE_WITTY_THEMES='Solarized (resources)'
run_menu __ESCAPE__
assert_contains "$ROWS_FILE" 'Solarized' "the theme name is shown"
assert_not_contains "$ROWS_FILE" '(resources)' "the tag is stripped"

# --- Set by wallpaper configures 01-Wallust.conf and triggers refresh ------
it "choosing Set by wallpaper applies 01-Wallust.conf and refreshes"
run_menu '0:Set by wallpaper'
assert_contains "$USER_CONFIG" 'config-file = ' "config-file directive applied"
assert_contains "$USER_CONFIG" 'witty-themes/01-Wallust.conf' "01-Wallust.conf path used"
assert_contains "$WALLUST_LOG" 'wallust-refresh' "Wallust refresh script was executed"

# --- Default - no color comments out the active theme and config-file ------
it "choosing Default - no color unsets the active theme"
run_menu '0:Default - no color'
assert_contains "$USER_CONFIG" '#config-file = ' "config-file line was commented out"
assert_not_contains "$USER_CONFIG" '👉' "no marker reached the config"

# --- fallback to themes directory when witty command is missing ------------
it "scans themes directory when witty binary is not in PATH"
printf 'accent = "#ffffff"\n' >"$CFG/hypr/UserConfigs/witty-themes/Gruvbox.conf"
FAKE_WITTY_THEMES=""
mv "$BIN/witty" "$BIN/witty.disabled"
run_menu __ESCAPE__
mv "$BIN/witty.disabled" "$BIN/witty"
assert_contains "$ROWS_FILE" 'Gruvbox.conf' "theme file from themes directory was listed"

# --- seeds UserConfigs/witty.conf if missing --------------------------------
it "seeds UserConfigs/witty.conf if missing"
rm -f "$USER_CONFIG"
FAKE_WITTY_THEMES='Dracula'
run_menu '0:Dracula'
if [[ -f "$USER_CONFIG" ]]; then
  pass_msg
else
  fail "UserConfigs/witty.conf was not created"
fi
assert_contains "$USER_CONFIG" 'theme = Dracula' "theme was written into UserConfigs/witty.conf"

summary "test-witty-theme-menu"
