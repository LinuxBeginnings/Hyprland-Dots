#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Patch: give an installed UserConfigs/user_settings.lua the commented
# fullscreen-delay block.
#
# copy.sh only ADDS missing UserConfigs files, so an install made before this
# block shipped keeps its own user_settings.lua and never sees it. The workaround
# would then be reachable only through scripts/Toggle-FullScreen-delay.sh, with
# nothing in the config to uncomment - which is what
# docs/HOWTO-fix-fullscreen-delay.md tells the user to do. This patch carries the
# block across, exactly as docs/Patching-UserConfigs.md describes.
#
# The block is COMMENTED, and that is deliberate: it must not change any
# running config. Both options it names cost a feature - auto-HDR switching and
# the monitor profile autoswitch - so the workaround stays opt-in and the user
# uncomments it when the delay is theirs to fix.
#
# Skipped when the file already carries the block - by this patch (sentinel), by
# the shipped template (its header line), or when the user has already set either
# option themselves. That last case matters: appending a second, commented copy
# over a file that already configures the option would be noise at best.

# shellcheck source=./lib.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

TARGET="$(patch_hypr_dir)/UserConfigs/user_settings.lua"

if [ ! -f "$TARGET" ]; then
  patch_log "UserConfigs/user_settings.lua is absent; nothing to patch"
  exit 0
fi

MARK='kooldots-patch: fullscreen-delay-block'
HEADER='Fullscreen video blanks the screen for a few seconds'

append_block() {
  cat >>"$TARGET" <<'LUA'

-- kooldots-patch: fullscreen-delay-block
-- Fullscreen video blanks the screen for a few seconds (2K and above).
-- Added by patches/95-fullscreen-delay-block.sh for installs that predate it.
--
-- Opening a video fullscreen could leave the display blank for several seconds
-- while it renegotiated its picture mode. Hyprland asks the display to do that
-- in two ways: it reports what is on screen, which lets the monitor switch its
-- own profile, and it switches into HDR mode when a fullscreen app is HDR.
--
-- Both options below turn one of those off. Each costs a feature, which is why
-- the block ships commented out: nothing changes until you uncomment it.
--
--   render.send_content_type = false   stops the monitor profile autoswitch
--   render.cm_auto_hdr       = 0       stops automatic HDR switching
--
-- On an HDR display, `cm_auto_hdr` is the one worth keeping. Set only
-- `send_content_type` first: it is the narrower of the two, because it stops the
-- profile switch without giving up HDR mode.
--
-- `render.direct_scanout` and `misc.vrr` are already 0 by default, so there is
-- nothing to set for them here.
--
-- Run scripts/Toggle-FullScreen-delay.sh to switch it on: it uncomments the
-- block below and reloads Hyprland. `--disable` comments it back out, which is
-- what to run after a hardware change such as a new HDR display.
--
-- The block between the sentinels is managed by that script and is rewritten on
-- every run; the sentinels are only there so it can find the block again. Edit
-- the block by hand instead if you prefer.
--
-- kooldots: fullscreen-delay begin
-- hl.config({
--   render = {
--     send_content_type = false,
--     cm_auto_hdr = 0,
--   },
-- })
-- kooldots: fullscreen-delay end
LUA
}

if grep -qF "$MARK" "$TARGET" 2>/dev/null \
  || grep -qF "$HEADER" "$TARGET" 2>/dev/null \
  || grep -qE '^[[:space:]]*send_content_type[[:space:]]*=' "$TARGET" \
  || grep -qE '^[[:space:]]*cm_auto_hdr[[:space:]]*=' "$TARGET"; then
  patch_log "UserConfigs/user_settings.lua already offers the fullscreen-delay block; nothing to do"
  exit 0
fi

append_block
patch_log "UserConfigs/user_settings.lua: appended the commented fullscreen-delay block"
patch_log "  it is inert until you uncomment it; see docs/HOWTO-fix-fullscreen-delay.md"

exit 0
