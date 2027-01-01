#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Use an isolated PATH so the tests never open a real widget or send notifications.
set -uo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"

make_sandbox
trap cleanup_sandbox EXIT
export HOME="$SANDBOX/test home"
unset ISAI_PALETTE MUSIC_AESTHETIC_PALETTE
export XDG_CONFIG_HOME="$HOME/.config"
mkdir -p "$XDG_CONFIG_HOME"
ln -s "$BASH" "$BIN/bash"

toggle() {
  PATH="$BIN" "$SCRIPT_DIR/ToggleLyrics.sh" "$@" 2>"$SANDBOX/error"
}

toggle
assert_eq "missing ISAI" 127 "$?"
check "notification points to shared setup" grep -q shared "$CALL_LOG"

app="$BIN/isai"
cat > "$app" <<'APP'
#!/usr/bin/env bash
printf '%s\n' "$*" > "$HOME/args"
exit "${APP_STATUS:-0}"
APP
chmod +x "$app"
toggle
assert_eq "missing Kitty" 127 "$?"
check "missing Kitty is explained" grep -q Kitty "$SANDBOX/error"
check "no launch without Kitty" test ! -e "$HOME/args"

ln -s "$BASH" "$BIN/kitty"
check "shared install with spaces in HOME" toggle --demo
assert_eq "silent demo" "--toggle --no-visualizer --demo" "$(<"$HOME/args")"
mkdir -p "$HOME/.config/hypr/UserConfigs/kitty-themes"
printf "background #112233\nforeground #eeeeee\n" > "$XDG_CONFIG_HOME/hypr/UserConfigs/kitty-themes/01-Wallust.conf"
check "Wallust palette picked up" toggle --demo
assert_eq "Wallust is selected" "--toggle --no-visualizer --theme wallust --demo" "$(<"$HOME/args")"
check "explicit theme wins" toggle --theme spotify
assert_eq "explicit theme kept" "--toggle --no-visualizer --theme spotify" "$(<"$HOME/args")"

rm "$XDG_CONFIG_HOME/hypr/UserConfigs/kitty-themes/01-Wallust.conf"
check "shared install without a palette" toggle
assert_eq "normal toggle" "--toggle --no-visualizer" "$(<"$HOME/args")"
rm "$BIN/notify-send"
APP_STATUS=9 toggle
assert_eq "keep launcher exit status even without notifications" 9 "$?"
check "terminal fallback" grep -q 'isai --check' "$SANDBOX/error"
summary test-toggle-lyrics
