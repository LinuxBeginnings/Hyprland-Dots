-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================

-- Converted from:
-- - config/hypr/configs/SystemSettings.conf
-- - config/hypr/UserConfigs/UserSettings.conf (currently empty)

local scriptsDir = "$HOME/.config/hypr/scripts"

hl.config({
  dwindle = {
    preserve_split = true,
    smart_resizing = true,
    use_active_for_splits = true,
    smart_split = false,
    default_split_ratio = 1.0,
    split_bias = 0,
    precise_mouse_move = false,
    -- `special_scale_factor` is deprecated on Hyprland 0.57 and is flagged by
    -- `hyprctl deprecated-config`. The special workspace is inset with a
    -- workspace rule instead; see lua/workspaces.lua.
  },
})

hl.config({
  master = {
    new_status = "slave",
    new_on_top = false,
    new_on_active = "none",
    orientation = "left",
    mfact = 0.55,
    slave_count_for_center_master = 2,
    center_master_fallback = "left",
    smart_resizing = true,
    drop_at_cursor = true,
    always_keep_position = false,
  },
})

hl.config({
  scrolling = {
    column_width = 0.80,
    fullscreen_on_one_column = true,
    direction = "right",
    follow_focus = true,
  },
})

hl.config({
  general = {
    resize_on_border = true,
    layout = "dwindle",
  },
})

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

hl.config({
  gestures = {
    workspace_swipe_distance = 300,
    workspace_swipe_touch = false,
    workspace_swipe_invert = true,
    workspace_swipe_min_speed_to_force = 30,
    workspace_swipe_cancel_ratio = 0.5,
    workspace_swipe_create_new = true,
    workspace_swipe_direction_lock = true,
    workspace_swipe_forever = false,
    workspace_swipe_use_r = false,
    close_max_timeout = 100,
  },
})

local function safe_gesture(spec)
  if hl and hl.gesture then
    local ok, err = pcall(hl.gesture, spec)
    if not ok and err and not tostring(err):find("overshadowed", 1, true) then
      print("[WARN] Failed to register gesture: " .. tostring(err))
    end
  end
end

-- Cursor zoom helpers.
--
-- These gestures used `io.popen("hyprctl getoption cursor:zoom_factor")` and
-- `hl.dsp.exec_cmd("hyprctl keyword cursor:zoom_factor ...")`. io.popen blocks
-- the compositor's Lua VM for the whole round trip (hyprctl plus awk), so the
-- swipe stalled the session, and `hyprctl keyword` is the legacy hyprlang form.
-- Both are a single in-process hl.* call now, matching the mouse-wheel zoom
-- binds in configs/system_keybinds.lua.
local ZOOM_STEP = 1.5
local ZOOM_MIN = 1.0
local ZOOM_MAX = 16.0

local function zoom_factor()
  local factor = hl and hl.get_config and (hl.get_config("cursor.zoom_factor") or hl.get_config("cursor:zoom_factor"))

  if type(factor) ~= "number" then
    factor = ZOOM_MIN
  end
  if factor < ZOOM_MIN then
    factor = ZOOM_MIN
  end

  return factor
end

local function set_zoom(factor)
  if type(factor) ~= "number" then
    return
  end
  if factor < ZOOM_MIN then
    factor = ZOOM_MIN
  elseif factor > ZOOM_MAX then
    factor = ZOOM_MAX
  end

  if hl and hl.config then
    hl.config({ cursor = { zoom_factor = factor } })
  end
end

-- 3-finger horizontal swipe -> workspace switch
safe_gesture({
  fingers = 3,
  direction = "horizontal",
  action = "workspace",
})

-- 3-finger swipe up -> zoom in
safe_gesture({
  fingers = 3,
  direction = "up",
  action = function()
    set_zoom(zoom_factor() * ZOOM_STEP)
  end,
})

-- 3-finger swipe down -> zoom out
safe_gesture({
  fingers = 3,
  direction = "down",
  action = function()
    set_zoom(zoom_factor() / ZOOM_STEP)
  end,
})

-- 4-finger swipe up -> desktop overview
safe_gesture({
  fingers = 4,
  direction = "up",
  action = function()
    hl.dispatch(hl.dsp.exec_cmd("$HOME/.config/hypr/scripts/OverviewToggle.sh"))
  end,
})

-- 4-finger swipe down -> toggle window floating
safe_gesture({
  fingers = 4,
  direction = "down",
  action = "float",
})

hl.config({
  ecosystem = {
    -- Hyprland's two nagware banners: the new-version notice on start and the
    -- request for support. Both ship disabled; set either to false to show it.
    no_update_news = true,
    no_donation_nag = true,
  },
})

hl.config({
  misc = {
    force_default_wallpaper = 0,
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    -- Setting vrr 0, issues with MPV/VLC at fullscreen
    -- vrr 0, disable, vrr 1, always on, vrr 2, on at full screen
    vrr = 0,
    mouse_move_enables_dpms = true,
    enable_swallow = false,
    swallow_regex = "^(kitty)$",
    focus_on_activate = false,
    initial_workspace_tracking = 0,
    middle_click_paste = false,
    enable_anr_dialog = true,
    anr_missed_pings = 15,
    allow_session_lock_restore = true,
    on_focus_under_fullscreen = 1,
  },
})

hl.config({
  binds = {
    workspace_back_and_forth = true,
    allow_workspace_cycles = true,
    pass_mouse_when_bound = false,
  },
})

hl.config({
  xwayland = {
    enabled = true,
    force_zero_scaling = true,
  },
})

hl.config({
  render = {
    direct_scanout = 0,
  },
})

-- Config options ship with the compositor, not with the dots. `quirks:` is
-- Hyprland 0.57 and 0.56 is still supported, so the option is written only when
-- the running build answers for it: hl.get_config returns nil for a key the
-- build does not have. Same probe as lua/user_decorations_helper.lua.
local function has_config_option(key)
  if type(hl) ~= "table" or type(hl.get_config) ~= "function" then
    return false
  end

  local ok, value = pcall(hl.get_config, key)
  return ok and value ~= nil
end

-- Advertise the renderer's full dmabuf format list, not just the formats the
-- display can scan out. The default (true) narrows the list to the display's
-- scanout set; on virtio-gpu that is XRGB8888 only, so clients that need an
-- alpha config find no matching EGLConfig. kitty (GLFW asks for
-- EGL_ALPHA_SIZE 8) then fails with "EGL: No EGLConfigs returned".
if has_config_option("quirks.skip_non_kms_dmabuf_formats") then
  hl.config({
    quirks = {
      skip_non_kms_dmabuf_formats = false,
    },
  })
end

hl.config({
  cursor = {
    sync_gsettings_theme = true,
    no_hardware_cursors =        1,
    enable_hyprcursor = true,
    warp_on_change_workspace = 2,
    no_warps = true,
    no_break_fs_vrr = false,
    min_refresh_rate = 24,
    hotspot_padding = 1,
    inactive_timeout = 0,
    default_monitor = "",
    zoom_factor = 1.0,
    zoom_rigid = false,
    zoom_detached_camera = true,
    hide_on_key_press = true,
    hide_on_touch = false,
    hide_on_tablet = false,
    use_cpu_buffer = false,
  },
})
