#!/usr/bin/env python3
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Settings engine for the KoolDots Control Center.
#
# Reads the shipped defaults from config/hypr/lua/{settings,decorations,animations}.lua
# and the user overrides from config/hypr/UserConfigs/{user_settings,user_decorations,
# user_animations,user_defaults}.lua, merges them, and renders edits back into a
# delimited managed block inside the matching UserConfigs file.
#
# It never runs Lua: a small structural parser reads the `hl.config({ ... })`
# tables and the `KOOLDOTS_DEFAULTS.x = ...` assignments directly, so it works on
# any supported distro with python3 alone.

import json
import os
import re
import shutil
import subprocess
import sys

MANAGED_START = "-- >>> KOOLDOTS CONTROL CENTER (managed) >>>"
MANAGED_END = "-- <<< KOOLDOTS CONTROL CENTER (managed) <<<"

TARGET_SETTINGS = "user_settings.lua"
TARGET_DECORATIONS = "user_decorations.lua"
TARGET_ANIMATIONS = "user_animations.lua"
TARGET_DEFAULTS = "user_defaults.lua"
# The environment file is deliberately not in TARGETS: that list drives the
# hl.config({...}) merge and its managed-block renderer, and an env file holds
# one hl.env(...) statement per variable instead.
TARGET_ENV = "user_env.lua"

TARGETS = [TARGET_SETTINGS, TARGET_DECORATIONS, TARGET_ANIMATIONS, TARGET_DEFAULTS]


# ------------------------------------------------------------------------------
# Paths
# ------------------------------------------------------------------------------
def config_home():
    return os.environ.get("XDG_CONFIG_HOME") or os.path.join(os.path.expanduser("~"), ".config")


def hypr_dir():
    return os.environ.get("KOOLDOTS_HYPR_DIR") or os.path.join(config_home(), "hypr")


def user_configs_dir():
    d = os.environ.get("KOOLDOTS_USER_CONFIGS")
    if d:
        return d
    candidate = os.path.join(hypr_dir(), "UserConfigs")
    if os.path.isdir(candidate):
        return candidate
    here = os.path.dirname(os.path.abspath(__file__))
    fallback = os.path.normpath(os.path.join(here, "..", "UserConfigs"))
    return fallback if os.path.isdir(fallback) else candidate


def lua_dir():
    candidate = os.path.join(hypr_dir(), "lua")
    if os.path.isdir(candidate):
        return candidate
    here = os.path.dirname(os.path.abspath(__file__))
    fallback = os.path.normpath(os.path.join(here, "..", "lua"))
    return fallback if os.path.isdir(fallback) else candidate


def waybar_dir():
    d = os.environ.get("KOOLDOTS_WAYBAR_DIR")
    if d:
        return d
    candidate = os.path.join(hypr_dir(), "waybar")
    if os.path.isdir(candidate):
        return candidate
    here = os.path.dirname(os.path.abspath(__file__))
    fallback = os.path.normpath(os.path.join(here, "..", "waybar"))
    return fallback if os.path.isdir(fallback) else candidate


def animations_dir():
    d = os.environ.get("KOOLDOTS_ANIMATIONS_DIR")
    if d:
        return d
    candidate = os.path.join(hypr_dir(), "animations")
    if os.path.isdir(candidate):
        return candidate
    here = os.path.dirname(os.path.abspath(__file__))
    fallback = os.path.normpath(os.path.join(here, "..", "animations"))
    return fallback if os.path.isdir(fallback) else candidate


def target_path(name):
    return os.path.join(user_configs_dir(), name)


def defaults_path(name):
    return os.path.join(lua_dir(), name)


# ------------------------------------------------------------------------------
# Lua subset parser
# ------------------------------------------------------------------------------
def strip_comments(text):
    """Remove --[[ ]] block comments and -- line comments (string aware)."""
    text = re.sub(r"--\[\[.*?\]\]", "", text, flags=re.S)
    out = []
    for line in text.split("\n"):
        out.append(_strip_line_comment(line))
    return "\n".join(out)


def _strip_line_comment(line):
    quote = None
    i = 0
    while i < len(line):
        c = line[i]
        if quote:
            if c == "\\":
                i += 2
                continue
            if c == quote:
                quote = None
            i += 1
            continue
        if c in "\"'":
            quote = c
            i += 1
            continue
        if c == "-" and i + 1 < len(line) and line[i + 1] == "-":
            return line[:i]
        i += 1
    return line


def _match_brace(text, start):
    """Return index just past the '}' that closes the '{' at `start`."""
    depth = 0
    quote = None
    i = start
    while i < len(text):
        c = text[i]
        if quote:
            if c == "\\":
                i += 2
                continue
            if c == quote:
                quote = None
            i += 1
            continue
        if c in "\"'":
            quote = c
        elif c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return i + 1
        i += 1
    return -1


def find_table_calls(text, func_name):
    """Yield (start, end) for every `func_name( { ... } )` first table argument."""
    results = []
    pattern = re.compile(r"\b" + re.escape(func_name) + r"\s*\(")
    for m in pattern.finditer(text):
        i = m.end()
        while i < len(text) and text[i] in " \t\r\n":
            i += 1
        if i < len(text) and text[i] == "{":
            end = _match_brace(text, i)
            if end > 0:
                results.append((i, end))
    return results


class LuaTableParser:
    def __init__(self, text):
        self.text = text
        self.pos = 0

    def parse(self, start, end):
        self.pos = start
        value, _ = self._value(end)
        return value

    def _skip(self):
        while self.pos < len(self.text) and self.text[self.pos] in " \t\r\n,;":
            self.pos += 1

    def _value(self, end):
        self._skip()
        if self.pos >= end:
            return None, end
        c = self.text[self.pos]
        if c == "{":
            return self._table(end), end
        if c in "\"'":
            return self._string(), end
        m = re.match(r"-?\d+\.\d+", self.text[self.pos:])
        if m:
            self.pos += m.end()
            return float(m.group(0)), end
        m = re.match(r"-?\d+", self.text[self.pos:])
        if m:
            self.pos += m.end()
            return int(m.group(0)), end
        m = re.match(r"[A-Za-z_][A-Za-z0-9_]*", self.text[self.pos:])
        if m:
            word = m.group(0)
            self.pos += m.end()
            if word == "true":
                return True, end
            if word == "false":
                return False, end
            if word == "nil":
                return None, end
            # A bare identifier is a variable reference (e.g. a colour constant).
            return ("__var__", word), end
        # Unknown token: advance one char to avoid an infinite loop.
        self.pos += 1
        return None, end

    def _string(self):
        quote = self.text[self.pos]
        self.pos += 1
        buf = []
        while self.pos < len(self.text):
            c = self.text[self.pos]
            if c == "\\":
                nxt = self.text[self.pos + 1] if self.pos + 1 < len(self.text) else ""
                buf.append({"n": "\n", "t": "\t", "r": "\r"}.get(nxt, nxt))
                self.pos += 2
                continue
            if c == quote:
                self.pos += 1
                break
            buf.append(c)
            self.pos += 1
        return "".join(buf)

    def _table(self, end):
        table = {}
        self.pos += 1  # consume '{'
        while self.pos < end:
            self._skip()
            if self.pos >= end:
                break
            if self.text[self.pos] == "}":
                self.pos += 1
                break
            key = self._key()
            if key is None:
                # Array-style entry: parse and discard the value.
                self._value(end)
                continue
            self._skip()
            if self.pos < len(self.text) and self.text[self.pos] == "=":
                self.pos += 1
            value, _ = self._value(end)
            table[key] = value
        return table

    def _key(self):
        self._skip()
        if self.pos >= len(self.text):
            return None
        c = self.text[self.pos]
        if c == "[":
            self.pos += 1
            self._skip()
            if self.pos < len(self.text) and self.text[self.pos] in "\"'":
                key = self._string()
            else:
                m = re.match(r"[A-Za-z0-9_.-]+", self.text[self.pos:])
                key = m.group(0) if m else None
                if m:
                    self.pos += m.end()
            self._skip()
            if self.pos < len(self.text) and self.text[self.pos] == "]":
                self.pos += 1
            return key
        m = re.match(r"[A-Za-z_][A-Za-z0-9_]*", self.text[self.pos:])
        if m:
            self.pos += m.end()
            return m.group(0)
        return None


def flatten(table, prefix=""):
    out = {}
    for k, v in table.items():
        key = f"{prefix}.{k}" if prefix else k
        if isinstance(v, dict):
            out.update(flatten(v, key))
        elif isinstance(v, tuple) and v and v[0] == "__var__":
            continue  # variable reference, not a literal
        elif v is None:
            continue
        else:
            out[key] = v
    return out


def parse_config_file(path):
    """Return the flattened key map of every hl.config({...}) call in a file."""
    if not os.path.isfile(path):
        return {}
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        text = strip_comments(f.read())
    merged = {}
    for start, end in find_table_calls(text, "hl.config"):
        parser = LuaTableParser(text)
        try:
            table = parser.parse(start, end)
        except Exception:
            continue
        if isinstance(table, dict):
            merged.update(flatten(table))
    return merged


def parse_defaults_assignments(path):
    """Parse `KOOLDOTS_DEFAULTS.<key> = <literal>` assignments."""
    out = {}
    if not os.path.isfile(path):
        return out
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        text = strip_comments(f.read())
    for m in re.finditer(r"KOOLDOTS_DEFAULTS\.([A-Za-z0-9_]+)\s*=\s*(.+)", text):
        key = m.group(1)
        if key == "Search_Engine":
            key = "search_engine"
        raw = m.group(2).strip().rstrip(";").strip()
        value = _literal(raw)
        if value is not None:
            out["KOOLDOTS_DEFAULTS." + key] = value
    return out


def _literal(raw):
    if raw in ("true", "false"):
        return raw == "true"
    m = re.match(r'^"((?:[^"\\]|\\.)*)"$', raw) or re.match(r"^'((?:[^'\\]|\\.)*)'$", raw)
    if m:
        return m.group(1).replace('\\"', '"')
    m = re.match(r"^-?\d+\.\d+$", raw)
    if m:
        return float(raw)
    m = re.match(r"^-?\d+$", raw)
    if m:
        return int(raw)
    return None


def parse_animations(path):
    """Return {leaf: {prop: value}} from hl.animation({...}) calls."""
    out = {}
    if not os.path.isfile(path):
        return out
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        text = strip_comments(f.read())
    for start, end in find_table_calls(text, "hl.animation"):
        parser = LuaTableParser(text)
        try:
            table = parser.parse(start, end)
        except Exception:
            continue
        if isinstance(table, dict) and isinstance(table.get("leaf"), str):
            leaf = table.pop("leaf")
            out[leaf] = {k: v for k, v in table.items() if not isinstance(v, dict)}
    return out


# ------------------------------------------------------------------------------
# Metadata: labels, groups, types, ranges
# ------------------------------------------------------------------------------
GROUP_TITLES = {
    "input": ("Input & Keyboard", "󰌌"),
    "touchpad": ("Touchpad & Mouse", "󰍽"),
    "gestures": ("Gestures", "󰟸"),
    "decorations": ("Decorations & Blur", "󰏘"),
    "wobble": ("Wobble Physics", "󰖲"),
    "animations": ("Animations", "󰔛"),
    "layout": ("Layouts", "󰕰"),
    "misc": ("Misc & Advanced", "󰒓"),
    "defaults": ("Default Applications", "󰊢"),
    "env": ("Environment", "\uf489"),
}

# `env` carries no rows in the settings model; the Control Center draws it from
# env-list. It is listed here so it lands in the sidebar with the other groups.
GROUP_ORDER = ["input", "touchpad", "gestures", "decorations", "wobble",
               "animations", "layout", "misc", "defaults", "env"]

ENUMS = {
    "general.layout": ["dwindle", "master", "scrolling", "monocle"],
    "scrolling.direction": ["left", "right", "up", "down"],
    "master.new_status": ["slave", "master"],
    "master.new_on_active": ["none", "before", "after"],
    "master.orientation": ["left", "right", "top", "bottom", "center"],
    "master.center_master_fallback": ["left", "right", "top", "bottom"],
    "decoration.blur.variant": ["kawase", "frost", "ripple", "drops", "water",
                                "fluid_jar", "prism", "heat_shimmer", "acrylic",
                                "aurora", "haze"],
    "misc.vrr": ["0", "1", "2"],
    "input.follow_mouse": ["0", "1", "2"],
    "cursor.warp_on_change_workspace": ["0", "1", "2"],
    "cursor.no_hardware_cursors": ["0", "1", "2"],
}

RANGES = {
    "input.repeat_rate": (1, 200, 1),
    "input.repeat_delay": (0, 2000, 10),
    "input.sensitivity": (-1.0, 1.0, 0.05),
    "input.tablet.transform": (0, 7, 1),
    "gestures.workspace_swipe_distance": (50, 1000, 10),
    "gestures.workspace_swipe_min_speed_to_force": (0, 200, 1),
    "gestures.workspace_swipe_cancel_ratio": (0.0, 1.0, 0.05),
    "gestures.close_max_timeout": (0, 1000, 10),
    "misc.anr_missed_pings": (1, 60, 1),
    "misc.on_focus_under_fullscreen": (0, 2, 1),
    "misc.force_default_wallpaper": (0, 2, 1),
    "misc.initial_workspace_tracking": (0, 2, 1),
    "dwindle.default_split_ratio": (0.1, 1.9, 0.05),
    "dwindle.split_bias": (-10, 10, 1),
    "master.mfact": (0.1, 0.9, 0.05),
    "master.slave_count_for_center_master": (0, 10, 1),
    "scrolling.column_width": (0.1, 1.0, 0.05),
    "general.border_size": (0, 20, 1),
    "general.gaps_in": (0, 60, 1),
    "general.gaps_out": (0, 60, 1),
    "decoration.rounding": (0, 40, 1),
    "decoration.active_opacity": (0.0, 1.0, 0.05),
    "decoration.inactive_opacity": (0.0, 1.0, 0.05),
    "decoration.fullscreen_opacity": (0.0, 1.0, 0.05),
    "decoration.dim_strength": (0.0, 1.0, 0.05),
    "decoration.dim_special": (0.0, 1.0, 0.05),
    "decoration.shadow.range": (0, 60, 1),
    "decoration.shadow.render_power": (1, 4, 1),
    "decoration.blur.size": (1, 20, 1),
    "decoration.blur.passes": (1, 10, 1),
    "decoration.wobble.mesh": (1, 40, 1),
    "decoration.wobble.stiffness": (1, 800, 10),
    "decoration.wobble.damping": (1, 60, 1),
    "decoration.wobble.mass": (0.1, 10.0, 0.1),
    "decoration.wobble.intensity": (0.0, 1.0, 0.05),
    "decoration.wobble.value_epsilon": (0.0, 2.0, 0.05),
    "decoration.wobble.velocity_epsilon": (0.0, 10.0, 0.5),
    "cursor.min_refresh_rate": (0, 240, 1),
    "cursor.hotspot_padding": (0, 20, 1),
    "cursor.inactive_timeout": (0.0, 60.0, 0.5),
    "cursor.zoom_factor": (1.0, 16.0, 0.5),
}

# Keys whose shipped default is not present in the lua/ files (gated options).
EXTRA_DEFAULTS = {
    "decoration.blur.variant": "kawase",
    "decoration.wobble.enabled": False,
    "decoration.wobble.mesh": 12,
    "decoration.wobble.stiffness": 200,
    "decoration.wobble.damping": 12,
    "decoration.wobble.mass": 1,
    "decoration.wobble.intensity": 0.2,
    "decoration.wobble.value_epsilon": 0.25,
    "decoration.wobble.velocity_epsilon": 2,
    "animations.enabled": True,
    "KOOLDOTS_DEFAULTS.edit": "nano",
    "KOOLDOTS_DEFAULTS.visual": "",
    "KOOLDOTS_DEFAULTS.term": "kitty",
    "KOOLDOTS_DEFAULTS.files": "thunar",
    "KOOLDOTS_DEFAULTS.search_engine": "https://www.google.com/search?q={}",
}


def parse_env_assignments(path, names):
    """Return literal `hl.env("NAME", "value")` entries for the given names."""
    out = {}
    if not os.path.isfile(path):
        return out
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        text = strip_comments(f.read())
    for m in re.finditer(
            r"hl\.env\(\s*[\"']([A-Za-z0-9_]+)[\"']\s*,\s*[\"']([^\"']*)[\"']", text):
        if m.group(1) in names:
            out[m.group(1)] = m.group(2)
    return out


def env_file_defaults():
    """EDITOR/VISUAL configured in system_env.lua and user_env.lua."""
    values = {}
    system_env = os.path.join(hypr_dir(), "configs", "system_env.lua")
    user_env = target_path("user_env.lua")
    for path in (system_env, user_env):
        values.update(parse_env_assignments(path, ("EDITOR", "VISUAL")))
    return values


def default_editor():
    """Installed fallback editor, matching Quick Settings and edit-file."""
    for name in ("nvim", "vim", "nano"):
        if shutil.which(name):
            return name
    return "nano"


def extra_defaults():
    """Shipped defaults, with editor choices resolved from the environment.

    The order matches the rest of the dotfiles: user_defaults.lua overrides
    user_env.lua, which overrides system_env.lua, which overrides the session
    environment. When none names an editor, use the first installed one.
    """
    defaults = dict(EXTRA_DEFAULTS)
    env_values = env_file_defaults()
    if "EDITOR" in env_values:
        edit = env_values["EDITOR"]
    else:
        edit = os.environ.get("EDITOR", "")
    if "VISUAL" in env_values:
        visual = env_values["VISUAL"]
    else:
        visual = os.environ.get("VISUAL", "")
    edit = edit.strip() or default_editor()
    defaults["KOOLDOTS_DEFAULTS.edit"] = edit
    defaults["KOOLDOTS_DEFAULTS.visual"] = visual.strip() or edit
    return defaults


LABELS = {
    "input.kb_layout": "Keyboard Layout(s)",
    "input.kb_variant": "Keyboard Variant",
    "input.kb_model": "Keyboard Model",
    "input.kb_options": "Keyboard Options",
    "input.kb_rules": "Keyboard Rules",
    "input.repeat_rate": "Repeat Rate (keys/s)",
    "input.repeat_delay": "Repeat Delay (ms)",
    "input.sensitivity": "Pointer Sensitivity",
    "input.numlock_by_default": "Numlock On By Default",
    "input.left_handed": "Left-Handed Mouse",
    "input.follow_mouse": "Follow Mouse Focus",
    "input.float_switch_override_focus": "Float Switch Overrides Focus",
    "input.touchpad.disable_while_typing": "Disable While Typing",
    "input.touchpad.natural_scroll": "Natural Scrolling",
    "input.touchpad.clickfinger_behavior": "Clickfinger Behavior",
    "input.touchpad.middle_button_emulation": "Middle Button Emulation",
    "input.touchpad.tap_to_click": "Tap To Click",
    "input.touchpad.drag_lock": "Drag Lock",
    "input.touchdevice.enabled": "Touch Device Enabled",
    "input.tablet.transform": "Tablet Transform",
    "input.tablet.left_handed": "Tablet Left Handed",
    "general.layout": "Active Layout",
    "general.resize_on_border": "Resize On Border",
    "general.border_size": "Border Size",
    "general.gaps_in": "Inner Gaps",
    "general.gaps_out": "Outer Gaps",
    "decoration.rounding": "Corner Rounding",
    "decoration.active_opacity": "Active Window Opacity",
    "decoration.inactive_opacity": "Inactive Window Opacity",
    "decoration.fullscreen_opacity": "Fullscreen Opacity",
    "decoration.dim_inactive": "Dim Inactive Windows",
    "decoration.dim_strength": "Dim Strength",
    "decoration.dim_special": "Dim Special Workspace",
    "decoration.shadow.enabled": "Window Shadows",
    "decoration.shadow.range": "Shadow Range",
    "decoration.shadow.render_power": "Shadow Render Power",
    "decoration.blur.enabled": "Blur Enabled",
    "decoration.blur.size": "Blur Size",
    "decoration.blur.passes": "Blur Passes",
    "decoration.blur.new_optimizations": "Blur Optimizations",
    "decoration.blur.xray": "Blur X-Ray",
    "decoration.blur.ignore_opacity": "Blur Ignore Opacity",
    "decoration.blur.special": "Blur Special Workspace",
    "decoration.blur.popups": "Blur Popups",
    "decoration.blur.variant": "Blur Variant (0.57+)",
    "decoration.wobble.enabled": "Window Wobble",
    "decoration.wobble.mesh": "Wobble Mesh",
    "decoration.wobble.stiffness": "Wobble Stiffness",
    "decoration.wobble.damping": "Wobble Damping",
    "decoration.wobble.mass": "Wobble Mass",
    "decoration.wobble.intensity": "Wobble Intensity",
    "decoration.wobble.value_epsilon": "Wobble Value Epsilon",
    "decoration.wobble.velocity_epsilon": "Wobble Velocity Epsilon",
    "animations.enabled": "Animations Enabled",
    "dwindle.preserve_split": "Preserve Split",
    "dwindle.smart_resizing": "Smart Resizing",
    "dwindle.use_active_for_splits": "Use Active For Splits",
    "dwindle.smart_split": "Smart Split",
    "dwindle.default_split_ratio": "Default Split Ratio",
    "dwindle.split_bias": "Split Bias",
    "dwindle.precise_mouse_move": "Precise Mouse Move",
    "master.new_status": "New Window Status",
    "master.new_on_top": "New On Top",
    "master.new_on_active": "New On Active",
    "master.orientation": "Master Orientation",
    "master.mfact": "Master Factor",
    "master.slave_count_for_center_master": "Slaves For Center Master",
    "master.center_master_fallback": "Center Master Fallback",
    "master.smart_resizing": "Smart Resizing",
    "master.drop_at_cursor": "Drop At Cursor",
    "master.always_keep_position": "Always Keep Position",
    "scrolling.column_width": "Column Width",
    "scrolling.fullscreen_on_one_column": "Fullscreen On One Column",
    "scrolling.direction": "Scroll Direction",
    "scrolling.follow_focus": "Follow Focus",
    "ecosystem.no_update_news": "Hide Update News Banner",
    "ecosystem.no_donation_nag": "Hide Support Request",
    "misc.disable_hyprland_logo": "Disable Hyprland Logo",
    "misc.disable_splash_rendering": "Disable Splash Rendering",
    "misc.vrr": "Variable Refresh Rate",
    "misc.mouse_move_enables_dpms": "Mouse Move Enables DPMS",
    "misc.enable_swallow": "Enable Window Swallow",
    "misc.swallow_regex": "Swallow Regex",
    "misc.focus_on_activate": "Focus On Activate",
    "misc.middle_click_paste": "Middle Click Paste",
    "misc.enable_anr_dialog": "Enable ANR Dialog",
    "misc.anr_missed_pings": "ANR Missed Pings",
    "misc.allow_session_lock_restore": "Allow Session Lock Restore",
    "misc.on_focus_under_fullscreen": "On Focus Under Fullscreen",
    "misc.force_default_wallpaper": "Force Default Wallpaper",
    "misc.initial_workspace_tracking": "Initial Workspace Tracking",
    "binds.workspace_back_and_forth": "Workspace Back And Forth",
    "binds.allow_workspace_cycles": "Allow Workspace Cycles",
    "binds.pass_mouse_when_bound": "Pass Mouse When Bound",
    "xwayland.enabled": "XWayland Enabled",
    "xwayland.force_zero_scaling": "XWayland Force Zero Scaling",
    "render.direct_scanout": "Direct Scanout",
    "cursor.sync_gsettings_theme": "Sync GSettings Theme",
    "cursor.enable_hyprcursor": "Enable Hyprcursor",
    "cursor.no_warps": "Disable Cursor Warps",
    "cursor.no_break_fs_vrr": "No Break Fullscreen VRR",
    "cursor.min_refresh_rate": "Minimum Refresh Rate",
    "cursor.hotspot_padding": "Hotspot Padding",
    "cursor.inactive_timeout": "Inactive Timeout",
    "cursor.default_monitor": "Default Monitor",
    "cursor.zoom_factor": "Cursor Zoom Factor",
    "cursor.zoom_rigid": "Zoom Rigid",
    "cursor.zoom_detached_camera": "Zoom Detached Camera",
    "cursor.hide_on_key_press": "Hide On Key Press",
    "cursor.hide_on_touch": "Hide On Touch",
    "cursor.hide_on_tablet": "Hide On Tablet",
    "cursor.use_cpu_buffer": "Use CPU Buffer",
    "cursor.no_hardware_cursors": "Hardware Cursors",
    "cursor.warp_on_change_workspace": "Warp On Change Workspace",
    "KOOLDOTS_DEFAULTS.term": "Terminal ($term)",
    "KOOLDOTS_DEFAULTS.edit": "CLI Editor ($edit)",
    "KOOLDOTS_DEFAULTS.visual": "Visual Editor ($visual)",
    "KOOLDOTS_DEFAULTS.files": "File Manager ($files)",
    "KOOLDOTS_DEFAULTS.search_engine": "Web Search Engine",
}

# Keys handled by a preset menu or the terminal itself; shown read-only.
READONLY_PREFIXES = ("decoration.shadow.color", "decoration.shadow.color_inactive",
                     "general.col.", "group.")

ANIMATION_LEAVES = ["windows", "windowsIn", "windowsOut", "windowsMove", "border",
                    "borderangle", "fade", "workspaces", "workspacesIn", "workspacesOut"]


def humanize(key):
    leaf = key.split(".")[-1]
    return leaf.replace("_", " ").strip().title()


def group_for(key):
    if key.startswith("KOOLDOTS_DEFAULTS."):
        return "defaults"
    if key.startswith("decoration.wobble."):
        return "wobble"
    if key.startswith("input.touchpad.") or key.startswith("input.touchdevice.") \
            or key.startswith("input.tablet."):
        return "touchpad"
    if key.startswith("gestures."):
        return "gestures"
    if key.startswith(("dwindle.", "master.", "scrolling.")):
        return "layout"
    if key == "general.layout" or key == "general.resize_on_border":
        return "layout"
    if key.startswith(("decoration.", "group.")) or key.startswith("general.gaps") \
            or key == "general.border_size" or key.startswith("general.col."):
        return "decorations"
    if key.startswith("animations."):
        return "animations"
    if key.startswith("input."):
        return "input"
    return "misc"


def target_for(key):
    if key.startswith("KOOLDOTS_DEFAULTS."):
        return TARGET_DEFAULTS
    if key.startswith("decoration.") or key.startswith("group.") \
            or key.startswith("general.gaps") or key == "general.border_size" \
            or key.startswith("general.col."):
        return TARGET_DECORATIONS
    if key.startswith("animations."):
        return TARGET_ANIMATIONS
    return TARGET_SETTINGS


def type_for(key, value):
    if key in ENUMS:
        return "enum"
    if isinstance(value, bool):
        return "bool"
    if isinstance(value, int):
        return "int"
    if isinstance(value, float):
        return "float"
    return "string"


def is_readonly(key):
    return key.startswith(READONLY_PREFIXES)


# ------------------------------------------------------------------------------
# Settings assembly
# ------------------------------------------------------------------------------
def load_settings():
    """Return a list of setting descriptors with defaults merged with overrides."""
    defaults = {}
    defaults.update(parse_config_file(defaults_path("settings.lua")))
    defaults.update(parse_config_file(defaults_path("decorations.lua")))
    defaults.update(parse_config_file(defaults_path("animations.lua")))
    for key, value in extra_defaults().items():
        defaults.setdefault(key, value)

    user = {}
    user.update(parse_config_file(target_path(TARGET_SETTINGS)))
    user.update(parse_config_file(target_path(TARGET_DECORATIONS)))
    user.update(parse_config_file(target_path(TARGET_ANIMATIONS)))
    user.update(parse_defaults_assignments(target_path(TARGET_DEFAULTS)))

    managed = load_managed_overrides()

    animations = parse_animations(defaults_path("animations.lua"))

    keys = set(defaults) | set(user)
    # Only expose keys we know how to present; skip colour/variable noise.
    keys = {k for k in keys if not k.endswith((".col", "col"))}

    settings = []
    for key in sorted(keys):
        default = defaults.get(key)
        has_user = key in user
        value = user[key] if has_user else default
        if value is None:
            continue
        overridden = (has_user and value != default) or key in managed
        entry = {
            "key": key,
            "label": LABELS.get(key, humanize(key)),
            "group": group_for(key),
            "target": target_for(key),
            "type": type_for(key, value if value is not None else default),
            "value": value,
            "default": default,
            "overridden": bool(overridden),
            "readonly": is_readonly(key),
        }
        if key in ENUMS:
            entry["options"] = ENUMS[key]
        if key in RANGES:
            lo, hi, step = RANGES[key]
            entry["min"], entry["max"], entry["step"] = lo, hi, step
        settings.append(entry)

    # Read-only animation leaves for context.
    for leaf in ANIMATION_LEAVES:
        props = animations.get(leaf)
        if not props:
            continue
        summary = ", ".join(f"{k}={_fmt(v)}" for k, v in sorted(props.items()))
        settings.append({
            "key": f"animations.leaf.{leaf}",
            "label": f"Animation: {leaf}",
            "group": "animations",
            "target": TARGET_ANIMATIONS,
            "type": "readonly",
            "value": summary,
            "default": summary,
            "overridden": False,
            "readonly": True,
        })

    return settings


def _fmt(value):
    if isinstance(value, bool):
        return "true" if value else "false"
    return str(value)


# ------------------------------------------------------------------------------
# Managed block read / write
# ------------------------------------------------------------------------------
def load_managed_overrides():
    """Return {key: value} from the managed blocks of every target file."""
    overrides = {}
    for name in TARGETS:
        path = target_path(name)
        if not os.path.isfile(path):
            continue
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            content = f.read()
        block = extract_managed_block(content)
        if not block:
            continue
        if name == TARGET_DEFAULTS:
            overrides.update(_parse_defaults_literal(block))
        else:
            tmp = "/tmp/.kooldots-managed-%d.lua" % os.getpid()
            try:
                with open(tmp, "w", encoding="utf-8") as fh:
                    fh.write(block)
                overrides.update(parse_config_file(tmp))
            finally:
                if os.path.isfile(tmp):
                    os.remove(tmp)
    return overrides


def _parse_defaults_literal(block):
    out = {}
    for m in re.finditer(r"KOOLDOTS_DEFAULTS\.([A-Za-z0-9_]+)\s*=\s*(.+)", block):
        key = m.group(1)
        if key == "Search_Engine":
            key = "search_engine"
        value = _literal(m.group(2).strip().rstrip(";").strip())
        if value is not None:
            out["KOOLDOTS_DEFAULTS." + key] = value
    return out


def extract_managed_block(content):
    pattern = re.compile(re.escape(MANAGED_START) + r"(.*?)" + re.escape(MANAGED_END), re.S)
    m = pattern.search(content)
    return m.group(1).strip() if m else ""


def strip_managed_block(content):
    pattern = re.compile(r"\n*" + re.escape(MANAGED_START) + r".*?" + re.escape(MANAGED_END) + r"\n?", re.S)
    return pattern.sub("\n", content)


def lua_value(value):
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        text = repr(round(value, 4))
        return text[:-2] if text.endswith(".0") else text
    text = (str(value)
            .replace("\\", "\\\\")
            .replace('"', '\\"')
            .replace("\n", "\\n")
            .replace("\r", "\\r"))
    return '"' + text + '"'


def nested_from_keys(pairs):
    root = {}
    for key, value in pairs.items():
        parts = key.split(".")
        node = root
        for part in parts[:-1]:
            node = node.setdefault(part, {})
        node[parts[-1]] = value
    return root


def serialize_table(table, indent=0):
    pad = "  " * indent
    inner = "  " * (indent + 1)
    lines = []
    for key, value in table.items():
        if isinstance(value, dict):
            lines.append(f"{inner}{key} = {{")
            lines.append(serialize_table(value, indent + 2))
            lines.append(f"{inner}}},")
        else:
            lines.append(f"{inner}{key} = {lua_value(value)},")
    return "\n".join(lines)


def render_managed_block(overrides, target):
    if not overrides:
        return ""
    body_lines = [MANAGED_START,
                  "-- Edited from the KoolDots Control Center.",
                  "-- Values here override the shipped defaults; delete this block to reset."]
    if target == TARGET_DEFAULTS:
        for key in sorted(overrides):
            short = key.split(".", 1)[1] if key.startswith("KOOLDOTS_DEFAULTS.") else key
            body_lines.append(f"KOOLDOTS_DEFAULTS.{short} = {lua_value(overrides[key])}")
    else:
        table = nested_from_keys(overrides)
        body_lines.append("hl.config({")
        body_lines.append(serialize_table(table, 1))
        body_lines.append("})")
    body_lines.append(MANAGED_END)
    return "\n".join(body_lines) + "\n"


def render_target(name, overrides):
    path = target_path(name)
    if os.path.isfile(path):
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            content = f.read()
    else:
        content = ""
    content = strip_managed_block(content)
    block = render_managed_block(overrides, name)
    if block:
        if content and not content.endswith("\n"):
            content += "\n"
        content = content.rstrip("\n") + "\n\n" + block
    return content


# ------------------------------------------------------------------------------
# Apply / reset
# ------------------------------------------------------------------------------
def cmd_apply(changes_json):
    try:
        changes = json.loads(changes_json)
    except Exception as exc:
        return {"files": [], "errors": ["Invalid changes JSON: %s" % exc]}
    if not isinstance(changes, list):
        return {"files": [], "errors": ["Changes must be a JSON array"]}

    defaults = {}
    defaults.update(parse_config_file(defaults_path("settings.lua")))
    defaults.update(parse_config_file(defaults_path("decorations.lua")))
    defaults.update(parse_config_file(defaults_path("animations.lua")))
    for key, value in extra_defaults().items():
        defaults.setdefault(key, value)

    per_target = {name: dict(_overrides_for_target(name)) for name in TARGETS}
    touched = set()

    for change in changes:
        key = change.get("key")
        if not key:
            continue
        target = change.get("target") or target_for(key)
        if target not in per_target:
            target = target_for(key)
        value = change.get("value", None)
        touched.add(target)
        if value is None or value == defaults.get(key):
            per_target[target].pop(key, None)
        else:
            per_target[target][key] = value

    files = []
    for name in TARGETS:
        if name not in touched:
            continue
        files.append({"path": target_path(name), "content": render_target(name, per_target[name])})
    return {"files": files, "errors": []}


def _overrides_for_target(name):
    path = target_path(name)
    if not os.path.isfile(path):
        return {}
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        block = extract_managed_block(f.read())
    if not block:
        return {}
    if name == TARGET_DEFAULTS:
        return _parse_defaults_literal(block)
    tmp = "/tmp/.kooldots-managed-%d.lua" % os.getpid()
    try:
        with open(tmp, "w", encoding="utf-8") as fh:
            fh.write(block)
        return parse_config_file(tmp)
    finally:
        if os.path.isfile(tmp):
            os.remove(tmp)


# ------------------------------------------------------------------------------
# Startup applications
# ------------------------------------------------------------------------------
def cmd_startup_list():
    path = target_path(TARGET_SETTINGS if False else "user_startup.lua")
    if not os.path.isfile(path):
        return []
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        text = f.read()
    m = re.search(r"startup_commands\s*=\s*\{", text)
    if not m:
        return []
    end = _match_brace(text, m.end() - 1)
    body = text[m.end():end - 1]
    commands = []
    for line in body.split("\n"):
        stripped = line.strip()
        if not stripped:
            continue
        enabled = not stripped.startswith("--")
        cleaned = re.sub(r"^(?:--|\s)+", "", stripped)
        cleaned = re.sub(r'^["\']', "", cleaned)
        cleaned = re.sub(r'["\']?,?\s*$', "", cleaned)
        if cleaned:
            commands.append({"command": cleaned, "enabled": enabled})
    return commands


def cmd_startup_render(commands_json):
    try:
        commands = json.loads(commands_json)
    except Exception as exc:
        return {"files": [], "errors": ["Invalid JSON: %s" % exc]}
    path = target_path("user_startup.lua")
    if not os.path.isfile(path):
        return {"files": [], "errors": ["user_startup.lua not found"]}
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        text = f.read()
    m = re.search(r"startup_commands\s*=\s*\{", text)
    if not m:
        return {"files": [], "errors": ["startup_commands table not found"]}
    end = _match_brace(text, m.end() - 1)
    lines = []
    for entry in commands:
        cmd = (str(entry.get("command", ""))
               .replace("\\", "\\\\")
               .replace('"', '\\"')
               .replace("\n", "\\n")
               .replace("\r", "\\r"))
        if not cmd:
            continue
        if entry.get("enabled", True):
            lines.append(f'  "{cmd}",')
        else:
            lines.append(f'  -- "{cmd}",')
    new_body = "\n" + "\n".join(lines) + ("\n" if lines else "")
    new_text = text[:m.end()] + new_body + text[end - 1:]
    return {"files": [{"path": path, "content": new_text}], "errors": []}


# ------------------------------------------------------------------------------
# Environment variables (UserConfigs/user_env.lua)
# ------------------------------------------------------------------------------
# The shipped values live in lua/env.lua, which configs/system_env.lua loads.
# user_overrides.lua loads the user file last, so its values win.
#
# Unlike an hl.config({...}) option, a variable is one statement and its "off"
# state is that statement being commented out. That is the convention
# WaybarFont.sh and copy.sh already write when they clear an override, so the
# managed block keeps matching their patterns and they keep working.
#
# A commented hl.env(...) line outside the managed block is documentation - the
# shipped template's examples - and never an entry. Folding those into the block
# would delete the file's own examples.

ENV_READONLY = ("DOTS_VERSION",)

_ENV_NAME = r"[A-Za-z_][A-Za-z0-9_]*"
_ENV_CALL_RE = re.compile(
    r"hl\.env\s*\(\s*[\"'](" + _ENV_NAME + r")[\"']\s*,\s*(.*?)\)\s*;?\s*$")


def _unescape_lua(text):
    out = []
    i = 0
    while i < len(text):
        c = text[i]
        if c == "\\" and i + 1 < len(text):
            nxt = text[i + 1]
            out.append({"n": "\n", "t": "\t", "r": "\r"}.get(nxt, nxt))
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


def _string_literal(raw):
    m = re.match(r'^"((?:[^"\\]|\\.)*)"$', raw) or re.match(r"^'((?:[^'\\]|\\.)*)'$", raw)
    return _unescape_lua(m.group(1)) if m else None


def _env_line_entry(line):
    """One hl.env(...) statement, or None. A commented line is enabled: False.

    A value that is an expression rather than a literal - lua/env.lua builds
    KITTY_CONFIG_DIRECTORY from XDG_CONFIG_HOME - is reported with literal: False
    and its raw text, because this parser never runs Lua. Those lines are never
    rewritten.
    """
    stripped = line.strip()
    if not stripped:
        return None
    enabled = True
    if stripped.startswith("--"):
        enabled = False
        stripped = stripped[2:].lstrip()
    m = _ENV_CALL_RE.match(stripped)
    if not m:
        return None
    raw = m.group(2).strip()
    literal = _string_literal(raw)
    if literal is None:
        return {"name": m.group(1), "value": raw, "enabled": enabled, "literal": False}
    return {"name": m.group(1), "value": literal, "enabled": enabled, "literal": True}


def _env_entries(text, include_commented):
    out = []
    for line in text.split("\n"):
        entry = _env_line_entry(line)
        if entry is None:
            continue
        if not entry["enabled"] and not include_commented:
            continue
        out.append(entry)
    return out


def strip_env_statements(text):
    """Drop the active hl.env(...) lines that have moved into the block.

    Only literal statements are dropped. A computed one stays exactly where it
    is, or folding it would turn hl.env("X", someVar) into a string.
    """
    keep = []
    for line in text.split("\n"):
        entry = _env_line_entry(line)
        if entry is not None and entry["enabled"] and entry["literal"]:
            continue
        keep.append(line)
    return "\n".join(keep)


def system_env_defaults():
    """Ordered {name: {"value", "literal"}} from the shipped env files."""
    out = {}
    paths = (defaults_path("env.lua"),
             os.path.join(hypr_dir(), "configs", "system_env.lua"))
    for path in paths:
        if not os.path.isfile(path):
            continue
        with open(path, "r", encoding="utf-8", errors="ignore") as handle:
            for entry in _env_entries(handle.read(), include_commented=False):
                out[entry["name"]] = {"value": entry["value"], "literal": entry["literal"]}
    return out


def user_env_entries():
    """Entries the user file owns: its active statements, then the block.

    The block is last in the file, so a name in both is the block's.
    """
    path = target_path(TARGET_ENV)
    if not os.path.isfile(path):
        return []
    with open(path, "r", encoding="utf-8", errors="ignore") as handle:
        content = handle.read()
    merged = {}
    for entry in _env_entries(strip_managed_block(content), include_commented=False):
        merged[entry["name"]] = entry
    for entry in _env_entries(extract_managed_block(content), include_commented=True):
        merged[entry["name"]] = entry
    return list(merged.values())


def cmd_env_list():
    """Every variable in effect, merged by name: shipped value then user value."""
    rows = []
    index = {}

    for name, info in system_env_defaults().items():
        row = {
            "name": name,
            "value": info["value"],
            "default": info["value"],
            "has_default": True,
            "enabled": True,
            "source": "system",
            "overridden": False,
            "readonly": name in ENV_READONLY or not info["literal"],
            "literal": info["literal"],
        }
        index[name] = row
        rows.append(row)

    for entry in user_env_entries():
        name = entry["name"]
        # A hand-written statement whose value is an expression stays read-only:
        # the parser cannot rewrite it without turning it into a string.
        locked = name in ENV_READONLY or not entry["literal"]
        row = index.get(name)
        if row is None:
            row = {
                "name": name,
                "value": entry["value"],
                "default": "",
                "has_default": False,
                "enabled": entry["enabled"],
                "source": "user",
                "overridden": entry["enabled"],
                "readonly": locked,
                "literal": entry["literal"],
            }
            index[name] = row
            rows.append(row)
        else:
            row["value"] = entry["value"]
            row["enabled"] = entry["enabled"]
            row["source"] = "user"
            row["literal"] = entry["literal"]
            row["readonly"] = locked
            row["overridden"] = entry["enabled"] and entry["value"] != row["default"]

    return {
        "entries": rows,
        "user_file": target_path(TARGET_ENV),
        "system_files": [defaults_path("env.lua"),
                         os.path.join(hypr_dir(), "configs", "system_env.lua")],
    }


def render_env_block(entries):
    if not entries:
        return ""
    lines = [MANAGED_START,
             "-- Edited from the KoolDots Control Center.",
             "-- Values here override the shipped defaults in lua/env.lua.",
             "-- Comment a line out to fall back to the shipped value."]
    for entry in entries:
        statement = "hl.env(%s, %s)" % (lua_value(entry["name"]), lua_value(entry["value"]))
        lines.append(statement if entry.get("enabled", True) else "-- " + statement)
    lines.append(MANAGED_END)
    return "\n".join(lines) + "\n"


def render_env_target(content, entries):
    body = strip_env_statements(strip_managed_block(content)).strip("\n")
    block = render_env_block(entries)
    if not block:
        return body + "\n" if body else ""
    if body:
        return body + "\n\n" + block
    return block


def cmd_env_render(payload_json):
    try:
        data = json.loads(payload_json)
    except Exception as exc:
        return {"files": [], "errors": ["Invalid environment payload: %s" % exc]}

    if isinstance(data, dict):
        entries = data.get("entries") or []
        known = set(data.get("known") or [])
    elif isinstance(data, list):
        entries = data
        known = None
    else:
        return {"files": [], "errors": ["Environment changes must be a list or an object"]}

    cleaned = []
    seen = set()
    for entry in entries:
        if not isinstance(entry, dict):
            continue
        name = str(entry.get("name", "")).strip()
        if not re.match("^" + _ENV_NAME + "$", name):
            return {"files": [], "errors": [
                "Invalid environment variable name: %s" % (name or "(empty)")]}
        if name in ENV_READONLY:
            return {"files": [], "errors": ["%s is read-only" % name]}
        if name in seen:
            return {"files": [], "errors": ["Duplicate environment variable: %s" % name]}
        seen.add(name)
        value = entry.get("value")
        cleaned.append({
            "name": name,
            "value": "" if value is None else str(value),
            "enabled": bool(entry.get("enabled", True)),
        })

    path = target_path(TARGET_ENV)
    content = ""
    if os.path.isfile(path):
        with open(path, "r", encoding="utf-8", errors="ignore") as handle:
            content = handle.read()

    # A literal statement the user wrote by hand becomes part of the block, so it
    # can be edited and deleted from the Control Center. A name the panel never
    # showed is kept as it is: it was written while the panel was open, and only
    # a name the panel did show can have been deleted on purpose.
    for entry in _env_entries(strip_managed_block(content), include_commented=False):
        if not entry["literal"] or entry["name"] in seen:
            continue
        if known is not None and entry["name"] in known:
            continue
        cleaned.append({"name": entry["name"], "value": entry["value"], "enabled": True})
        seen.add(entry["name"])

    return {"files": [{"path": path, "content": render_env_target(content, cleaned)}],
            "errors": []}


# ------------------------------------------------------------------------------
# Animation presets (config/hypr/animations/*.lua -> UserConfigs/user_animations.lua)
# ------------------------------------------------------------------------------
def _version_sort_key(name):
    return [(0, int(part), part) if part.isdigit() else (1, 0, part)
            for part in re.split(r"(\d+)", name) if part != ""]


def _has_active_lua(text):
    for line in text.splitlines():
        stripped = line.strip()
        if stripped and not stripped.startswith("--"):
            return True
    return False


def cmd_animations_list():
    anim_dir = animations_dir()
    presets = []
    if os.path.isdir(anim_dir):
        try:
            for entry in os.listdir(anim_dir):
                if not entry.endswith(".lua"):
                    continue
                full = os.path.join(anim_dir, entry)
                if os.path.isfile(full):
                    presets.append(entry[:-4])
        except Exception:
            pass
    presets.sort(key=_version_sort_key)

    user_file = target_path(TARGET_ANIMATIONS)
    record_file = os.path.join(user_configs_dir(), ".current_animation")

    current = ""
    user_text = ""
    user_bytes = None
    if os.path.isfile(user_file):
        try:
            with open(user_file, "rb") as handle:
                user_bytes = handle.read()
            user_text = user_bytes.decode("utf-8", errors="ignore")
        except Exception:
            user_bytes = None

    if user_bytes is not None:
        for preset in presets:
            preset_path = os.path.join(anim_dir, preset + ".lua")
            try:
                with open(preset_path, "rb") as handle:
                    if handle.read() == user_bytes:
                        current = preset
                        break
            except Exception:
                continue

    has_active = _has_active_lua(user_text) if user_bytes is not None else False

    if not current and has_active and os.path.isfile(record_file):
        try:
            with open(record_file, "r", encoding="utf-8", errors="ignore") as handle:
                recorded = handle.readline().rstrip("\r\n")
            if recorded and os.path.isfile(os.path.join(anim_dir, recorded + ".lua")):
                current = recorded
        except Exception:
            pass

    if current:
        current_label = current
    elif has_active:
        current_label = "custom"
    else:
        current_label = "default"

    return {
        "current": current,
        "current_label": current_label,
        "animations": presets,
        "user_file": user_file,
        "animations_dir": anim_dir,
    }


# ------------------------------------------------------------------------------
# System info (distro identity drives the Home screen logo)
# ------------------------------------------------------------------------------
# Nerd Font "linux" glyphs (U+F300-U+F31B), all covered by the Nerd Font the
# dots ship with. Derivatives map to their base distribution's logo so an
# unknown or downstream ID never renders the wrong mark.
DISTRO_ICONS = {
    # Arch family
    "arch": "\uf303",
    "archlinux": "\uf303",
    "archarm": "\uf303",
    "endeavouros": "\uf303",
    "cachyos": "\uf303",
    "artix": "\uf303",
    "garuda": "\uf303",
    "manjaro": "\uf312",
    # Debian family
    "debian": "\uf306",
    "kali": "\uf306",
    "mx": "\uf306",
    "parrot": "\uf306",
    "devuan": "\uf307",
    "raspbian": "\uf315",
    "raspberrypi": "\uf315",
    "ubuntu": "\uf31b",
    "zorin": "\uf31b",
    "pop": "\uf31b",
    "popos": "\uf31b",
    "neon": "\uf31b",
    "linuxmint": "\uf30e",
    "elementary": "\uf309",
    # Fedora / RHEL family
    "fedora": "\uf30a",
    "rhel": "\uf316",
    "redhat": "\uf316",
    "ol": "\uf316",
    "centos": "\uf304",
    "rocky": "\uf304",
    "almalinux": "\uf304",
    "alma": "\uf304",
    # SUSE family
    "opensuse": "\uf314",
    "opensuse-tumbleweed": "\uf314",
    "opensuse-leap": "\uf314",
    "suse": "\uf319",
    "sles": "\uf319",
    # Others
    "nixos": "\uf313",
    "gentoo": "\uf30d",
    "alpine": "\uf300",
    "slackware": "\uf318",
    "mageia": "\uf310",
    "sabayon": "\uf317",
    "freebsd": "\uf30c",
    "docker": "\uf308",
}

# Generic penguin, used when the distro is not recognised.
DEFAULT_DISTRO_ICON = "\uf31a"


def os_release():
    data = {}
    try:
        with open("/etc/os-release", "r", encoding="utf-8", errors="ignore") as handle:
            for line in handle:
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                key, value = line.split("=", 1)
                data[key.strip()] = value.strip().strip('"')
    except Exception:
        pass
    return data


def distro_id():
    return os_release().get("ID", "").strip().lower()


def distro_icon(identifier=None):
    identifier = identifier if identifier is not None else distro_id()
    return DISTRO_ICONS.get(identifier, DEFAULT_DISTRO_ICON)


def dots_version():
    path = os.path.join(lua_dir(), "env.lua")
    if os.path.isfile(path):
        with open(path, "r", encoding="utf-8", errors="ignore") as handle:
            text = strip_comments(handle.read())
        match = re.search(r'hl\.env\(\s*["\']DOTS_VERSION["\']\s*,\s*["\']([^"\']+)["\']', text)
        if match:
            return match.group(1)
        match = re.search(r'DOTS_VERSION\s*=\s*["\']([^"\']+)["\']', text)
        if match:
            return match.group(1)
    return "unknown"


def hyprland_version():
    try:
        out = subprocess.run(["hyprctl", "version"], capture_output=True,
                             text=True, timeout=5).stdout
    except Exception:
        return "unknown"
    match = re.search(r"^Tag:\s*([^\s,]+)", out, re.M)
    if match:
        return match.group(1)
    match = re.search(r"\bv(\d+\.\d+\.\d+)", out)
    if match:
        return "v" + match.group(1)
    return out.splitlines()[0].strip() if out.strip() else "unknown"


def cmd_info():
    identifier = distro_id()
    release = os_release()
    return {
        "dots_version": dots_version(),
        "hyprland_version": hyprland_version(),
        "distro": release.get("PRETTY_NAME") or release.get("NAME") or "Linux",
        "distro_id": identifier or "unknown",
        "distro_icon": distro_icon(identifier),
        "kernel": os.uname().release,
        "session_type": os.environ.get("XDG_SESSION_TYPE", "wayland"),
        "signature": os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "default"),
    }


# ------------------------------------------------------------------------------
# Monitors and toggles
# ------------------------------------------------------------------------------
def cmd_monitors():
    try:
        out = subprocess.run(["hyprctl", "-j", "monitors"], capture_output=True,
                             text=True, timeout=5).stdout
        raw = json.loads(out)
    except Exception:
        return []
    monitors = []
    for mon in raw:
        monitors.append({
            "name": mon.get("name", ""),
            "description": mon.get("description", ""),
            "width": mon.get("width", 0),
            "height": mon.get("height", 0),
            "refresh": round(mon.get("refreshRate", 0), 2),
            "scale": mon.get("scale", 1.0),
            "focused": bool(mon.get("focused", False)),
            "x": mon.get("x", 0),
            "y": mon.get("y", 0),
            "workspace": (mon.get("activeWorkspace") or {}).get("name", ""),
        })
    return monitors


def _clock_format():
    modules = os.path.join(waybar_dir(), "Modules")
    if not os.path.isfile(modules):
        return "24h"
    with open(modules, "r", encoding="utf-8", errors="ignore") as f:
        text = strip_comments(f.read())
    m = re.search(r'"clock"\s*:\s*\{', text)
    if not m:
        return "24h"
    end = _match_brace(text, m.end() - 1)
    body = text[m.end():end]
    fm = re.search(r'"format"\s*:\s*"([^"]*)"', body)
    if not fm:
        return "24h"
    fmt = fm.group(1)
    return "12h" if ("%I" in fmt or "%p" in fmt or "%P" in fmt) else "24h"


def _game_mode():
    try:
        out = subprocess.run(["hyprctl", "getoption", "animations:enabled", "-j"],
                             capture_output=True, text=True, timeout=5).stdout
        data = json.loads(out)
        enabled = data.get("bool")
        if enabled is None:
            enabled = str(data.get("int", 1)) not in ("0", "")
        return not bool(enabled)
    except Exception:
        return False


def _autorotate():
    """(installed, on) for AutoRotate.py. The opt-in file installs it; the state
    flag freezes it. Both are read, no daemon or hyprctl call needed."""
    config = os.path.dirname(hypr_dir())
    installed = os.path.isfile(os.path.join(config, "autorotate", "enabled"))
    state = os.environ.get("XDG_STATE_HOME") or os.path.join(os.path.expanduser("~"), ".local", "state")
    return installed, installed and not os.path.exists(os.path.join(state, "autorotate", "off"))


def _kitty_theme():
    cfg = target_path("kitty.conf")
    if not os.path.isfile(cfg):
        return "Default no color"
    try:
        with open(cfg, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                line = line.strip()
                if line.startswith("include") and "kitty-themes/" in line:
                    theme = os.path.basename(line.split()[-1]).replace(".conf", "").strip()
                    if theme == "01-Wallust":
                        return "Set by wallpaper"
                    if theme == "00-Default":
                        return "Default no color"
                    return theme
    except Exception:
        pass
    return "Default no color"


def _ghostty_theme():
    cfg = target_path("ghostty.conf")
    if not os.path.isfile(cfg):
        return "Default - no color"
    try:
        wallust = False
        theme = ""
        with open(cfg, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                line = line.strip()
                if line.startswith("#"):
                    continue
                if line.startswith("config-file") and "wallust.conf" in line:
                    wallust = True
                if line.startswith("theme") and "=" in line:
                    val = line.split("=", 1)[1].strip().strip('"').strip("'")
                    if val:
                        theme = val
        if wallust:
            return "Set by wallpaper"
        if theme:
            return theme
    except Exception:
        pass
    return "Default - no color"


def _witty_theme():
    cfg = target_path("witty.conf")
    if not os.path.isfile(cfg):
        return "Default - no color"
    try:
        wallust = False
        theme = ""
        with open(cfg, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                line = line.strip()
                if line.startswith("#"):
                    continue
                if line.startswith("config-file") and re.search(r"[Ww]allust\.conf", line):
                    wallust = True
                if line.startswith("theme") and "=" in line:
                    val = line.split("=", 1)[1].strip().strip('"').strip("'")
                    if val:
                        theme = val
        if wallust:
            return "Set by wallpaper"
        if theme:
            return theme
    except Exception:
        pass
    return "Default - no color"


def _foot_theme():
    cfg = target_path("foot.ini")
    if not os.path.isfile(cfg):
        return "Default - no color"
    try:
        with open(cfg, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                line = line.strip()
                if line.startswith("#") or not line:
                    continue
                if line.startswith("include") and "=" in line:
                    val = line.split("=", 1)[1].strip().strip('"').strip("'")
                    if not val or val.endswith("UserConfigs/foot.ini"):
                        continue
                    base = os.path.basename(val)
                    if base in ("01-Wallust.ini", "01-Wallust.conf"):
                        return "Set by wallpaper"
                    if base:
                        return base
    except Exception:
        pass
    return "Default - no color"


def _superfile_theme():
    sf_dir = os.environ.get("KOOLDOTS_SUPERFILE_DIR")
    if not sf_dir:
        config_home = os.environ.get("XDG_CONFIG_HOME") or os.path.join(os.path.expanduser("~"), ".config")
        sf_dir = os.path.join(config_home, "superfile")
    cfg = os.path.join(sf_dir, "config.toml")
    if not os.path.isfile(cfg):
        return "Set by wallpaper"
    try:
        with open(cfg, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                line = line.strip()
                if line.startswith("#") or not line:
                    continue
                m = re.match(r"^theme\s*=\s*(.+)$", line)
                if m:
                    val = m.group(1).split("#", 1)[0].strip().strip('"').strip("'")
                    if not val or val == "wallust":
                        return "Set by wallpaper"
                    return val
    except Exception:
        pass
    return "Set by wallpaper"


def _foot_server_running():
    pid_file = os.environ.get("KOOLDOTS_FOOT_PID_FILE", "")
    if pid_file and os.path.isfile(pid_file):
        try:
            with open(pid_file, "r", encoding="utf-8", errors="ignore") as f:
                pid = f.read().strip()
            if pid.isdigit() and os.path.exists("/proc/" + pid):
                return True
        except Exception:
            pass

    target_sock = os.environ.get("KOOLDOTS_FOOT_SOCKET", "")
    try:
        for entry in os.listdir("/proc"):
            if not entry.isdigit():
                continue
            cmdline_path = os.path.join("/proc", entry, "cmdline")
            try:
                with open(cmdline_path, "rb") as f:
                    raw = f.read()
                if not raw:
                    continue
                parts = [p.decode("utf-8", errors="ignore") for p in raw.split(b"\x00") if p]
                if not parts:
                    continue
                if os.path.basename(parts[0]) != "foot":
                    continue
                for arg in parts[1:]:
                    if arg in ("-s", "--server") or arg.startswith("-s=") or arg.startswith("--server="):
                        if not target_sock or target_sock in arg:
                            return True
            except Exception:
                continue
    except Exception:
        pass

    if not target_sock and not pid_file:
        try:
            res = subprocess.run(
                ["systemctl", "--user", "is-active", "--quiet", "foot-server.service"],
                capture_output=True,
                timeout=2,
            )
            if res.returncode == 0:
                return True
        except Exception:
            pass
    return False


def _foot_server_enabled():
    path = target_path("user_startup.lua")
    if not os.path.isfile(path):
        return False
    try:
        pat = re.compile(
            r'^\s*(?:exec_once\(\s*)?["\'][^"\']*(?:FootServer\.sh|foot(?:\s.*)?\s(?:--server|-s))[^"\']*["\']'
        )
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                if line.lstrip().startswith("--"):
                    continue
                if pat.search(line):
                    return True
    except Exception:
        pass
    return False


def _zsh_theme():
    zdotdir = os.environ.get("ZDOTDIR") or os.path.expanduser("~")
    zsh_path = os.path.join(zdotdir, ".zshrc")
    if not os.path.isfile(zsh_path):
        fallback = os.path.join(os.path.expanduser("~"), ".zshrc")
        if os.path.isfile(fallback):
            zsh_path = fallback
        else:
            return "Default"
    try:
        with open(zsh_path, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                m = re.match(r"^\s*(?:export\s+)?ZSH_THEME=(.*)$", line)
                if m:
                    val = m.group(1).split("#", 1)[0].strip()
                    val = re.sub(r"\s+", "", val).strip('"').strip("'")
                    if val == "random":
                        return "Random"
                    if val:
                        return val
                    break
    except Exception:
        pass
    return "Default"


def _rofi_theme():
    cfg = os.path.join(hypr_dir(), "rofi", "config.rasi")
    if not os.path.isfile(cfg):
        return "Default"
    try:
        active = ""
        with open(cfg, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                m = re.match(r'^\s*@theme\s+"([^"]+)"', line)
                if m:
                    active = m.group(1).strip()
        if active:
            name = os.path.basename(active)
            if name.endswith(".rasi"):
                name = name[:-5]
            if name:
                return name
    except Exception:
        pass
    return "Default"


def _global_theme():
    state = os.environ.get("XDG_STATE_HOME") or os.path.join(os.path.expanduser("~"), ".local", "state")
    cache = os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache")
    for path in (
        os.path.join(state, "hypr", "global_theme"),
        os.path.join(cache, ".global_theme"),
    ):
        if os.path.isfile(path):
            try:
                with open(path, "r", encoding="utf-8", errors="ignore") as f:
                    val = " ".join(f.read().split())
                    if val:
                        return val
            except Exception:
                pass
    return "Theme set by wallpaper"


LAUNCHER_SWAP_START = "-- >>> kooldots-launcher-swap:start <<<"
LAUNCHER_SWAP_END = "-- >>> kooldots-launcher-swap:end <<<"
LAUNCHER_SWAP_BLOCK = """-- >>> kooldots-launcher-swap:start <<<
unbind("SUPER", "D")
bind(
  "SUPER",
  "D",
  exec_cmd("$HOME/.config/hypr/scripts/QsLauncher.sh toggle"),
  { description = "KoolDots app launcher (Quickshell)" }
)
unbind("SUPER SHIFT", "R")
bind(
  "SUPER SHIFT",
  "R",
  exec_cmd(
    "pkill rofi || true; $HOME/.config/hypr/scripts/RofiFocusedWallpaperLink.sh >/dev/null 2>&1 || true; rofi -show drun -modi drun,filebrowser,run,window -config $HOME/.config/hypr/rofi/config.rasi"
  ),
  { description = "app launcher (Rofi)" }
)
-- >>> kooldots-launcher-swap:end <<<"""


def _kool_launcher_swapped():
    path = target_path("user_keybinds.lua")
    if not os.path.isfile(path):
        return False
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            text = strip_comments(f.read())
        return bool(re.search(
            r'bind\s*\(\s*["\']SUPER["\']\s*,\s*["\']D["\']\s*,[^)]*QsLauncher\.sh',
            text,
            re.S,
        ))
    except Exception:
        return False


def cmd_toggle_launcher_swap():
    path = target_path("user_keybinds.lua")
    if not os.path.isfile(path):
        return {"files": [], "errors": ["user_keybinds.lua not found"]}
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        text = f.read()

    currently_swapped = _kool_launcher_swapped()
    block_re = re.compile(
        r"\n*" + re.escape(LAUNCHER_SWAP_START) + r".*?" + re.escape(LAUNCHER_SWAP_END) + r"\n?",
        re.S,
    )

    if currently_swapped:
        if block_re.search(text):
            new_text = block_re.sub("\n", text)
        else:
            # Remove manual bind/unbind pairs for SUPER+D -> QsLauncher and SUPER+SHIFT+R -> rofi
            new_text = text
            for mods, key in (("SUPER", "D"), ("SUPER SHIFT", "R")):
                for verb in ("unbind", "bind"):
                    pat = re.compile(
                        r"\n*" + verb + r"\(\s*[\"']" + re.escape(mods) + r"[\"']\s*,\s*[\"']"
                        + re.escape(key) + r"[\"'].*?\n?\)\s*\n?",
                        re.S,
                    )
                    new_text = pat.sub("\n", new_text)
        new_text = new_text.rstrip() + "\n"
    else:
        cleaned = block_re.sub("\n", text).rstrip()
        new_text = cleaned + "\n\n" + LAUNCHER_SWAP_BLOCK + "\n"

    return {"files": [{"path": path, "content": new_text}], "errors": []}


def cmd_toggles():
    weather = "metric"
    env = target_path("user_env.lua")
    if os.path.isfile(env):
        with open(env, "r", encoding="utf-8", errors="ignore") as f:
            text = strip_comments(f.read())
        m = re.search(r'hl\.env\(\s*["\']WEATHER_UNITS["\']\s*,\s*["\']([^"\']+)["\']', text)
        if m:
            weather = m.group(1)

    wobble = False
    deco = target_path(TARGET_DECORATIONS)
    if os.path.isfile(deco):
        parsed = parse_config_file(deco)
        wobble = bool(parsed.get("decoration.wobble.enabled", False))

    nag = {}
    nag.update(parse_config_file(defaults_path("settings.lua")))
    nag.update(parse_config_file(target_path(TARGET_SETTINGS)))
    update_news_enabled = not bool(nag.get("ecosystem.no_update_news", False))
    donation_nag_enabled = not bool(nag.get("ecosystem.no_donation_nag", False))

    autorotate_installed, autorotate_on = _autorotate()
    return {
        "weather_units": weather,
        "wobble_enabled": wobble,
        "clock_format": _clock_format(),
        "game_mode": _game_mode(),
        "autorotate_installed": autorotate_installed,
        "autorotate_enabled": autorotate_on,
        "update_news_enabled": update_news_enabled,
        "donation_nag_enabled": donation_nag_enabled,
        "kitty_theme": _kitty_theme(),
        "ghostty_theme": _ghostty_theme(),
        "witty_theme": _witty_theme(),
        "foot_theme": _foot_theme(),
        "superfile_theme": _superfile_theme(),
        "foot_server_running": _foot_server_running(),
        "foot_server_enabled": _foot_server_enabled(),
        "zsh_theme": _zsh_theme(),
        "rofi_theme": _rofi_theme(),
        "global_theme": _global_theme(),
        "kool_launcher_swapped": _kool_launcher_swapped(),
    }


NAG_TOGGLES = {
    "update_news": "ecosystem.no_update_news",
    "donation_nag": "ecosystem.no_donation_nag",
}


def cmd_toggle_nag(name):
    """Flip one Hyprland nag banner by writing it into the managed block."""
    key = NAG_TOGGLES.get(name)
    if not key:
        return {"files": [], "errors": ["Unknown toggle: %s" % name]}
    merged = {}
    merged.update(parse_config_file(defaults_path("settings.lua")))
    merged.update(parse_config_file(target_path(TARGET_SETTINGS)))
    new_value = not bool(merged.get(key, False))
    return cmd_apply(json.dumps([{"target": TARGET_SETTINGS, "key": key,
                                  "value": new_value}]))


# ------------------------------------------------------------------------------
# Delete helpers
# ------------------------------------------------------------------------------
def cmd_delete_layer_rule(name):
    path = target_path("user_layer_rules.lua")
    if not os.path.isfile(path):
        return {"files": [], "errors": ["user_layer_rules.lua not found"]}
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        text = f.read()
    pattern = re.compile(
        r"\n*apply_layer_rule\(\{(?:(?!apply_layer_rule\().)*?name\s*=\s*[\"']"
        + re.escape(name) + r"[\"'].*?\n\}\)\n?", re.S)
    new_text, count = pattern.subn("\n", text, count=1)
    if count == 0:
        return {"files": [], "errors": ["Layer rule not found: %s" % name]}
    return {"files": [{"path": path, "content": new_text}], "errors": []}


def cmd_delete_rule(name):
    path = target_path("user_window_rules.lua")
    if not os.path.isfile(path):
        return {"files": [], "errors": ["user_window_rules.lua not found"]}
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        text = f.read()
    pattern = re.compile(
        r"\n*apply_window_rule\(\{(?:(?!apply_window_rule\().)*?name\s*=\s*[\"']"
        + re.escape(name) + r"[\"'].*?\n\}\)\n?", re.S)
    new_text, count = pattern.subn("\n", text, count=1)
    if count == 0:
        return {"files": [], "errors": ["Rule not found: %s" % name]}
    return {"files": [{"path": path, "content": new_text}], "errors": []}


def cmd_delete_keybind(chord):
    path = target_path("user_keybinds.lua")
    if not os.path.isfile(path):
        return {"files": [], "errors": ["user_keybinds.lua not found"]}
    parts = chord.split("+")
    key = parts[-1]
    mods = " ".join(parts[:-1])
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        text = f.read()
    removed = 0
    for verb in ("bind", "unbind"):
        pattern = re.compile(
            r"\n*" + verb + r"\(\s*[\"']" + re.escape(mods) + r"[\"']\s*,\s*[\"']"
            + re.escape(key) + r"[\"'].*?\n?\)\s*\n?", re.S)
        text, n = pattern.subn("\n", text, count=1)
        removed += n
    if removed == 0:
        return {"files": [], "errors": ["Keybind not found: %s" % chord]}
    return {"files": [{"path": path, "content": text}], "errors": []}


# ------------------------------------------------------------------------------
# CLI
# ------------------------------------------------------------------------------
def main(argv):
    cmd = argv[1] if len(argv) > 1 else ""
    if cmd in ("info", "get-info"):
        print(json.dumps(cmd_info()))
    elif cmd == "distro":
        print(json.dumps({"id": distro_id(), "icon": distro_icon()}))
    elif cmd == "settings":
        print(json.dumps({"settings": load_settings(),
                          "groups": [{"id": g, "title": GROUP_TITLES[g][0],
                                      "icon": GROUP_TITLES[g][1]} for g in GROUP_ORDER]}))
    elif cmd == "apply":
        print(json.dumps(cmd_apply(argv[2] if len(argv) > 2 else "[]")))
    elif cmd == "reset":
        target = argv[2]
        key = argv[3]
        print(json.dumps(cmd_apply(json.dumps([{"target": target, "key": key, "value": None}]))))
    elif cmd == "monitors":
        print(json.dumps(cmd_monitors()))
    elif cmd == "toggles":
        print(json.dumps(cmd_toggles()))
    elif cmd == "toggle-nag":
        print(json.dumps(cmd_toggle_nag(argv[2] if len(argv) > 2 else "")))
    elif cmd == "toggle-launcher":
        print(json.dumps(cmd_toggle_launcher_swap()))
    elif cmd == "startup-list":
        print(json.dumps(cmd_startup_list()))
    elif cmd == "startup-render":
        print(json.dumps(cmd_startup_render(argv[2] if len(argv) > 2 else "[]")))
    elif cmd == "env-list":
        print(json.dumps(cmd_env_list()))
    elif cmd == "env-render":
        print(json.dumps(cmd_env_render(argv[2] if len(argv) > 2 else "[]")))
    elif cmd in ("animations-list", "list-animations"):
        print(json.dumps(cmd_animations_list()))
    elif cmd == "delete-rule":
        print(json.dumps(cmd_delete_rule(argv[2] if len(argv) > 2 else "")))
    elif cmd == "delete-layer-rule":
        print(json.dumps(cmd_delete_layer_rule(argv[2] if len(argv) > 2 else "")))
    elif cmd == "delete-keybind":
        print(json.dumps(cmd_delete_keybind(argv[2] if len(argv) > 2 else "")))
    else:
        sys.stderr.write("Usage: KoolSettingsEngine.py <info|distro|settings|apply|reset|"
                         "monitors|toggles|toggle-nag|startup-list|startup-render|delete-rule|"
                         "delete-layer-rule|delete-keybind|env-list|env-render|animations-list>\n")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
