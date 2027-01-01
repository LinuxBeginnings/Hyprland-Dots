#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   Unit tests for KoolSettingsEngine.sh (KoolDots Control Center backend).
#   Verifies system info, keybind parsing, syntax/duplicate validation,
#   window rules parsing, backup/revert, and error logging.

set -uo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"

ENGINE="$SCRIPT_DIR/KoolSettingsEngine.sh"

WORK="$(mktemp -d)"; trap 'rm -rf -- "$WORK"' EXIT

INST="$WORK/home"
HYPR="$INST/hypr"
UC="$HYPR/UserConfigs"
SYS="$HYPR/configs"
STATE="$WORK/state"

# edit-file launches the editor in the background on purpose, so a real editor
# outlives the suite: one kitty + nvim pair per run, left running on the machine
# against a $WORK path the EXIT trap has already deleted. The engine reads the
# editor from KOOLDOTS_DEFAULTS.edit in user_defaults.lua, so the suite points
# that at a stub which records its argument and exits. The stub is deliberately
# not one of the TUI names the engine knows, which keeps the launch off
# LaunchTerminal.sh and out of a terminal window entirely.
EDITOR_STUB="$WORK/bin/kooldots-test-editor"
EDITOR_LOG="$WORK/editor.log"
mkdir -p "$WORK/bin"
cat >"$EDITOR_STUB" <<'EOS'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"${KOOLDOTS_TEST_EDITOR_LOG:-/dev/null}"
exit 0
EOS
chmod +x "$EDITOR_STUB"
: >"$EDITOR_LOG"

# Applying a layout restarts the bar, and that restart is backgrounded, so a real
# WaybarStartup.sh --restart would tear down the bar on the machine running the
# suite. The engine takes the script from KOOLDOTS_WAYBAR_STARTUP, so point it at
# a stub that records its arguments and exits.
WAYBAR_STUB="$WORK/bin/kooldots-test-waybar-startup"
WAYBAR_LOG="$WORK/waybar-startup.log"
cat >"$WAYBAR_STUB" <<'EOS'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"${KOOLDOTS_TEST_WAYBAR_LOG:-/dev/null}"
exit 0
EOS
chmod +x "$WAYBAR_STUB"
: >"$WAYBAR_LOG"

cat >"$WORK/bin/notify-send" <<'EOS'
#!/usr/bin/env bash
exit 0
EOS
chmod +x "$WORK/bin/notify-send"

seed_test_env() {
  rm -rf "$INST"
  mkdir -p "$UC" "$SYS" "$HYPR/waybar/configs" "$HYPR/animations" "$STATE/hypr"

  # Seed animation preset files in config/hypr/animations
  cat >"$HYPR/animations/00-default.lua" <<'LUA'
hl.config({ animations = { enabled = true } })
hl.animation({ leaf = "windows", enabled = true, speed = 6, bezier = "wind", style = "slide" })
LUA
  cat >"$HYPR/animations/03- Disable Animation.lua" <<'LUA'
hl.config({ animations = { enabled = false } })
LUA
  cat >"$HYPR/animations/HYDE - optimized.lua" <<'LUA'
hl.config({ animations = { enabled = true } })
hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "wind", style = "popin" })
LUA

  # Seed waybar config and configs dir
  cat >"$HYPR/waybar/configs/TOP-Default" <<'JSONC'
{
  "layer": "top",
  "position": "top",
  "modules-left": ["hyprland/window"],
  "modules-center": ["clock"],
  "modules-right": ["tray", "pulseaudio"]
}
JSONC
  cat >"$HYPR/waybar/ModulesCustom" <<'JSONC'
//* ---- 💫 https://github.com/LinuxBeginnings 💫 ---- *//
/* Custom Modules */
{
"custom/browser": {
	"format": " ",
	"on-click": "xdg-open https://",
	"tooltip": true,
},
"custom/separator#dot": {
	"format": "",
	"interval": "once",
	"tooltip": false
},
"custom/separator#dot-line": {
	"format": "",
	"interval": "once",
	"tooltip": false
},
"custom/separator#line": {
	"format": "|",
	"interval": "once",
	"tooltip": false
},
"custom/separator#blank": {
	"format": " ",
	"interval": "once",
	"tooltip": false
},
"custom/separator#blank_2": {
	"format": "  ",
	"interval": "once",
	"tooltip": false
},
"custom/separator#blank_3": {
	"format": "   ",
	"interval": "once",
	"tooltip": false
},
}
JSONC
  ln -sf "$HYPR/waybar/configs/TOP-Default" "$HYPR/waybar/config"

  # Seed user_keybinds.lua
  cat >"$UC/user_keybinds.lua" <<'LUA'
bind("SUPER", "Return", exec_cmd("kitty"), { description = "Terminal" })
bind("SUPER", "E", exec_cmd("thunar"), { description = "File Manager" })
unbind("SUPER", "Q")
LUA

  # Seed system_keybinds.lua
  cat >"$SYS/system_keybinds.lua" <<'LUA'
bind("SUPER", "C", exec_cmd("google-chrome"), { description = "Browser" })
bind("SUPER", "Q", dispatch("killactive"), { description = "Close Window" })
LUA

  # Seed the UserConfigs files the settings engine writes into.
  cat >"$UC/user_settings.lua" <<'LUA'
-- User settings overrides template.
-- Add your personal hl.config(...) values here.

hl.config({
  input = {
    kb_layout = "us",
    repeat_rate = 50,
  },
})
LUA
  cat >"$UC/user_decorations.lua" <<'LUA'
-- User decorations overrides.
hl.config({
  decoration = {
    rounding = 10,
  },
})
LUA
  cat >"$UC/user_animations.lua" <<'LUA'
-- User animations overrides.
LUA
  cat >"$UC/user_defaults.lua" <<'LUA'
-- User defaults overrides template.
KOOLDOTS_DEFAULTS = KOOLDOTS_DEFAULTS or {}
KOOLDOTS_DEFAULTS.edit = "kooldots-test-editor"
LUA

  # Seed user_window_rules.lua
  cat >"$UC/user_window_rules.lua" <<'LUA'
apply_window_rule({
  name = "test-float-pavu",
  match = { class = "^(pavucontrol)$" },
  float = true,
  center = true,
  size = "600 400",
})
LUA

  # Seed user_layer_rules.lua
  cat >"$UC/user_layer_rules.lua" <<'LUA'
apply_layer_rule({
  name = "user-layer-rofi-blur",
  match = { namespace = "rofi" },
  blur = true,
  ignore_alpha = 0,
})
LUA

  # Seed user_env.lua. The examples stay commented, as they are in the shipped
  # template, and must survive every write the engine makes.
  cat >"$UC/user_env.lua" <<'LUA'
-- User environment overrides template.
-- Examples:
-- hl.env("GDK_SCALE", "1")
-- hl.env("QT_SCALE_FACTOR", "1")

hl.env("WEATHER_UNITS", "metric")
LUA

  # Seed user_startup.lua
  cat >"$UC/user_startup.lua" <<'LUA'
local startup_commands = {
  "blueman-applet",
  -- "kdeconnect-app",
  "nm-applet --indicator",
}

local function run_startup_commands()
  for _, cmd in ipairs(startup_commands) do
    exec_once(cmd)
  end
end
LUA

  # Seed the shipped defaults the settings engine reads from lua/.
  mkdir -p "$HYPR/lua"
  cat >"$HYPR/lua/layer_rules.lua" <<'LUA'
apply_layer_rule({
  name = "system-layer-rofi",
  match = { namespace = "rofi" },
  blur = true,
  ignore_alpha = 0,
  animation = "slide",
})
LUA
  cat >"$HYPR/lua/settings.lua" <<'LUA'
hl.config({
  input = {
    kb_layout = "us",
    repeat_rate = 50,
  },
})
hl.config({
  misc = {
    vrr = 0,
  },
})
hl.config({
  ecosystem = {
    no_update_news = true,
    no_donation_nag = true,
  },
})
LUA
  cat >"$HYPR/lua/decorations.lua" <<'LUA'
hl.config({
  decoration = {
    rounding = 10,
    blur = {
      size = 6,
    },
  },
})
LUA
  cat >"$HYPR/lua/animations.lua" <<'LUA'
hl.config({
  animations = {
    enabled = true,
  },
})
LUA
  # The shipped environment file. KITTY_CONFIG_DIRECTORY is built from an
  # expression, which the engine must list without ever rewriting it.
  cat >"$HYPR/lua/env.lua" <<'LUA'
hl.env("DOTS_VERSION", "3.0.0-dev")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
local configHome = os.getenv("XDG_CONFIG_HOME") or ""
hl.env("KITTY_CONFIG_DIRECTORY", configHome .. "/hypr/UserConfigs")
LUA
}

# Every path the engine reads is set explicitly, so the suite cannot be
# influenced by KOOLDOTS_* values left in the caller's environment. PATH is
# prefixed with the stub bin so edit-file resolves the stub and nothing else.
run_engine() {
  env PATH="$WORK/bin:$PATH" \
      KOOLDOTS_TEST_EDITOR_LOG="$EDITOR_LOG" \
      KOOLDOTS_TEST_WAYBAR_LOG="$WAYBAR_LOG" \
      KOOLDOTS_WAYBAR_STARTUP="$WAYBAR_STUB" \
      KOOLDOTS_HYPR_DIR="$HYPR" \
      KOOLDOTS_USER_CONFIGS="$UC" \
      KOOLDOTS_SYSTEM_CONFIGS="$SYS" \
      KOOLDOTS_WAYBAR_DIR="$HYPR/waybar" \
      KOOLDOTS_ANIMATIONS_DIR="$HYPR/animations" \
      KOOLDOTS_SCRIPTS_DIR="$SCRIPT_DIR" \
      KOOLDOTS_ENGINE_PY="$SCRIPT_DIR/KoolSettingsEngine.py" \
      KOOLDOTS_BACKUP_DIR="$STATE/hypr/backups" \
      KOOLDOTS_ERROR_LOG="$STATE/hypr/kooldots-settings-errors.log" \
      XDG_CONFIG_HOME="$INST/.config" \
      XDG_STATE_HOME="$STATE" \
      bash "$ENGINE" "$@"
}

# --- 1. System Info -----------------------------------------------------------
seed_test_env

it "reports system info as valid JSON"
info_json=$(run_engine get-info)
assert_contains "$info_json" '"dots_version":' "dots_version missing"
assert_contains "$info_json" '"hyprland_version":' "hyprland_version missing"
assert_contains "$info_json" '"distro":' "distro missing" && pass_msg

it "reports the distro identity and the logo glyph for the Home screen"
assert_contains "$info_json" '"distro_id":' "distro_id missing"
assert_contains "$info_json" '"distro_icon":' "distro_icon missing"
assert_contains "$info_json" '\uf3' "distro_icon should be a Nerd Font linux glyph" && pass_msg

# --- 2. Keybindings Listing & Source Tagging ----------------------------------
it "lists keybinds and accurately tags User vs System sources"
kb_json=$(run_engine list-keybinds)
assert_contains "$kb_json" '"chord": "SUPER+Return"' "SUPER+Return missing"
assert_contains "$kb_json" '"source": "user"' "user source missing"
assert_contains "$kb_json" '"chord": "SUPER+C"' "SUPER+C missing"
assert_contains "$kb_json" '"source": "system"' "system source missing" && pass_msg

it "identifies unbind calls in UserConfigs"
assert_contains "$kb_json" '"is_unbind": true' "unbind record missing" && pass_msg

# --- 3. Keybind Validation (Syntax & Duplicates) ------------------------------
it "passes validation on clean user_keybinds.lua"
val_clean=$(run_engine validate-keybinds)
assert_contains "$val_clean" '"valid": true' "clean file should be valid" && pass_msg

it "detects duplicate key combinations in user_keybinds.lua"
cat >>"$UC/user_keybinds.lua" <<'LUA'
bind("SUPER", "Return", exec_cmd("ghostty"), { description = "Duplicate" })
LUA
val_dup=$(run_engine validate-keybinds)
assert_contains "$val_dup" '"valid": false' "duplicate should be invalid"
assert_contains "$val_dup" 'Duplicate key combinations' "duplicate error missing" && pass_msg

it "detects syntax errors in user_keybinds.lua"
cat >"$UC/user_keybinds.lua" <<'LUA'
bind("SUPER", "Return", BROKEN SYNTAX {{{
LUA
val_syn=$(run_engine validate-keybinds || true)
assert_contains "$val_syn" '"valid": false' "syntax error should be invalid" && pass_msg

# --- 4. Window & Layer Rules Listing ------------------------------------------
seed_test_env

it "lists window rules from UserConfigs"
rules_json=$(run_engine list-rules)
assert_contains "$rules_json" '"name": "test-float-pavu"' "rule name missing"
assert_contains "$rules_json" '"rule_type": "window"' "rule_type window missing"
assert_contains "$rules_json" '"source": "user"' "user source missing"
assert_contains "$rules_json" '"float": true' "float action missing" && pass_msg

it "lists layer rules from user and system files with rule_type layer"
assert_contains "$rules_json" '"name": "user-layer-rofi-blur"' "user layer rule missing"
assert_contains "$rules_json" '"rule_type": "layer"' "rule_type layer missing"
assert_contains "$rules_json" '"namespace": "rofi"' "layer rule match namespace missing"
assert_contains "$rules_json" '"name": "system-layer-rofi"' "system layer rule missing" && pass_msg

it "applies a new layer rule into user_layer_rules.lua and deletes it"
apply_l_out=$(run_engine apply-layer-rule "user-layer-test" '{"namespace":"waybar"}' '{"blur":true,"ignore_alpha":0.25}')
assert_contains "$apply_l_out" '"applied": true' "apply-layer-rule failed"
assert_contains "$UC/user_layer_rules.lua" 'user-layer-test' "layer rule not written to file"
del_l_out=$(run_engine delete-layer-rule "user-layer-test")
assert_contains "$del_l_out" '"applied": true' "delete-layer-rule failed"
assert_not_contains "$UC/user_layer_rules.lua" 'user-layer-test' "layer rule still in file after delete" && pass_msg

# --- 5. Startup Commands Listing ----------------------------------------------
it "lists startup commands with enabled status"
startup_json=$(run_engine list-startup)
assert_contains "$startup_json" '"command": "blueman-applet", "enabled": true' "blueman enabled missing"
assert_contains "$startup_json" '"command": "kdeconnect-app", "enabled": false' "kdeconnect disabled missing" && pass_msg

# --- 6. Backup & Revert -------------------------------------------------------
seed_test_env

it "creates backups and reverts file to pre-edit state"
target="$UC/user_keybinds.lua"
orig_content=$(cat "$target")

# Make an edit via apply-keybind
run_engine apply-keybind "SUPER ALT" "K" "exec" "pavucontrol" "Volume mixer" "" "" >/dev/null

assert_contains "$target" 'SUPER ALT' "keybind was not added"
assert_contains "$target" 'pavucontrol' "command was not added"

# Revert
revert_out=$(run_engine revert "$target")
assert_contains "$revert_out" '"reverted": true' "revert failed"
assert_eq "file restored to original content" "$orig_content" "$(cat "$target")"

# --- 7. Error Log Recording & Copying -----------------------------------------
it "records error log entries on failed operations"
log_file="$STATE/hypr/kooldots-settings-errors.log"
assert_contains "$log_file" 'syntax' "syntax step not logged in error log"
assert_contains "$log_file" 'ENVIRONMENT: KoolDots' "environment context missing from error log" && pass_msg

# --- 8. Edit File in Default Editor -------------------------------------------
it "launches edit-file command with valid json output"
edit_out=$(run_engine edit-file "$UC/user_keybinds.lua")
assert_contains "$edit_out" '"edited": true' "edit-file failed"
assert_contains "$edit_out" '"file":' "file missing in edit-file output" && pass_msg

it "edit-file opens the editor configured in user_defaults.lua"
assert_contains "$edit_out" '"editor": "kooldots-test-editor"' \
  "the configured editor was not the one used" && pass_msg

it "edit-file hands the target file to the editor"
# The launch is backgrounded, so poll briefly for the stub's log instead of
# assuming it was written before the engine returned.
for _ in 1 2 3 4 5 6 7 8 9 10; do
  [ -s "$EDITOR_LOG" ] && break
  sleep 0.2
done
assert_contains "$EDITOR_LOG" "$UC/user_keybinds.lua" \
  "the editor was not handed the file" && pass_msg

it "edit-file uses VISUAL then EDITOR then nano when user_defaults.lua is unset"
cat >"$UC/user_defaults.lua" <<'LUA'
KOOLDOTS_DEFAULTS = KOOLDOTS_DEFAULTS or {}
LUA
rm -f "$UC/user_env.lua" "$SYS/system_env.lua"
vis_out=$(VISUAL="kooldots-test-editor" EDITOR="other-editor" run_engine edit-file "$UC/user_keybinds.lua")
assert_contains "$vis_out" '"editor": "kooldots-test-editor"' "VISUAL was not preferred"
ed_out=$(VISUAL="" EDITOR="kooldots-test-editor" run_engine edit-file "$UC/user_keybinds.lua")
assert_contains "$ed_out" '"editor": "kooldots-test-editor"' "EDITOR fallback was not used"
seed_test_env
wait
sleep 0.2
pass_msg

it "nothing this run launched is still alive"
# The regression guard for the leak: no editor, terminal or engine process may
# outlive the suite. $WORK is unique to this run, so a leftover from an earlier
# run cannot be mistaken for one of ours.
if pgrep -f "$WORK" >/dev/null 2>&1; then
  fail "a process from this run is still running: $(pgrep -af "$WORK" | tr '\n' ';')"
else
  pass_msg
fi

# --- 9. Waybar Visual Editor Backend ------------------------------------------
seed_test_env

it "lists waybar configs with active config identification"
wb_configs=$(run_engine list-waybar-configs)
assert_contains "$wb_configs" '"active_config": "TOP-Default"' "active config missing"
assert_contains "$wb_configs" '"name": "TOP-Default"' "TOP-Default missing from configs list" && pass_msg

it "parses waybar layout into left, center, right modules"
wb_layout=$(run_engine get-waybar-layout "TOP-Default")
assert_contains "$wb_layout" '"modules_left": ["hyprland/window"]' "left module missing"
assert_contains "$wb_layout" '"modules_center": ["clock"]' "center module missing"
assert_contains "$wb_layout" '"modules_right": ["tray", "pulseaudio"]' "right module missing"
assert_contains "$wb_layout" '"suggested_clone": "[Custom-1]-TOP-Default"' "suggested clone wrong" && pass_msg

it "extracts all custom modules and separators even when strings contain //"
assert_contains "$wb_layout" '"custom/browser"' "custom/browser missing from available_modules"
assert_contains "$wb_layout" '"custom/separator#dot"' "separator#dot missing"
assert_contains "$wb_layout" '"custom/separator#dot-line"' "separator#dot-line missing"
assert_contains "$wb_layout" '"custom/separator#line"' "separator#line missing"
assert_contains "$wb_layout" '"custom/separator#blank"' "separator#blank missing"
assert_contains "$wb_layout" '"custom/separator#blank_2"' "separator#blank_2 missing"
assert_contains "$wb_layout" '"custom/separator#blank_3"' "separator#blank_3 missing" && pass_msg

it "clones waybar configs and increments custom clone number"
clone1=$(run_engine clone-waybar-config "TOP-Default")
assert_contains "$clone1" '"cloned": true' "clone 1 failed"
assert_contains "$clone1" '"name": "[Custom-1]-TOP-Default"' "clone 1 name incorrect"

clone2=$(run_engine clone-waybar-config "TOP-Default")
assert_contains "$clone2" '"name": "[Custom-2]-TOP-Default"' "clone 2 increment failed"

clone_from_clone=$(run_engine clone-waybar-config "[Custom-1]-TOP-Default")
assert_contains "$clone_from_clone" '"name": "[Custom-3]-TOP-Default"' "cloning from clone failed to increment" && pass_msg

it "saves waybar layout, validates syntax, and updates symlink"
save_out=$(run_engine save-waybar-layout "[Custom-1]-TOP-Default" '["custom/menu"]' '["clock"]' '["tray"]')
assert_contains "$save_out" '"saved": true' "save layout failed"
assert_contains "$save_out" '"activated": true' "activation failed"
assert_eq "symlink points to newly saved layout" "$HYPR/waybar/configs/[Custom-1]-TOP-Default" "$(readlink -f "$HYPR/waybar/config")" && pass_msg

it "restarts waybar after an activated layout save"
# The new layout is a different file behind the `config` symlink, so the bar has
# to be restarted, not merely started: --restart is what takes the running bar
# down first. The restart is backgrounded, so poll for the stub's log.
for _ in 1 2 3 4 5 6 7 8 9 10; do
  [ -s "$WAYBAR_LOG" ] && break
  sleep 0.2
done
assert_contains "$WAYBAR_LOG" '--restart' \
  "waybar was not restarted after apply" && pass_msg

it "leaves waybar alone when the save is not activated"
: >"$WAYBAR_LOG"
run_engine save-waybar-layout "TOP-Default" '["hyprland/window"]' '["clock"]' '["tray"]' false >/dev/null
sleep 0.5
if [ -s "$WAYBAR_LOG" ]; then
  fail "waybar was restarted for a save that was not activated"
else
  pass_msg
fi

it "validates waybar syntax and catches invalid JSONC"
clean_check=$(run_engine validate-waybar-syntax "$HYPR/waybar/configs/TOP-Default")
assert_contains "$clean_check" '"valid": true' "clean config should be valid"

bad_cfg="$HYPR/waybar/configs/broken-cfg"
echo "{ broken: json," > "$bad_cfg"
bad_check=$(run_engine validate-waybar-syntax "$bad_cfg" || true)
assert_contains "$bad_check" '"valid": false' "invalid syntax should be rejected" && pass_msg

# --- 9b. Rename & Delete Layouts ----------------------------------------------
it "refuses to rename a layout onto a name that already exists"
seed_test_env
cp "$HYPR/waybar/configs/TOP-Default" "$HYPR/waybar/configs/keep-me"
overwrite_out=$(run_engine rename-waybar-config "keep-me" "TOP-Default" || true)
assert_contains "$overwrite_out" '"renamed": false' "an existing layout was allowed to be replaced"
assert_contains "$overwrite_out" 'already exists' "the refusal does not say why"
assert_contains "$HYPR/waybar/configs/TOP-Default" '"modules-center": ["clock"]' \
  "the existing layout was overwritten" && pass_msg

it "refuses a rename that names a path"
path_out=$(run_engine rename-waybar-config "keep-me" "../escape" || true)
assert_contains "$path_out" '"renamed": false' "a name containing / was accepted" && pass_msg

it "renames a layout and frees the old name"
rename_out=$(run_engine rename-waybar-config "keep-me" "renamed-copy")
assert_contains "$rename_out" '"renamed": true' "the rename failed"
assert_contains "$rename_out" '"name": "renamed-copy"' "the reply names the wrong file"
if [[ -f "$HYPR/waybar/configs/renamed-copy" ]]; then
  pass_msg
else
  fail "the renamed file was not created"
fi
if [[ -e "$HYPR/waybar/configs/keep-me" ]]; then
  fail "the old name is still on disk"
fi

it "moves the config symlink and restarts waybar when the active layout is renamed"
seed_test_env
run_engine save-waybar-layout "victim" '["hyprland/window"]' '["clock"]' '["tray"]' >/dev/null
: >"$WAYBAR_LOG"
rename_active=$(run_engine rename-waybar-config "victim" "renamed-active")
assert_contains "$rename_active" '"was_active": true' "the rename did not report the active layout"
assert_eq "symlink follows the renamed layout" \
  "$HYPR/waybar/configs/renamed-active" "$(readlink -f "$HYPR/waybar/config")"
for _ in 1 2 3 4 5 6 7 8 9 10; do
  [ -s "$WAYBAR_LOG" ] && break
  sleep 0.2
done
assert_contains "$WAYBAR_LOG" '--restart' \
  "waybar was not restarted after renaming the active layout" && pass_msg

it "deletes a layout that is not in use and leaves the symlink alone"
seed_test_env
cp "$HYPR/waybar/configs/TOP-Default" "$HYPR/waybar/configs/spare"
delete_out=$(run_engine delete-waybar-config "spare")
assert_contains "$delete_out" '"deleted": true' "the delete failed"
assert_contains "$delete_out" '"was_active": false' "a spare layout reported as active"
if [[ -e "$HYPR/waybar/configs/spare" ]]; then
  fail "the deleted file is still on disk"
fi
assert_eq "the symlink still points at the active layout" \
  "$HYPR/waybar/configs/TOP-Default" "$(readlink -f "$HYPR/waybar/config")" && pass_msg

it "deletes the active layout, repoints config, and reloads by symlink"
seed_test_env
run_engine save-waybar-layout "victim2" '["hyprland/window"]' '["clock"]' '["tray"]' >/dev/null
: >"$WAYBAR_LOG"
delete_active=$(run_engine delete-waybar-config "victim2")
assert_contains "$delete_active" '"deleted": true' "the delete failed"
assert_contains "$delete_active" '"was_active": true' "the active layout was not reported"
assert_contains "$delete_active" '"fallback": "TOP-Default"' "the fallback is missing"
assert_eq "config points at the fallback" \
  "$HYPR/waybar/configs/TOP-Default" "$(readlink -f "$HYPR/waybar/config")"
# The reload asks for no name, exactly as the editor does after a delete.
reload_out=$(run_engine get-waybar-layout "")
assert_not_contains "$reload_out" '"error"' "the reload after a delete asked for a missing file"
assert_contains "$reload_out" '"name": "TOP-Default"' "the reload answered the wrong layout"
for _ in 1 2 3 4 5 6 7 8 9 10; do
  [ -s "$WAYBAR_LOG" ] && break
  sleep 0.2
done
assert_contains "$WAYBAR_LOG" '--restart' \
  "waybar was not restarted after deleting the active layout" && pass_msg

it "reloads an existing layout when the config symlink dangles"
# The state this guards against: `config` points at a file that is gone, so a
# reload by name answers "Config file not found" over a delete that worked.
seed_test_env
ln -sfn "$HYPR/waybar/configs/gone" "$HYPR/waybar/config"
dangling_out=$(run_engine get-waybar-layout "")
assert_not_contains "$dangling_out" '"error"' "a dangling symlink still fails the reload"
assert_contains "$dangling_out" '"name": "TOP-Default"' "the fallback layout was not used" && pass_msg

it "refuses to delete the last remaining layout"
seed_test_env
last_out=$(run_engine delete-waybar-config "TOP-Default" || true)
assert_contains "$last_out" '"deleted": false' "the last layout was deleted"
assert_contains "$last_out" 'last layout' "the refusal does not say why"
if [[ -f "$HYPR/waybar/configs/TOP-Default" ]]; then
  pass_msg
else
  fail "the last layout is gone"
fi

# --- 10. Settings Model (defaults + overrides) --------------------------------
seed_test_env

it "reports every shipped default with its group and target file"
settings_json=$(run_engine get-settings)
assert_contains "$settings_json" '"key": "input.kb_layout"' "kb_layout missing"
assert_contains "$settings_json" '"default": "us"' "kb_layout default missing"
assert_contains "$settings_json" '"target": "user_settings.lua"' "target file missing"
assert_contains "$settings_json" '"key": "decoration.blur.size"' "blur size missing"
assert_contains "$settings_json" '"target": "user_decorations.lua"' "decorations target missing" && pass_msg

it "marks an untouched setting as not overridden"
assert_contains "$settings_json" '"overridden": false' "defaults should not read as overridden" && pass_msg

it "reads EDITOR and VISUAL defaults from the session environment"
seed_test_env
cat >"$UC/user_defaults.lua" <<'LUA'
-- User defaults overrides template.
KOOLDOTS_DEFAULTS = KOOLDOTS_DEFAULTS or {}
-- KOOLDOTS_DEFAULTS.edit = "nvim"
-- KOOLDOTS_DEFAULTS.visual = "nvim"
LUA
rm -f "$UC/user_env.lua" "$SYS/system_env.lua"
env_settings=$(EDITOR=env-nvim VISUAL=env-code run_engine get-settings)
assert_contains "$env_settings" '"value": "env-nvim", "default": "env-nvim"' \
  "EDITOR from the environment was not used"
assert_contains "$env_settings" '"value": "env-code", "default": "env-code"' \
  "VISUAL from the environment was not used" && pass_msg

it "reads EDITOR and VISUAL from user_env.lua and system_env.lua"
cat >"$SYS/system_env.lua" <<'LUA'
hl.env("EDITOR", "system-editor")
hl.env("VISUAL", "system-visual")
LUA
cat >"$UC/user_env.lua" <<'LUA'
hl.env("EDITOR", "user-editor")
LUA
env_settings=$(EDITOR=shell-editor VISUAL=shell-visual run_engine get-settings)
assert_contains "$env_settings" '"value": "user-editor", "default": "user-editor"' \
  "EDITOR from user_env.lua was not used"
assert_contains "$env_settings" '"value": "system-visual", "default": "system-visual"' \
  "VISUAL from system_env.lua was not used" && pass_msg

it "falls back to an installed editor instead of nano when none is set"
seed_test_env
rm -f "$UC/user_env.lua" "$SYS/system_env.lua"
cat >"$UC/user_defaults.lua" <<'LUA'
-- User defaults overrides template.
KOOLDOTS_DEFAULTS = KOOLDOTS_DEFAULTS or {}
LUA
cat >"$WORK/bin/nvim" <<'EOS'
#!/usr/bin/env bash
exit 0
EOS
chmod +x "$WORK/bin/nvim"
fallback_settings=$(EDITOR= VISUAL= run_engine get-settings)
assert_contains "$fallback_settings" '"value": "nvim", "default": "nvim"' \
  "installed nvim was not used as the editor fallback"
assert_contains "$fallback_settings" '"value": "nvim", "default": "nvim"' \
  "VISUAL did not follow the editor fallback" && pass_msg

it "applies a setting into a managed block and marks it overridden"
apply_out=$(run_engine apply-settings '[{"target":"user_settings.lua","key":"input.kb_layout","value":"fr"}]')
assert_contains "$apply_out" '"applied": true' "apply-settings failed"
assert_contains "$UC/user_settings.lua" 'KOOLDOTS CONTROL CENTER (managed)' "managed block missing"
assert_contains "$UC/user_settings.lua" 'kb_layout = "fr"' "value not written"

settings_after=$(run_engine get-settings)
assert_contains "$settings_after" '"value": "fr"' "override value missing"
assert_contains "$settings_after" '"overridden": true' "override not flagged" && pass_msg

it "is idempotent across repeated applies"
before_apply=$(cat "$UC/user_settings.lua")
run_engine apply-settings '[{"target":"user_settings.lua","key":"input.kb_layout","value":"fr"}]' >/dev/null
assert_eq "file unchanged on a second identical apply" "$before_apply" "$(cat "$UC/user_settings.lua")" && pass_msg

it "preserves hand-written content outside the managed block"
assert_contains "$UC/user_settings.lua" 'User settings overrides template' "original header was lost" && pass_msg

it "reset-setting removes the override and restores the shipped default"
reset_out=$(run_engine reset-setting user_settings.lua input.kb_layout)
assert_contains "$reset_out" '"applied": true' "reset-setting failed"
settings_reset=$(run_engine get-settings)
assert_contains "$settings_reset" '"value": "us"' "default not restored"
if grep -q 'KOOLDOTS CONTROL CENTER' "$UC/user_settings.lua"; then
  fail "the managed block should be dropped when it becomes empty"
else
  pass_msg
fi

it "rejects an invalid render without touching the target"
seed_test_env
stub="$WORK/stub-engine.py"
cat >"$stub" <<PYEOF
import json, os
print(json.dumps({"files": [{"path": os.path.join(os.environ["KOOLDOTS_USER_CONFIGS"], "user_settings.lua"),
                             "content": "hl.config({ input = { kb_layout = } })\n"}], "errors": []}))
PYEOF
before_bad=$(cat "$UC/user_settings.lua")
bad_out=$(env KOOLDOTS_HYPR_DIR="$HYPR" KOOLDOTS_USER_CONFIGS="$UC" \
              KOOLDOTS_BACKUP_DIR="$STATE/hypr/backups" \
              KOOLDOTS_ERROR_LOG="$STATE/hypr/kooldots-settings-errors.log" \
              KOOLDOTS_ENGINE_PY="$stub" bash "$ENGINE" apply-settings '[{"target":"user_settings.lua","key":"input.kb_layout","value":"fr"}]')
assert_contains "$bad_out" '"applied": false' "invalid render should be rejected"
assert_eq "target file untouched after a rejected render" "$before_bad" "$(cat "$UC/user_settings.lua")"

it "logs the rejected render to the error log"
assert_contains "$STATE/hypr/kooldots-settings-errors.log" 'lua_syntax' "rejected render not logged" && pass_msg

# --- 10b. Environment Variables -----------------------------------------------
# The shipped values live in lua/env.lua and the user's own entries in
# UserConfigs/user_env.lua. env-list merges the two by variable name, and
# apply-env writes the user's entries into a managed block in that file, with a
# switched-off variable commented out - the same shape WaybarFont.sh and copy.sh
# write when they clear an override.
seed_test_env

it "lists the shipped environment variables and the user's own"
env_json=$(run_engine env-list)
assert_contains "$env_json" '"name": "GDK_BACKEND", "value": "wayland,x11,*"' "shipped value missing"
assert_contains "$env_json" '"source": "system"' "system source missing"
assert_contains "$env_json" '"name": "WEATHER_UNITS", "value": "metric"' "user value missing"
assert_contains "$env_json" '"source": "user"' "user source missing" && pass_msg

it "leaves the shipped template's example lines out of the list"
assert_not_contains "$env_json" 'GDK_SCALE' "a commented example was listed as an entry" && pass_msg

printf '%s' "$env_json" >"$WORK/env.json"
assert_json_eq "$WORK/env.json" '[.entries[] | select(.name == "DOTS_VERSION")][0].readonly' true
assert_json_eq "$WORK/env.json" '[.entries[] | select(.name == "KITTY_CONFIG_DIRECTORY")][0].readonly' true
assert_json_eq "$WORK/env.json" '[.entries[] | select(.name == "GDK_BACKEND")][0].readonly' false
assert_json_eq "$WORK/env.json" '[.entries[] | select(.name == "WEATHER_UNITS")][0].has_default' false

it "applies an edited shipped value into the managed block"
env_apply=$(run_engine apply-env '{"known":["GDK_BACKEND","WEATHER_UNITS"],"entries":[{"name":"GDK_BACKEND","value":"wayland","enabled":true},{"name":"WEATHER_UNITS","value":"metric","enabled":true}]}')
assert_contains "$env_apply" '"applied": true' "apply-env failed"
assert_contains "$UC/user_env.lua" 'KOOLDOTS CONTROL CENTER (managed)' "managed block missing"
assert_contains "$UC/user_env.lua" 'hl.env("GDK_BACKEND", "wayland")' "the override was not written"
assert_contains "$UC/user_env.lua" 'User environment overrides template' "the file header was lost"
assert_contains "$UC/user_env.lua" '-- hl.env("GDK_SCALE", "1")' "the example lines were lost" && pass_msg

it "reports the override against the shipped default it replaces"
printf '%s' "$(run_engine env-list)" >"$WORK/env2.json"
assert_json_eq "$WORK/env2.json" '[.entries[] | select(.name == "GDK_BACKEND")][0].value' wayland
assert_json_eq "$WORK/env2.json" '[.entries[] | select(.name == "GDK_BACKEND")][0].default' 'wayland,x11,*'
assert_json_eq "$WORK/env2.json" '[.entries[] | select(.name == "GDK_BACKEND")][0].overridden' true
assert_json_eq "$WORK/env2.json" '[.entries[] | select(.name == "GDK_BACKEND")][0].enabled' true

it "comments a switched-off line out and keeps the shipped value in effect"
run_engine apply-env '{"known":["GDK_BACKEND","WEATHER_UNITS"],"entries":[{"name":"GDK_BACKEND","value":"wayland","enabled":false},{"name":"WEATHER_UNITS","value":"metric","enabled":true}]}' >/dev/null
assert_contains "$UC/user_env.lua" '-- hl.env("GDK_BACKEND", "wayland")' "the line was not commented out"
printf '%s' "$(run_engine env-list)" >"$WORK/env3.json"
assert_json_eq "$WORK/env3.json" '[.entries[] | select(.name == "GDK_BACKEND")][0].enabled' false
assert_json_eq "$WORK/env3.json" '[.entries[] | select(.name == "GDK_BACKEND")][0].value' wayland
assert_json_eq "$WORK/env3.json" '[.entries[] | select(.name == "GDK_BACKEND")][0].default' 'wayland,x11,*'
assert_json_eq "$WORK/env3.json" '[.entries[] | select(.name == "GDK_BACKEND")][0].overridden' false

it "drops a deleted variable and leaves the rest of the file alone"
run_engine apply-env '{"known":["GDK_BACKEND","WEATHER_UNITS"],"entries":[{"name":"WEATHER_UNITS","value":"metric","enabled":true}]}' >/dev/null
assert_not_contains "$UC/user_env.lua" 'GDK_BACKEND' "the deleted variable is still in the file"
assert_contains "$UC/user_env.lua" 'hl.env("WEATHER_UNITS", "metric")' "the kept variable was lost"
assert_contains "$UC/user_env.lua" 'User environment overrides template' "the file header was lost" && pass_msg

it "moves a hand-written line into the managed block"
seed_test_env
printf '\nhl.env("HAND_WRITTEN", "yes")\n' >>"$UC/user_env.lua"
run_engine apply-env '{"known":["WEATHER_UNITS","HAND_WRITTEN"],"entries":[{"name":"WEATHER_UNITS","value":"metric","enabled":true},{"name":"HAND_WRITTEN","value":"yes","enabled":true}]}' >/dev/null
assert_contains "$UC/user_env.lua" 'KOOLDOTS CONTROL CENTER (managed)' "managed block missing"
assert_count 1 "$UC/user_env.lua" 'HAND_WRITTEN'
assert_contains "$UC/user_env.lua" 'User environment overrides template' "the file header was lost" && pass_msg

it "keeps a line that was written while the panel was open"
seed_test_env
run_engine apply-env '{"known":["WEATHER_UNITS"],"entries":[{"name":"WEATHER_UNITS","value":"metric","enabled":true}]}' >/dev/null
printf '\nhl.env("WRITTEN_WHILE_OPEN", "1")\n' >>"$UC/user_env.lua"
run_engine apply-env '{"known":["WEATHER_UNITS"],"entries":[{"name":"WEATHER_UNITS","value":"imperial","enabled":true}]}' >/dev/null
assert_contains "$UC/user_env.lua" 'WRITTEN_WHILE_OPEN' "a line the panel never showed was dropped"
assert_contains "$UC/user_env.lua" 'hl.env("WEATHER_UNITS", "imperial")' "the panel's own edit was not written" && pass_msg

it "refuses an invalid variable name without touching the file"
before_env=$(cat "$UC/user_env.lua")
bad_env=$(run_engine apply-env '{"entries":[{"name":"2BAD","value":"x","enabled":true}]}' || true)
assert_contains "$bad_env" '"applied": false' "an invalid name was accepted"
assert_contains "$bad_env" 'Invalid environment variable name' "the refusal does not say why"
assert_eq "user_env.lua untouched after a rejected name" "$before_env" "$(cat "$UC/user_env.lua")"

it "refuses a write to DOTS_VERSION"
dots_env=$(run_engine apply-env '{"entries":[{"name":"DOTS_VERSION","value":"9.9.9","enabled":true}]}' || true)
assert_contains "$dots_env" 'read-only' "DOTS_VERSION was written" && pass_msg

it "never rewrites a shipped value built from an expression"
before_computed=$(cat "$HYPR/lua/env.lua")
run_engine apply-env '{"known":["KITTY_CONFIG_DIRECTORY"],"entries":[{"name":"WEATHER_UNITS","value":"metric","enabled":true}]}' >/dev/null
assert_eq "lua/env.lua untouched" "$before_computed" "$(cat "$HYPR/lua/env.lua")"
assert_contains "$UC/user_env.lua" 'hl.env("WEATHER_UNITS", "metric")' "the user entry was not written"
if grep -qF 'KITTY_CONFIG_DIRECTORY' "$UC/user_env.lua"; then
  fail "a computed shipped value was copied into the user file"
else
  pass_msg
fi

it "the toggles follow the weather line's switch"
seed_test_env
run_engine apply-env '{"known":["WEATHER_UNITS"],"entries":[{"name":"WEATHER_UNITS","value":"imperial","enabled":true}]}' >/dev/null
assert_contains "$(run_engine get-toggles)" '"weather_units": "imperial"' "an enabled line was not read"
run_engine apply-env '{"known":["WEATHER_UNITS"],"entries":[{"name":"WEATHER_UNITS","value":"imperial","enabled":false}]}' >/dev/null
assert_contains "$UC/user_env.lua" '-- hl.env("WEATHER_UNITS", "imperial")' "the line was not commented out"
assert_contains "$(run_engine get-toggles)" '"weather_units": "metric"' "a switched-off line still applied" && pass_msg

# --- 10c. Animation Presets (config/hypr/animations) --------------------------
seed_test_env

it "list-animations reports available animation files and default label when unset"
anim_json=$(run_engine list-animations)
assert_contains "$anim_json" '"current": ""' "current should be empty when comment-only template is in place"
assert_contains "$anim_json" '"current_label": "default"' "current_label should be default"
assert_contains "$anim_json" '"00-default"' "00-default missing from animations list"
assert_contains "$anim_json" '"03- Disable Animation"' "03- Disable Animation missing from animations list"
assert_contains "$anim_json" '"HYDE - optimized"' "HYDE - optimized missing from animations list" && pass_msg

it "apply-animation copies the selected preset into user_animations.lua and records it"
anim_apply=$(run_engine apply-animation "HYDE - optimized")
assert_contains "$anim_apply" '"applied": true' "apply-animation failed"
assert_contains "$anim_apply" '"preset": "HYDE - optimized"' "preset name not returned"
assert_eq "preset copied verbatim into user_animations.lua" \
  "$(cat "$HYPR/animations/HYDE - optimized.lua")" "$(cat "$UC/user_animations.lua")"
assert_contains "$UC/.current_animation" 'HYDE - optimized' "preset not recorded in .current_animation"

anim_after=$(run_engine list-animations)
assert_contains "$anim_after" '"current": "HYDE - optimized"' "active animation not detected"
assert_contains "$anim_after" '"current_label": "HYDE - optimized"' "current_label not updated" && pass_msg

it "revert restores user_animations.lua and clears stale .current_animation"
rev_anim=$(run_engine revert "$UC/user_animations.lua")
assert_contains "$rev_anim" '"reverted": true' "revert user_animations.lua failed"
anim_reverted=$(run_engine list-animations)
assert_contains "$anim_reverted" '"current": ""' "current should be empty after reverting to template"
assert_contains "$anim_reverted" '"current_label": "default"' "current_label should return to default" && pass_msg

it "apply-animation rejects unknown or unsafe preset names"
bad_anim=$(run_engine apply-animation "NoSuchPreset" || true)
assert_contains "$bad_anim" '"applied": false' "unknown preset should fail"
path_anim=$(run_engine apply-animation "../escape" || true)
assert_contains "$path_anim" '"applied": false' "path traversal preset should fail" && pass_msg

# --- 11. Startup Persistence --------------------------------------------------
it "apply-startup rewrites the startup table and preserves the rest of the file"
seed_test_env
startup_out=$(run_engine apply-startup '[{"command":"blueman-applet","enabled":true},{"command":"kdeconnect-app","enabled":false}]')
assert_contains "$startup_out" '"applied": true' "apply-startup failed"
assert_contains "$UC/user_startup.lua" '"blueman-applet",' "enabled entry missing"
assert_contains "$UC/user_startup.lua" '-- "kdeconnect-app",' "disabled entry should be commented"
assert_contains "$UC/user_startup.lua" 'exec_once' "the rest of the file was lost" && pass_msg

it "round-trips the startup list through list-startup"
startup_rt=$(run_engine list-startup)
assert_contains "$startup_rt" '"command": "blueman-applet", "enabled": true' "blueman not enabled"
assert_contains "$startup_rt" '"command": "kdeconnect-app", "enabled": false' "kdeconnect not disabled" && pass_msg

# --- 12. Monitors & Toggles ---------------------------------------------------
it "list-monitors returns a JSON array"
monitors_json=$(run_engine list-monitors)
assert_contains "$monitors_json" '[' "monitors should be a JSON array" && pass_msg

it "get-toggles reports clock format and game mode state"
toggles_json=$(run_engine get-toggles)
assert_contains "$toggles_json" '"clock_format":' "clock_format missing"
assert_contains "$toggles_json" '"game_mode":' "game_mode missing"
assert_contains "$toggles_json" '"weather_units":' "weather_units missing" && pass_msg

it "get-toggles reads the auto-rotation opt-in"
mkdir -p "$INST/autorotate"; touch "$INST/autorotate/enabled"
toggles_json=$(run_engine get-toggles)
rm -f "$INST/autorotate/enabled"
assert_contains "$toggles_json" '"autorotate_installed": true' "installed opt-in not reported"
assert_contains "$toggles_json" '"autorotate_enabled": true' "auto-rotation should default to on" && pass_msg

it "set-toggle autorotate refuses when it is not installed"
auto_out=$(run_engine set-toggle autorotate)
assert_contains "$auto_out" '"toggled": false' "toggled without the opt-in"
assert_contains "$auto_out" 'not enabled' "the reason is missing" && pass_msg

it "get-toggles reports both Hyprland banners disabled by default"
toggles_default=$(run_engine get-toggles)
assert_contains "$toggles_default" '"update_news_enabled": false' "update banner should be disabled by default"
assert_contains "$toggles_default" '"donation_nag_enabled": false' "support request should be disabled by default" && pass_msg

it "set-toggle update_news enables the banner through a managed override"
upd_out=$(run_engine set-toggle update_news)
assert_contains "$upd_out" '"toggled": true' "update_news toggle failed"
assert_contains "$UC/user_settings.lua" 'no_update_news = false' "override not written"
toggles_upd=$(run_engine get-toggles)
assert_contains "$toggles_upd" '"update_news_enabled": true' "update banner state did not change" && pass_msg

it "set-toggle donation_nag enables the support request through a managed override"
nag_out=$(run_engine set-toggle donation_nag)
assert_contains "$nag_out" '"toggled": true' "donation_nag toggle failed"
assert_contains "$UC/user_settings.lua" 'no_donation_nag = false' "override not written"
toggles_nag=$(run_engine get-toggles)
assert_contains "$toggles_nag" '"donation_nag_enabled": true' "support request state did not change" && pass_msg

it "set-toggle returns a banner to its shipped default"
run_engine set-toggle update_news >/dev/null
toggles_back=$(run_engine get-toggles)
assert_contains "$toggles_back" '"update_news_enabled": false' "update banner was not restored" && pass_msg

it "get-toggles reports kitty, ghostty, witty, foot, superfile, zsh, rofi and global theme states"
seed_test_env
mkdir -p "$UC/kitty-themes" "$HYPR/rofi" "$STATE/hypr" "$WORK/superfile"
cat >"$UC/kitty.conf" <<'EOF'
include ~/.config/hypr/UserConfigs/kitty-themes/01-Wallust.conf
EOF
cat >"$UC/ghostty.conf" <<'EOF'
theme = "Catppuccin Mocha"
EOF
cat >"$UC/witty.conf" <<'EOF'
theme = "Dracula"
EOF
cat >"$UC/foot.ini" <<'EOF'
include=/usr/share/foot/themes/catppuccin-mocha
EOF
cat >"$WORK/superfile/config.toml" <<'EOF'
theme = "tokyonight"
EOF
cat >"$INST/.zshrc" <<'EOF'
ZSH_THEME="agnoster"
EOF
cat >"$HYPR/rofi/config.rasi" <<'EOF'
@theme "~/.config/hypr/rofi/themes/KooL_style-4.rasi"
EOF
printf 'Catppuccin-Mocha\n' >"$STATE/hypr/global_theme"
toggles_terms=$(KOOLDOTS_SUPERFILE_DIR="$WORK/superfile" ZDOTDIR="$INST" XDG_CACHE_HOME="$WORK/cache" run_engine get-toggles)
assert_contains "$toggles_terms" '"kitty_theme": "Set by wallpaper"' "kitty theme not reported"
assert_contains "$toggles_terms" '"ghostty_theme": "Catppuccin Mocha"' "ghostty theme not reported"
assert_contains "$toggles_terms" '"witty_theme": "Dracula"' "witty theme not reported"
assert_contains "$toggles_terms" '"foot_theme": "catppuccin-mocha"' "foot theme not reported"
assert_contains "$toggles_terms" '"superfile_theme": "tokyonight"' "superfile theme not reported"
assert_contains "$toggles_terms" '"foot_server_running":' "foot_server_running not reported"
assert_contains "$toggles_terms" '"foot_server_enabled": false' "foot_server_enabled not reported"
assert_contains "$toggles_terms" '"zsh_theme": "agnoster"' "zsh theme not reported"
assert_contains "$toggles_terms" '"rofi_theme": "KooL_style-4"' "rofi theme not reported"
assert_contains "$toggles_terms" '"global_theme": "Catppuccin-Mocha"' "global theme not reported" && pass_msg

it "list-terminal-themes and apply-terminal-theme support rofi themes"
seed_test_env
mkdir -p "$HYPR/rofi/themes"
for t in KooL_style-1 KooL_style-4; do
  touch "$HYPR/rofi/themes/$t.rasi"
done
cat >"$HYPR/rofi/config.rasi" <<'EOF'
@theme "~/.config/hypr/rofi/themes/KooL_style-1.rasi"
EOF
rofi_list=$(HOME="$INST" run_engine list-terminal-themes rofi)
assert_contains "$rofi_list" '"terminal": "rofi"' "rofi terminal name missing"
assert_contains "$rofi_list" '"current": "KooL_style-1"' "rofi current theme missing"
assert_contains "$rofi_list" '"KooL_style-4"' "KooL_style-4 missing from rofi themes"
rofi_apply=$(HOME="$INST" run_engine apply-terminal-theme rofi KooL_style-4)
assert_contains "$rofi_apply" '"applied": true' "apply-terminal-theme rofi failed"
assert_contains "$HYPR/rofi/config.rasi" 'KooL_style-4.rasi' "rofi theme not written to config.rasi" && pass_msg

it "list-terminal-themes and apply-terminal-theme support global wallust themes"
seed_test_env
mkdir -p "$WORK/cache" "$STATE/hypr"
printf 'Catppuccin-Mocha\nGruvbox-Dark\n' >"$WORK/cache/wallust_theme_list.txt"
printf 'Gruvbox-Dark\n' >"$STATE/hypr/global_theme"
global_list=$(XDG_CACHE_HOME="$WORK/cache" HOME="$INST" run_engine list-terminal-themes global)
assert_contains "$global_list" '"terminal": "global"' "global terminal name missing"
assert_contains "$global_list" '"current": "Gruvbox-Dark"' "global current theme missing"
assert_contains "$global_list" '"Theme set by wallpaper"' "Theme set by wallpaper missing from global themes"
assert_contains "$global_list" '"Catppuccin-Mocha"' "Catppuccin-Mocha missing from global themes"
global_reset=$(XDG_CACHE_HOME="$WORK/cache" HOME="$INST" run_engine apply-terminal-theme global "Theme set by wallpaper")
assert_contains "$global_reset" '"applied": true' "apply-terminal-theme global reset failed"
if [[ -f "$STATE/hypr/global_theme" ]]; then
  fail "global_theme state file should be removed when reset to wallpaper"
else
  pass_msg
fi

it "list-terminal-themes reports available themes and current selection"
seed_test_env
mkdir -p "$UC/kitty-themes" "$HYPR/rofi"
touch "$HYPR/rofi/config-kitty-theme.rasi"
for t in 00-Default 01-Wallust Nord Dracula; do
  touch "$UC/kitty-themes/$t.conf"
done
printf 'include ~/.config/hypr/UserConfigs/kitty-themes/Nord.conf\n' >"$UC/kitty.conf"
kitty_list=$(run_engine list-terminal-themes kitty)
assert_contains "$kitty_list" '"terminal": "kitty"' "terminal name missing"
assert_contains "$kitty_list" '"current": "Nord"' "current theme missing"
assert_contains "$kitty_list" '"themes":' "themes array missing"
assert_contains "$kitty_list" '"Set by wallpaper"' "Set by wallpaper missing"
assert_contains "$kitty_list" '"Dracula"' "Dracula missing" && pass_msg

it "apply-terminal-theme modifies terminal config and updates active theme"
seed_test_env
mkdir -p "$UC/kitty-themes" "$HYPR/rofi"
touch "$HYPR/rofi/config-kitty-theme.rasi"
touch "$UC/kitty-themes/Dracula.conf"
touch "$UC/kitty-themes/01-Wallust.conf"
printf 'include ~/.config/hypr/UserConfigs/kitty-themes/01-Wallust.conf\n' >"$UC/kitty.conf"
apply_out=$(run_engine apply-terminal-theme kitty Dracula)
assert_contains "$apply_out" '"applied": true' "apply-terminal-theme failed"
assert_contains "$UC/kitty.conf" 'kitty-themes/Dracula.conf' "theme not written to kitty.conf"
toggles_after=$(run_engine get-toggles)
assert_contains "$toggles_after" '"kitty_theme": "Dracula"' "get-toggles did not reflect applied theme" && pass_msg

it "list-terminal-themes and apply-terminal-theme support zsh themes"
seed_test_env
mkdir -p "$INST/.oh-my-zsh/themes"
for t in agnoster robbyrussell xiong-chiamiov-plus; do
  printf '# %s\n' "$t" >"$INST/.oh-my-zsh/themes/$t.zsh-theme"
done
cat >"$INST/.zshrc" <<EOF
export ZSH="$INST/.oh-my-zsh"
ZSH_THEME="robbyrussell"
EOF
zsh_list=$(ZSH="" ZSH_CUSTOM="" ZDOTDIR="$INST" HOME="$INST" run_engine list-terminal-themes zsh)
assert_contains "$zsh_list" '"terminal": "zsh"' "zsh terminal name missing"
assert_contains "$zsh_list" '"current": "robbyrussell"' "zsh current theme missing"
assert_contains "$zsh_list" '"Random"' "Random missing from zsh themes"
assert_contains "$zsh_list" '"xiong-chiamiov-plus"' "xiong-chiamiov-plus missing from zsh themes"
zsh_apply=$(ZSH="" ZSH_CUSTOM="" ZDOTDIR="$INST" HOME="$INST" run_engine apply-terminal-theme zsh xiong-chiamiov-plus)
assert_contains "$zsh_apply" '"applied": true' "apply-terminal-theme zsh failed"
assert_contains "$INST/.zshrc" 'ZSH_THEME="xiong-chiamiov-plus"' "ZSH_THEME not updated in .zshrc" && pass_msg

it "set-toggle app_launcher swaps SUPER+D and SUPER+SHIFT+R in user_keybinds.lua"
seed_test_env
toggles_init=$(run_engine get-toggles)
assert_contains "$toggles_init" '"kool_launcher_swapped": false' "initial kool_launcher_swapped should be false"
swap_on=$(run_engine set-toggle app_launcher)
assert_contains "$swap_on" '"toggled": true' "set-toggle app_launcher on failed"
assert_contains "$UC/user_keybinds.lua" 'QsLauncher.sh toggle' "QsLauncher.sh not written to user_keybinds.lua"
toggles_swapped=$(run_engine get-toggles)
assert_contains "$toggles_swapped" '"kool_launcher_swapped": true' "kool_launcher_swapped should be true after swap"
swap_off=$(run_engine set-toggle app_launcher)
assert_contains "$swap_off" '"toggled": true' "set-toggle app_launcher off failed"
toggles_restored=$(run_engine get-toggles)
assert_contains "$toggles_restored" '"kool_launcher_swapped": false' "kool_launcher_swapped should be false after second toggle" && pass_msg

# --- 13. Control Center Wiring -------------------------------------------------
# The QML switchboard and this engine are two files that have to agree, and
# neither breaks loudly when they drift: a card whose setToggle() name has no
# case in set_toggle() does nothing when clicked, and a card reading a key
# get-toggles does not report renders as blank or "Inactive". Relative on
# purpose, so it resolves in a checkout and in an installed copy.
CONTROL_CENTER="$(cd -- "$HERE/../../../quickshell/control-center" 2>/dev/null && pwd || true)"
TOGGLES_QML="$CONTROL_CENTER/views/TogglesView.qml"
THEMES_QML="$CONTROL_CENTER/views/ThemesView.qml"

if [ -n "$CONTROL_CENTER" ] && [ -f "$TOGGLES_QML" ] && [ -f "$THEMES_QML" ]; then
  it "every toggle the Control Center offers is handled by set-toggle"
  unhandled=""
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    grep -qE "^[[:space:]]*${name}\)" "$ENGINE" || unhandled="$unhandled $name"
  done < <(grep -hoE 'backend\.setToggle\("[a-z_]+"\)' "$TOGGLES_QML" "$THEMES_QML" \
             | sed -E 's/.*\("([a-z_]+)"\)/\1/' | sort -u)
  if [ -n "$unhandled" ]; then
    fail "Control Center calls set-toggle for names the engine ignores:$unhandled"
  else
    pass_msg
  fi

  it "every toggle state the Control Center reads is reported by get-toggles"
  toggles_live=$(run_engine get-toggles)
  unreported=""
  while IFS= read -r key; do
    [ -n "$key" ] || continue
    [[ $toggles_live == *"\"$key\":"* ]] || unreported="$unreported $key"
  done < <(grep -hoE 'backend\.toggles\.[a-z_]+' "$TOGGLES_QML" "$THEMES_QML" | sed 's/.*\.//' | sort -u)
  if [ -n "$unreported" ]; then
    fail "Control Center reads keys get-toggles never reports:$unreported"
  else
    pass_msg
  fi

  # A verb the router does not know falls through to the usage message and exits
  # non-zero, so the panel reports "Failed to ..." over a button that looked like
  # it worked. Every command Backend.qml sends is checked, not just the new ones.
  it "every command the Control Center sends is routed by the engine"
  engine_verbs=$(sed -n 's/^[[:space:]]*\([a-z|-]*[a-z]\))$/\1/p' "$ENGINE" | tr '|' '\n' | sort -u)
  unrouted=""
  while IFS= read -r verb; do
    [ -n "$verb" ] || continue
    printf '%s\n' "$engine_verbs" | grep -qx -- "$verb" || unrouted="$unrouted $verb"
  done < <(grep -oE 'backend\.script, "[a-z-]+"' "$CONTROL_CENTER/Backend.qml" \
             | sed -E 's/.*"([a-z-]+)"/\1/' | sort -u)
  if [ -n "$unrouted" ]; then
    fail "Backend.qml sends commands the engine does not route:$unrouted"
  else
    pass_msg
  fi

  # The Environment page renders whatever env-list reports. A field it reads and
  # the engine does not send renders as blank or undefined.
  it "every environment field the Environment page reads is reported by env-list"
  env_live=$(run_engine env-list)
  unreported=""
  while IFS= read -r key; do
    [ -n "$key" ] || continue
    # `owned` is the panel's own: it starts as the engine's source, and turns on
    # when a shipped value is edited into an override.
    [ "$key" = "owned" ] && continue
    [[ $env_live == *"\"$key\":"* ]] || unreported="$unreported $key"
  done < <(grep -oE 'rowData\.[a-z_]+' "$CONTROL_CENTER/components/EnvRow.qml" \
             | sed 's/^rowData\.//' | sort -u)
  if [ -n "$unreported" ]; then
    fail "EnvRow.qml reads fields env-list never reports:$unreported"
  else
    pass_msg
  fi
  it "WaybarView Add Module search matches space/spacer/blank keywords against separator modules and clears on open"
  WAYBAR_QML="$CONTROL_CENTER/views/WaybarView.qml"
  assert_contains "$WAYBAR_QML" 'function moduleMatchesQuery' "moduleMatchesQuery missing from WaybarView.qml"
  assert_contains "$WAYBAR_QML" 'space spacer spacing gap divider' "space alias keywords missing from WaybarView.qml"
  assert_contains "$WAYBAR_QML" 'addModuleSearchInput.text = ""' "search input is not cleared when Add Module modal opens"
  assert_contains "$WAYBAR_QML" 'cloneInput.text = wbView.customCloneName' "cloneInput is not synced when Clone modal opens"
  assert_contains "$CONTROL_CENTER/views/KeybindsView.qml" 'kbKeyInput.text = kbView.editKey' "KeybindsView editor inputs not explicitly synced"
  assert_contains "$CONTROL_CENTER/views/WindowRulesView.qml" 'ruleNameInput.text = rulesView.editName' "WindowRulesView editor inputs not explicitly synced"
  assert_contains "$CONTROL_CENTER/views/EnvEditor.qml" 'newNameInput.text = ""' "EnvEditor add inputs not explicitly cleared" && pass_msg
else
  printf 'skip Control Center wiring checks (control-center not found)\n'
fi

summary "test-control-center-engine"
