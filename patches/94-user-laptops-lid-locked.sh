#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Patch: makes the lid switch binds in an installed UserConfigs/user_laptops.lua
# fire while the session is locked.
#
# Hyprland drops every bind that is not `locked` while a session lock (hyprlock)
# is active. The lid binds were registered without it, so:
#
#   * Lid opened at the lock screen: the lid-open bind is dropped and the
#     internal panel stays dark. The common case is waking from a suspend,
#     since hypridle's before_sleep_cmd locks the session before it sleeps.
#     With no external monitor, hyprlock then has no visible screen at all.
#   * Lid closed at the lock screen (docked, idle lock): the close bind is
#     dropped, and the panel stays on behind the closed lid.
#
# The fix is `{ locked = true }` on both binds. Lid handling is not an input a
# lock screen needs to guard, so the binds have no reason to stop at the lock.
#
# copy.sh only adds missing UserConfigs templates (existing files are protected),
# so an install that already shipped user_laptops.lua would keep the unlocked
# binds forever. This patch changes only the closing line of each lid bind, from
# `end)` to `end, { locked = true })`. It recognises any function-bodied bind on
# `switch:on:Lid Switch` / `switch:off:Lid Switch` written at column 0, so a
# hand-edited body (e.g. a direct `hl.monitor(...)`) is fixed too. It also adds
# the template's explanatory comment under `-- Lid switch triggers`, so a patched
# shipped template and a fresh one agree byte for byte.
#
# A bind in any other shape (one-line, options already present) is left alone
# and reported, rather than guessed at. Content-idempotent: a locked bind no
# longer ends in a bare `end)`, so a second run finds nothing to change.

# shellcheck source=./lib.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

TARGET="$(patch_hypr_dir)/UserConfigs/user_laptops.lua"

if [ ! -f "$TARGET" ]; then
  patch_log "user_laptops.lua not installed; skipping"
  exit 0
fi

if ! grep -qE '^[[:space:]]*hl\.bind\("switch:(on|off):Lid Switch"' "$TARGET" 2>/dev/null; then
  patch_log "user_laptops.lua binds no lid switch; nothing to do"
  exit 0
fi

workdir="$(mktemp -d "${TMPDIR:-/tmp}/kooldots-patch-94.XXXXXX")" || exit 1
out="$workdir/patched.lua"
report="$workdir/report"

# The comment has to stay byte-identical to the repo's UserConfigs/user_laptops.lua.
awk -v report="$report" '
  BEGIN {
    c1 = "-- `locked = true`: Hyprland drops binds without it while the session is locked,"
    c2 = "-- so a lid opened at the lock screen (e.g. on wake from suspend) left the panel"
    c3 = "-- dark, and a lid closed at the lock screen left it on behind the lid."
  }
  { n++; L[n] = $0 }
  END {
    changed = 0; other = 0; pending = 0
    for (i = 1; i <= n; i++) {
      line = L[i]

      if (line == "-- Lid switch triggers" && L[i+1] != c1) {
        print line; print c1; print c2; print c3
        continue
      }

      if (line ~ /^hl\.bind\("switch:(on|off):Lid Switch", function\(\)[[:space:]]*$/) {
        pending = 1
        print line
        continue
      }
      if (line ~ /^[[:space:]]*hl\.bind\("switch:(on|off):Lid Switch"/) {
        # One-line or indented bind: not a shape this patch rewrites.
        if (line !~ /locked[[:space:]]*=[[:space:]]*true/) other++
        print line
        continue
      }

      if (pending) {
        if (line ~ /^end\)[[:space:]]*$/) {
          print "end, { locked = true })"
          changed++
          pending = 0
          continue
        }
        if (line ~ /^end,/) {
          # Options already present: locked or not, leave them to the user.
          if (line !~ /locked[[:space:]]*=[[:space:]]*true/) other++
          pending = 0
        } else if (line ~ /^[^[:space:]]/ && line !~ /^--/) {
          # A column-0 statement before the closing line: unexpected shape.
          other++
          pending = 0
        }
      }
      print line
    }
    if (pending) other++
    printf "%d %d\n", changed, other > report
  }
' "$TARGET" >"$out" || {
  patch_log "user_laptops.lua could not be read; left unchanged"
  rm -rf "$workdir"
  exit 0
}

read -r changed other <"$report"

if [ "$changed" -eq 0 ]; then
  if [ "$other" -gt 0 ]; then
    patch_log "user_laptops.lua has lid binds in a shape this patch does not rewrite; add { locked = true } to them by hand"
  else
    patch_log "user_laptops.lua lid binds are already locked; nothing to do"
  fi
  rm -rf "$workdir"
  exit 0
fi

# Sanity check before writing: the binds are still there, and every line this
# patch wrote closes one of them.
if [ "$(grep -cE '^hl\.bind\("switch:(on|off):Lid Switch"' "$out")" -ne "$(grep -cE '^hl\.bind\("switch:(on|off):Lid Switch"' "$TARGET")" ] ||
  [ "$(grep -c '^end, { locked = true })$' "$out")" -lt "$changed" ]; then
  patch_log "user_laptops.lua did not match the expected layout; left unchanged"
  rm -rf "$workdir"
  exit 1
fi

cat "$out" >"$TARGET"
rm -rf "$workdir"
if [ "$other" -gt 0 ]; then
  patch_log "user_laptops.lua: $changed lid bind(s) now fire while locked; others need { locked = true } by hand"
else
  patch_log "user_laptops.lua lid binds now fire while the session is locked"
fi
exit 0
