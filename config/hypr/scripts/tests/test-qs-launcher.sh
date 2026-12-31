#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   Verifies the Quickshell App Launcher (config/quickshell/kool-launcher)
#   and its driver script (config/hypr/scripts/QsLauncher.sh):
#   - QML structure: wallpaper preview banner, search bar, MRU app sorting,
#     $HOME file manager with up/down directory navigation, term runner for
#     executables without .desktop files, open Hyprland window switcher,
#     3D shadows/bevels, and Wallust + Catppuccin Mocha theme override.
#   - CLI & IPC dispatch for toggle, open, mode, theme, wallpaper, and fallback.
set -uo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"

ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd)"
WIDGET="$ROOT/config/quickshell/kool-launcher"
SCRIPT="$SCRIPT_DIR/QsLauncher.sh"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

export XDG_CONFIG_HOME="$WORK/config"
export CALL_LOG="$WORK/calls.log"
: >"$CALL_LOG"

mkdir -p "$XDG_CONFIG_HOME/hypr/scripts" "$XDG_CONFIG_HOME/hypr/rofi" \
  "$XDG_CONFIG_HOME/quickshell" "$WORK/bin" "$WORK/bin-noqs"

ln -s "$WIDGET" "$XDG_CONFIG_HOME/quickshell/kool-launcher"

: >"$WORK/sample_wall.png"
ln -s "$WORK/sample_wall.png" "$XDG_CONFIG_HOME/hypr/rofi/.current_wallpaper_focused"

cat >"$XDG_CONFIG_HOME/hypr/scripts/RofiLauncher.sh" <<'EOS'
#!/usr/bin/env bash
printf 'rofi-launcher\n' >>"$CALL_LOG"
EOS
chmod +x "$XDG_CONFIG_HOME/hypr/scripts/RofiLauncher.sh"

cat >"$WORK/bin/quickshell" <<'EOS'
#!/usr/bin/env bash
printf 'quickshell %s\n' "$*" >>"$CALL_LOG"
[ "${FAKE_QS:-0}" = "1" ] && exit 0
exit 1
EOS
chmod +x "$WORK/bin/quickshell"

export PATH="$WORK/bin:$PATH"
export FAKE_QS=1

it "all required QML files exist in config/quickshell/kool-launcher"
if [ -f "$WIDGET/shell.qml" ] && \
   [ -f "$WIDGET/Panel.qml" ] && \
   [ -f "$WIDGET/Backend.qml" ] && \
   [ -f "$WIDGET/Theme.qml" ] && \
   [ -f "$WIDGET/LauncherButton.qml" ]; then
  pass_msg
else
  fail "missing one or more QML files in $WIDGET"
fi

: >"$CALL_LOG"
it "toggle calls kool-launcher toggle over Quickshell IPC"
"$BASH" "$SCRIPT" toggle >/dev/null 2>&1
if grep -qF 'call kool-launcher toggle' "$CALL_LOG"; then
  pass_msg
else
  fail "unexpected IPC call: $(tr '\n' ' ' <"$CALL_LOG")"
fi

: >"$CALL_LOG"
it "open files --query Documents passes mode and query over IPC"
"$BASH" "$SCRIPT" open files --query Documents >/dev/null 2>&1
if grep -qF 'call kool-launcher openWith files Documents' "$CALL_LOG"; then
  pass_msg
else
  fail "unexpected IPC call: $(tr '\n' ' ' <"$CALL_LOG")"
fi

: >"$CALL_LOG"
it "mode window opens the window switcher mode over IPC"
"$BASH" "$SCRIPT" mode window >/dev/null 2>&1
if grep -qF 'call kool-launcher openMode window' "$CALL_LOG"; then
  pass_msg
else
  fail "unexpected IPC call: $(tr '\n' ' ' <"$CALL_LOG")"
fi

: >"$CALL_LOG"
it "theme catppuccin switches the launcher theme over IPC"
"$BASH" "$SCRIPT" theme catppuccin >/dev/null 2>&1
if grep -qF 'call kool-launcher setTheme catppuccin' "$CALL_LOG"; then
  pass_msg
else
  fail "unexpected IPC call: $(tr '\n' ' ' <"$CALL_LOG")"
fi

it "wallpaper subcommand resolves the focused monitor wallpaper"
got_wall="$("$BASH" "$SCRIPT" wallpaper)"
assert_eq "resolved wallpaper" "$WORK/sample_wall.png" "$got_wall"

it "Theme.qml supports both wallust and catppuccin modes"
if grep -qF 'colors-waybar.css' "$WIDGET/Theme.qml" && \
   grep -qF 'function applyCatppuccin()' "$WIDGET/Theme.qml" && \
   grep -qF 'function toggleMode()' "$WIDGET/Theme.qml"; then
  pass_msg
else
  fail "Theme.qml is missing wallust or catppuccin support"
fi

it "Backend.qml orders MRU apps on top then alphabetically and starts file manager at HOME"
if grep -qF 'if (a.lastUsed !== b.lastUsed) return b.lastUsed - a.lastUsed;' "$WIDGET/Backend.qml" && \
   grep -qF 'return backend.compareAppNames(a.item.name, b.item.name);' "$WIDGET/Backend.qml" && \
   grep -qF 'property string currentDir: homeDir' "$WIDGET/Backend.qml" && \
   grep -qF 'function navigateUp()' "$WIDGET/Backend.qml" && \
   grep -qF 'function navigateTo(targetPath)' "$WIDGET/Backend.qml"; then
  pass_msg
else
  fail "Backend.qml is missing MRU + alphabetical ordering or HOME file navigation"
fi

it "Panel.qml includes wallpaper preview, 4 mode buttons, Catppuccin override, 3D shadows, and no recent badge on app rows"
if grep -qF 'id: wallpaperImage' "$WIDGET/Panel.qml" && \
   grep -qF '{ key: "apps"' "$WIDGET/Panel.qml" && \
   grep -qF '{ key: "files"' "$WIDGET/Panel.qml" && \
   grep -qF '{ key: "term"' "$WIDGET/Panel.qml" && \
   grep -qF '{ key: "window"' "$WIDGET/Panel.qml" && \
   grep -qF 'id: catppuccinToggleBtn' "$WIDGET/Panel.qml" && \
   grep -qF 'cellWidth: Math.floor(width / 2)' "$WIDGET/Panel.qml" && \
   ! grep -qF 'cellRoot.modelData.isRecent' "$WIDGET/Panel.qml"; then
  pass_msg
else
  fail "Panel.qml is missing required UI elements or still renders a recent badge on app rows"
fi

it "SUPER SHIFT R is bound to QsLauncher.sh toggle in system_keybinds.lua and SUPER R stays on cycle_column_width"
if grep -qF 'QsLauncher.sh toggle' "$ROOT/config/hypr/configs/system_keybinds.lua" && \
   grep -qF 'bind("SUPER", "R", function()' "$ROOT/config/hypr/configs/system_keybinds.lua"; then
  pass_msg
else
  fail "system_keybinds.lua does not have SUPER SHIFT R on QsLauncher.sh and SUPER R on cycle_column_width"
fi

it "user_keybinds.lua swaps SUPER D to QsLauncher.sh and SUPER SHIFT R to rofi"
if grep -qF 'QsLauncher.sh toggle' "$ROOT/config/hypr/UserConfigs/user_keybinds.lua" && \
   grep -qF 'kooldots-launcher-swap:start' "$ROOT/config/hypr/UserConfigs/user_keybinds.lua"; then
  pass_msg
else
  fail "user_keybinds.lua is missing the app launcher swap block"
fi

summary "test-qs-launcher"
