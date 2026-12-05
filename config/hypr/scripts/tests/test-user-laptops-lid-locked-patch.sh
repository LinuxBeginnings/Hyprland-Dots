#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   Tests for patches/94-user-laptops-lid-locked.sh, the patch that adds
#   `{ locked = true }` to the lid switch binds of an installed
#   UserConfigs/user_laptops.lua.
#
#   Hyprland drops binds that are not `locked` while hyprlock holds the session.
#   hypridle locks before suspend, so the lid-open bind was dropped on wake and
#   the internal panel stayed dark. copy.sh only ADDS missing UserConfigs files,
#   so the template fix never reaches an existing install without the patch.
#
#   What is checked here is that a patched pre-fix template is byte-identical to
#   the shipped one, that a hand-edited bind body is fixed too and the flag
#   actually reaches hl.bind, that it is content-idempotent, and that shapes it
#   does not know are left alone.
# No `set -e`: the assertion helpers return non-zero on failure, and exiting on
# the first one would hide every later check in the run.
set -uo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"

# lib_test.sh sets SCRIPT_DIR to the scripts directory; the patches live at the
# repo root, three levels up.
PATCH_DIR="$SCRIPT_DIR/../../../patches"
PATCH="$PATCH_DIR/94-user-laptops-lid-locked.sh"
TEMPLATE="$SCRIPT_DIR/../UserConfigs/user_laptops.lua"
WORK="$(mktemp -d)"; trap 'rm -rf -- "$WORK"' EXIT

# patches/ is repo-side and is not installed with config/hypr, so running from
# ~/.config/hypr/scripts/tests finds nothing to test. Say so and report clean.
if [[ ! -d $PATCH_DIR ]]; then
  it "the installer patches are not present here (repo-only test)"
  pass_msg
  summary "test-user-laptops-lid-locked-patch"
  exit 0
fi

HOME_DIR="$WORK/home"
UC="$HOME_DIR/hypr/UserConfigs"
TARGET="$UC/user_laptops.lua"

run_patch() {  # [config-home]
  env KOOLDOTS_CONFIG_HOME="${1:-$HOME_DIR}" KOOLDOTS_LOG="$WORK/patch.log" bash "$PATCH"
}

# The shipped template as it was before the fix, derived from the real file so
# a later edit elsewhere in it does not make this test stale: drop the comment
# the fix added and put the bare `end)` back on both lid binds.
seed_prefix_template() {
  rm -rf "$HOME_DIR"
  mkdir -p "$UC"
  awk '
    /^-- `locked = true`: Hyprland drops binds without it/ { skip = 3 }
    skip > 0 { skip--; next }
    $0 == "end, { locked = true })" { print "end)"; next }
    { print }
  ' "$TEMPLATE" >"$TARGET"
}

# A hand-edited file: the shape a user gets from the commented examples at the
# top of the template, with the panel switched directly instead of through
# apply_laptop_monitor_layout().
seed_hand_edited() {
  rm -rf "$HOME_DIR"
  mkdir -p "$UC"
  cat >"$TARGET" <<'LUA'
-- Lid close: remove laptop panel from layout
hl.bind("switch:on:Lid Switch", function()
  hl.monitor({ output = "eDP-1", disabled = true })
end)

-- Lid open: restore laptop panel
hl.bind("switch:off:Lid Switch", function()
  hl.monitor({ output = "eDP-1", disabled = false })
end)

-- The user's own bind, not a lid switch: must not be touched.
hl.bind("SUPER + F1", function()
  hl.monitor({ output = "eDP-1", disabled = false })
end)
LUA
}

# dofile the target under a stub `hl` and report each bind with its locked flag.
lua_binds() {  # <target> <log>
  cat >"$WORK/driver.lua" <<'LUA'
local out = {}
hl = {
  bind = function(key, _, opts)
    out[#out + 1] = "bind " .. key .. " locked=" .. tostring(opts and opts.locked or false)
  end,
  monitor = function() out[#out + 1] = "monitor-at-load" end,
}
local ok, err = pcall(dofile, os.getenv("KOOLDOTS_TEST_TARGET"))
local f = assert(io.open(os.getenv("KOOLDOTS_TEST_LOG"), "w"))
f:write("load " .. tostring(ok) .. " " .. tostring(err) .. "\n")
for _, line in ipairs(out) do f:write(line .. "\n") end
f:close()
LUA
  env KOOLDOTS_TEST_TARGET="$1" KOOLDOTS_TEST_LOG="$2" lua "$WORK/driver.lua"
}

parses() {  # <file>
  if command -v luac >/dev/null 2>&1; then
    luac -p "$1" >/dev/null 2>&1
  else
    return 0
  fi
}

# --- the shipped template ---------------------------------------------------
it "the shipped template locks both lid binds"
assert_count 2 "$TEMPLATE" 'end, { locked = true })' && pass_msg

it "the shipped template parses"
parses "$TEMPLATE" && pass_msg || fail "luac rejected the shipped template"

# --- pre-fix template -------------------------------------------------------
seed_prefix_template
it "the derived pre-fix template has unlocked lid binds"
assert_count 0 "$TARGET" 'locked = true' && pass_msg

it "the patch runs cleanly on a pre-fix template"
run_patch >/dev/null 2>&1 && pass_msg || fail "the patch exited non-zero"

assert_eq "a patched pre-fix template is byte-identical to the shipped one" \
  "$(cat "$TEMPLATE")" "$(cat "$TARGET")"

# --- idempotency ------------------------------------------------------------
before="$(cat "$TARGET")"
it "a second run changes nothing"
run_patch >/dev/null 2>&1 && pass_msg || fail "the second run exited non-zero"
assert_eq "the file is byte-identical after a second run" "$before" "$(cat "$TARGET")"

# --- hand-edited bodies -----------------------------------------------------
seed_hand_edited
it "the patch runs cleanly on a hand-edited file"
run_patch >/dev/null 2>&1 && pass_msg || fail "the patch exited non-zero"

it "both lid binds are locked, and only those"
assert_count 2 "$TARGET" 'end, { locked = true })' &&
  assert_count 1 "$TARGET" 'end)' && pass_msg

it "the user's bind bodies survive"
assert_contains "$TARGET" 'hl.monitor({ output = "eDP-1", disabled = true })' "lid close body" &&
  assert_contains "$TARGET" 'hl.bind("SUPER + F1", function()' "user bind" && pass_msg

it "the comment is only added where the template's anchor line exists"
assert_not_contains "$TARGET" 'Hyprland drops binds without it' && pass_msg

it "the patched file parses"
parses "$TARGET" && pass_msg || fail "luac rejected the patched file"

# The point of the patch: the third argument reaches hl.bind with locked = true.
it "the flag reaches hl.bind for both lid switches, not for the user's bind"
if command -v lua >/dev/null 2>&1; then
  if lua_binds "$TARGET" "$WORK/binds.log" &&
    grep -q '^load true' "$WORK/binds.log" &&
    grep -qx 'bind switch:on:Lid Switch locked=true' "$WORK/binds.log" &&
    grep -qx 'bind switch:off:Lid Switch locked=true' "$WORK/binds.log" &&
    grep -qx 'bind SUPER + F1 locked=false' "$WORK/binds.log" &&
    ! grep -q 'monitor-at-load' "$WORK/binds.log"; then
    pass_msg
  else
    fail "unexpected binds: $(tr '\n' ';' <"$WORK/binds.log" 2>/dev/null)"
  fi
else
  pass_msg
fi

before="$(cat "$TARGET")"
it "a second run on the hand-edited file changes nothing"
run_patch >/dev/null 2>&1 && pass_msg || fail "the second run exited non-zero"
assert_eq "the hand-edited file is byte-identical after a second run" "$before" "$(cat "$TARGET")"

# --- shapes the patch does not rewrite --------------------------------------
mkdir -p "$WORK/oneline/hypr/UserConfigs"
cat >"$WORK/oneline/hypr/UserConfigs/user_laptops.lua" <<'LUA'
hl.bind("switch:on:Lid Switch", hl.dsp.exec_cmd("LidSwitch.sh close"))
hl.bind("switch:off:Lid Switch", function()
  hl.monitor({ output = "eDP-1", disabled = false })
end, { description = "lid open" })
LUA
cp "$WORK/oneline/hypr/UserConfigs/user_laptops.lua" "$WORK/oneline/before.lua"
it "one-line binds and binds with options are left alone"
run_patch "$WORK/oneline" >/dev/null 2>&1 && pass_msg || fail "must exit 0"
assert_eq "the file is untouched" "$(cat "$WORK/oneline/before.lua")" \
  "$(cat "$WORK/oneline/hypr/UserConfigs/user_laptops.lua")"

it "the user is told to add the flag by hand"
assert_contains "$WORK/patch.log" 'by hand' && pass_msg

# --- no lid binds -----------------------------------------------------------
mkdir -p "$WORK/nolid/hypr/UserConfigs"
printf '%s\n' '-- No lid handling here.' 'hl.monitor({ output = "eDP-1", mode = "preferred" })' \
  >"$WORK/nolid/hypr/UserConfigs/user_laptops.lua"
cp "$WORK/nolid/hypr/UserConfigs/user_laptops.lua" "$WORK/nolid/before.lua"
it "a file without lid binds is left alone"
run_patch "$WORK/nolid" >/dev/null 2>&1 && pass_msg || fail "must exit 0"
assert_eq "the file without lid binds is untouched" "$(cat "$WORK/nolid/before.lua")" \
  "$(cat "$WORK/nolid/hypr/UserConfigs/user_laptops.lua")"

# --- skip cleanly -----------------------------------------------------------
mkdir -p "$WORK/empty"
it "a missing target is skipped cleanly"
run_patch "$WORK/empty" >/dev/null 2>&1 && pass_msg || fail "must exit 0 with nothing to patch"

it "nothing is created for an install that is not there"
if [[ -e "$WORK/empty/hypr" ]]; then fail "it created files for an install that is not there"; else pass_msg; fi

summary "test-user-laptops-lid-locked-patch"
