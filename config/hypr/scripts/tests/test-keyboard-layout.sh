#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   Verifies keyboard layout switching behavior:
#   - When only one layout is defined (e.g. "us"): switching is inactive and no notification is sent.
#   - When a 2nd safe keyboard option is configured (e.g. "us,es"): layout switches and notifications are sent.
#   - Verifies both KeyboardLayout.sh and Tak0-Per-Window-Switch.sh.
# No `set -e`: the assertion helpers return non-zero on failure.
set -uo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"

readonly KB_SCRIPT="$SCRIPT_DIR/KeyboardLayout.sh"
readonly PER_WIN_SCRIPT="$SCRIPT_DIR/Tak0-Per-Window-Switch.sh"

setup_mock_env() {
  TEST_TMP="$(mktemp -d)"
  MOCK_BIN="$TEST_TMP/bin"
  mkdir -p "$MOCK_BIN"

  export CALL_LOG="$TEST_TMP/calls.log"
  : > "$CALL_LOG"

  export STATE_LAYOUTS="$TEST_TMP/layouts"
  export STATE_INDEX="$TEST_TMP/index"
  printf 'us\n' > "$STATE_LAYOUTS"
  printf '0\n' > "$STATE_INDEX"

  cat > "$MOCK_BIN/hyprctl" <<'EOS'
#!/usr/bin/env bash
printf 'hyprctl %s\n' "$*" >> "${CALL_LOG:-/dev/null}"

layouts="$(cat "${STATE_LAYOUTS:-}")"
index="$(cat "${STATE_INDEX:-}")"
index="${index:-0}"

# Handle devices query
if [[ "${1:-}" == "devices" && "${2:-}" == "-j" ]] || [[ "${1:-}" == "-j" && "${2:-}" == "devices" ]]; then
  cat <<JSON
{
  "keyboards": [
    {
      "address": "0x1111",
      "name": "test-keyboard",
      "rules": "",
      "model": "pc105",
      "layout": "${layouts}",
      "variant": "",
      "options": "",
      "active_layout_index": ${index},
      "active_keymap": "Test Layout",
      "capsLock": false,
      "numLock": true,
      "main": true
    }
  ]
}
JSON
  exit 0
fi

# Handle getoption input:kb_layout
if [[ "${1:-}" == "-j" && "${2:-}" == "getoption" && "${3:-}" == "input:kb_layout" ]] || \
   [[ "${1:-}" == "getoption" && "${2:-}" == "input:kb_layout" && "${3:-}" == "-j" ]]; then
  cat <<JSON
{
  "option": "input:kb_layout",
  "str": "${layouts}",
  "set": true
}
JSON
  exit 0
fi

# Handle switchxkblayout <device> <index>
if [[ "${1:-}" == "switchxkblayout" ]]; then
  target_idx="${3:-}"
  if [[ -n "$target_idx" && -f "${STATE_INDEX:-}" ]]; then
    printf '%s\n' "$target_idx" > "$STATE_INDEX"
  fi
  printf 'ok\n'
  exit 0
fi

# Handle activewindow query
if [[ "${1:-}" == "activewindow" && "${2:-}" == "-j" ]] || [[ "${1:-}" == "-j" && "${2:-}" == "activewindow" ]]; then
  printf '{"address":"0x5678","class":"kitty","title":"terminal"}\n'
  exit 0
fi

exit 0
EOS
  chmod +x "$MOCK_BIN/hyprctl"

  # Mock notify-send
  cat > "$MOCK_BIN/notify-send" <<'EOS'
#!/usr/bin/env bash
printf 'notify-send %s\n' "$*" >> "${CALL_LOG:-/dev/null}"
exit 0
EOS
  chmod +x "$MOCK_BIN/notify-send"

  export PATH="$MOCK_BIN:$PATH"
  export HYPRLAND_INSTANCE_SIGNATURE="test_kb_$$"
  export XDG_CONFIG_HOME="$TEST_TMP/config"
  mkdir -p "$XDG_CONFIG_HOME/hypr/UserConfigs"
}

cleanup_mock_env() {
  if [[ -n "${TEST_TMP:-}" && -d "$TEST_TMP" ]]; then
    rm -rf "$TEST_TMP"
  fi
}

trap cleanup_mock_env EXIT

setup_mock_env

# ---------------------------------------------------------------------------
# Test 1: Single layout defined ("us")
# - Switching must be inactive
# - hyprctl switchxkblayout must NOT be called
# - notify-send must NOT be called
# - Exit status must be 0
# ---------------------------------------------------------------------------
printf 'us\n' > "$STATE_LAYOUTS"
printf '0\n' > "$STATE_INDEX"
: > "$CALL_LOG"

output="$(bash "$KB_SCRIPT" switch 2>&1)"
status=$?

it "KeyboardLayout switch exits cleanly with 1 layout"
assert_status 0 "$status" && pass_msg

it "no switchxkblayout called for single layout"
assert_not_contains "$CALL_LOG" "switchxkblayout" && pass_msg

it "no notify-send called for single layout"
assert_not_contains "$CALL_LOG" "notify-send" && pass_msg

it "output indicates layout change is inactive"
assert_contains "$output" "inactive" && pass_msg

# ---------------------------------------------------------------------------
# Test 2: Status check with single layout
# - Reports current layout without switching or notifying
# ---------------------------------------------------------------------------
: > "$CALL_LOG"
status_out="$(bash "$KB_SCRIPT" status 2>&1)"
assert_eq "status check returns 'us'" "us" "$status_out"

it "status check does not call switchxkblayout"
assert_not_contains "$CALL_LOG" "switchxkblayout" && pass_msg

it "status check does not call notify-send"
assert_not_contains "$CALL_LOG" "notify-send" && pass_msg

# ---------------------------------------------------------------------------
# Test 3: 2nd safe keyboard layout configured ("us,es")
# - Active index is 0 ("us")
# - Must switch to 2nd layout (index 1 -> "es")
# - hyprctl switchxkblayout MUST be called with index 1
# - notify-send MUST be called displaying "es"
# ---------------------------------------------------------------------------
printf 'us,es\n' > "$STATE_LAYOUTS"
printf '0\n' > "$STATE_INDEX"
: > "$CALL_LOG"

output2="$(bash "$KB_SCRIPT" switch 2>&1)"
status2=$?

it "KeyboardLayout switch exits cleanly with 2 layouts"
assert_status 0 "$status2" && pass_msg

it "switches to 2nd safe layout index 1"
assert_contains "$CALL_LOG" "switchxkblayout test-keyboard 1" && pass_msg

it "notification sent for 2nd safe layout"
assert_contains "$CALL_LOG" "notify-send" && pass_msg

it "notification content includes 2nd layout 'es'"
assert_contains "$CALL_LOG" "es" && pass_msg

# ---------------------------------------------------------------------------
# Test 4: 2nd safe keyboard layout at index 1 ("es")
# - Switching from index 1 wraps back to index 0 ("us")
# - hyprctl switchxkblayout MUST be called with index 0
# - notify-send MUST be called displaying "us"
# ---------------------------------------------------------------------------
printf 'us,es\n' > "$STATE_LAYOUTS"
printf '1\n' > "$STATE_INDEX"
: > "$CALL_LOG"

output3="$(bash "$KB_SCRIPT" switch 2>&1)"
status3=$?

it "KeyboardLayout switch wraps cleanly from index 1 to 0"
assert_status 0 "$status3" && pass_msg

it "wraps to layout index 0"
assert_contains "$CALL_LOG" "switchxkblayout test-keyboard 0" && pass_msg

it "notification sent on wrap back to 1st layout"
assert_contains "$CALL_LOG" "notify-send" && pass_msg

it "notification content includes layout 'us'"
assert_contains "$CALL_LOG" "us" && pass_msg

# ---------------------------------------------------------------------------
# Test 5: Tak0-Per-Window-Switch with single layout defined ("us")
# - Must be inactive: no switch and no notification
# ---------------------------------------------------------------------------
printf 'us\n' > "$STATE_LAYOUTS"
printf '0\n' > "$STATE_INDEX"
: > "$CALL_LOG"

output_p1="$(bash "$PER_WIN_SCRIPT" toggle 2>&1)"
status_p1=$?

it "Tak0-Per-Window-Switch toggle exits cleanly with 1 layout"
assert_status 0 "$status_p1" && pass_msg

it "Tak0-Per-Window-Switch does not switch with 1 layout"
assert_not_contains "$CALL_LOG" "switchxkblayout" && pass_msg

it "Tak0-Per-Window-Switch does not notify with 1 layout"
assert_not_contains "$CALL_LOG" "notify-send" && pass_msg

it "Tak0 output indicates layout change is inactive"
assert_contains "$output_p1" "inactive" && pass_msg

# ---------------------------------------------------------------------------
# Test 6: Tak0-Per-Window-Switch with 2nd safe layout defined ("us,es")
# - Must switch layout and send notification
# ---------------------------------------------------------------------------
printf 'us,es\n' > "$STATE_LAYOUTS"
printf '0\n' > "$STATE_INDEX"
: > "$CALL_LOG"

output_p2="$(bash "$PER_WIN_SCRIPT" toggle 2>&1)"
status_p2=$?

it "Tak0-Per-Window-Switch toggle exits cleanly with 2 layouts"
assert_status 0 "$status_p2" && pass_msg

it "Tak0 switches layout when 2 layouts defined"
assert_contains "$CALL_LOG" "switchxkblayout" && pass_msg

it "Tak0 sends notification when 2 layouts defined"
assert_contains "$CALL_LOG" "notify-send" && pass_msg

summary "test-keyboard-layout"
