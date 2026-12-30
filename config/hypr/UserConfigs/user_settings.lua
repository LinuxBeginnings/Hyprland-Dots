-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================
-- User settings overrides template.
-- Add your personal hl.config(...) values here.

hl.config({
  input = {
    kb_layout = "us",
    kb_variant = "",
    kb_model = "",
    kb_options = "",
    kb_rules = "",
    repeat_rate = 50,
    repeat_delay = 300,
    sensitivity = 0,
    numlock_by_default = true,
    left_handed = false,
    follow_mouse = 1,
    float_switch_override_focus = false,
    touchpad = {
      disable_while_typing = true,
      natural_scroll = true,
      clickfinger_behavior = false,
      middle_button_emulation = false,
      tap_to_click = true,
      drag_lock = false,
    },
    touchdevice = {
      enabled = true,
    },
    tablet = {
      transform = 0,
      left_handed = 0,
    },
  },
})

-- Multi-language example:
-- NOTE: If specifying multiple layouts in kb_layout, kb_variant must have matching
-- comma separators (e.g. kb_layout = "fr,de", kb_variant = "azerty," or kb_variant = "").
--
-- hl.config({
--   input = {
--     kb_layout = "fr,de",
--     kb_variant = "azerty,",
--     kb_options = "grp:alt_shift_toggle",
--   },
--   misc = {
--     focus_on_activate = true,
--   },
-- })

-- Window gaps, border size and the other `general`/`decoration` keys live in
-- UserConfigs/user_decorations.lua, which is loaded after this file. A
-- `general` table here would be overwritten when that file is applied.

-- Disable cursor being centered when swap workspaces
--
-- hl.config({
-- 	cursor = {
-- 		no_warps = true,
-- 		warp_on_change_workspace = 0,
-- 	},
-- })

-- Fullscreen video blanks the screen for a few seconds (2K and above)
--
-- A fullscreen video could leave the display blank for several seconds before
-- the picture settled. Nothing was crashing: the display was renegotiating its
-- picture mode, and Hyprland asks it to in two ways. It reports what is on
-- screen, which lets the monitor switch its own profile, and it switches into
-- HDR mode when a fullscreen app is HDR.
--
-- Both options below turn one of those off, and each costs a feature, so
-- neither ships enabled. Uncomment the block to opt in for this machine.
--
--   render.send_content_type = false   stops the monitor profile autoswitch
--   render.cm_auto_hdr       = 0       stops automatic HDR switching
--
-- On an HDR display, `cm_auto_hdr` is the one worth keeping. Set only
-- `send_content_type` first: that is the narrower of the two, because it stops
-- the profile switch without giving up HDR mode.
--
-- `render.direct_scanout` and `misc.vrr` are already 0 by default, so there is
-- nothing to set for them here.
--
-- Easiest: run scripts/Toggle-FullScreen-delay.sh. It uncomments the block
-- below - or adds it if it is missing - and reloads Hyprland. `--disable`
-- comments it back out, which is what to run after a hardware change such as a
-- new HDR display. See docs/HOWTO-fix-fullscreen-delay.md.
--
-- The block between the two sentinels is managed by that script and is rewritten
-- on every run. Uncomment it by hand instead if you prefer; the sentinels are
-- only there so the script can find it again.
--
-- kooldots: fullscreen-delay begin
-- hl.config({
--   render = {
--     send_content_type = false,
--     cm_auto_hdr = 0,
--   },
-- })
-- kooldots: fullscreen-delay end
