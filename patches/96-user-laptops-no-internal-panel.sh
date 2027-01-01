#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Patch: makes an installed UserConfigs/user_laptops.lua stand down on desktop
# systems that have no internal panel (eDP / LVDS / DSI).
#
# detect_internal_monitor() previously returned FALLBACK_INTERNAL ("eDP-1")
# when no internal panel was connected. On a desktop with multiple external
# monitors (e.g. HDMI-A-3 + DP-2), apply_laptop_monitor_layout() then ran on
# every config reload and monitor event, issued a bogus hl.monitor({ output =
# "eDP-1", ... }) rule, and re-applied every external monitor with
# `{ output = ext_name, mode = "preferred", position = "auto", scale = "auto" }`
# whenever UserConfigs/monitors.lua was empty - overriding arrangements made in
# nwg-displays and triggering overlapping-monitor / invalid-config warnings.
#
# With this fix, detect_internal_monitor() returns nil when no internal panel
# is present, and apply_laptop_monitor_layout() returns immediately.
#
# copy.sh only adds missing UserConfigs templates (existing files are
# protected), so an install that already shipped user_laptops.lua would keep
# the old fallback forever. This patch rewrites only those two lines and is
# content-idempotent.

# shellcheck source=./lib.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

TARGET="$(patch_hypr_dir)/UserConfigs/user_laptops.lua"

if [ ! -f "$TARGET" ]; then
  patch_log "user_laptops.lua not installed; skipping"
  exit 0
fi

if grep -q 'if not internal then' "$TARGET" 2>/dev/null; then
  patch_log "user_laptops.lua already stands down when no internal panel is connected; nothing to do"
  exit 0
fi

workdir="$(mktemp -d "${TMPDIR:-/tmp}/kooldots-patch-96.XXXXXX")" || exit 1
out="$workdir/patched.lua"

awk '
  { n++; L[n] = $0 }
  END {
    fixed_detect = 0
    fixed_guard = 0
    for (i = 1; i <= n; i++) {
      if (!fixed_detect &&
          L[i]   ~ /^-- Detect the internal panel name dynamically/ &&
          L[i+1] == "local function detect_internal_monitor(connected)" &&
          L[i+2] == "  for _, name in ipairs(connected) do" &&
          L[i+3] == "    if is_internal(name) then" &&
          L[i+4] == "      return name" &&
          L[i+5] == "    end" &&
          L[i+6] == "  end" &&
          L[i+7] == "  return FALLBACK_INTERNAL" &&
          L[i+8] == "end") {
        print "-- Detect the internal panel name dynamically (nil on a desktop with none)"
        print "local function detect_internal_monitor(connected)"
        print "  for _, name in ipairs(connected) do"
        print "    if is_internal(name) then"
        print "      return name"
        print "    end"
        print "  end"
        print "  return nil"
        print "end"
        i += 8
        fixed_detect = 1
        continue
      }
      if (!fixed_guard &&
          L[i]   == "  local connected = get_connected_monitors()" &&
          L[i+1] == "  local internal = detect_internal_monitor(connected)" &&
          L[i+2] == "  local lid_closed = is_lid_closed()") {
        print L[i]
        print L[i+1]
        print "  if not internal then"
        print "    return"
        print "  end"
        print L[i+2]
        i += 2
        fixed_guard = 1
        continue
      }
      print L[i]
    }
    if (!fixed_detect || !fixed_guard) exit 3
  }
' "$TARGET" >"$out" || {
  patch_log "user_laptops.lua does not have the expected detect_internal_monitor layout; skipping"
  rm -rf "$workdir"
  exit 0
}

if ! grep -q 'if not internal then' "$out" 2>/dev/null ||
  grep -q 'return FALLBACK_INTERNAL' "$out" 2>/dev/null; then
  patch_log "user_laptops.lua did not match the expected layout; left unchanged"
  rm -rf "$workdir"
  exit 1
fi

cat "$out" >"$TARGET"
rm -rf "$workdir"
patch_log "user_laptops.lua now stands down on desktops with no internal panel"
exit 0
