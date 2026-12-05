#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================

# GDK BACKEND. Change to either wayland or x11 if having issues
BACKEND=wayland

# Check if rofi or yad is running and kill them if they are
if pidof rofi >/dev/null; then
  pkill rofi
fi

if pidof yad >/dev/null; then
  pkill yad
fi

# Launch yad with calculated width and height
GDK_BACKEND=$BACKEND yad \
  --center \
  --title="KooL Quick Cheat Sheet" \
  --no-buttons \
  --list \
  --column=Key: \
  --column=Description: \
  --column=Comment: \
  --timeout-indicator=bottom \
  "ESC" "close this app" "" " = " "SUPER KEY (Windows Key Button)" "(SUPER KEY)" \
  " SHIFT K" "Searchable Keybinds" "(Search all Keybinds via rofi)" \
  " SHIFT E" "KooL Hyprland Settings Menu" "WindowRules,themes,defaults, etc" \
  " enter" "Terminal" "(Default:kitty)" \
  " SHIFT enter" "DropDown Terminal" " Q to close" \
  " B" "Launch Browser" "(Default browser)" \
  " A" "Desktop Overview" "Shows open apps in workspaces" \
  " D" "Application Launcher" "(rofi-wayland)" \
  " E" "Open File Manager" "(Thunar)" \
  " S" "Google Search using rofi" "(rofi)" \
  " T" "Global theme switcher" "(rofi)" \
  " Q" "close active window" "(not kill)" \
  " Shift Q " "kills an active window" "(kill)" \
  " ALT mouse scroll up/down   " "Desktop Zoom" "Desktop Magnifier" \
  " Alt V" "Clipboard Manager" "(cliphist)" \
  " W" "Choose wallpaper" "(Wallpaper Menu)" \
  " Shift W" "Choose wallpaper effects" "(imagemagick + awww)" \
  "CTRL ALT W" "Random wallpaper" "(via awww)" \
  "CTRL SHIFT W" "Legacy wallpaper menu" "(rofi)" \
  " CTRL ALT B" "Hide/UnHide Waybar" "waybar" \
  " CTRL B" "Choose waybar styles" "(waybar styles)" \
  " ALT B" "Choose waybar layout" "(waybar layout)" \
  " ALT R" "Reload Waybar swaync Rofi" "CHECK NOTIFICATION FIRST!!!" \
  " SHIFT N" "Launch Notification Panel" "swaync Notification Center" \
  " Print" "screenshot" "(grim)" \
  " Shift Print" "screenshot region" "(grim + slurp)" \
  " Shift S" "screenshot region" "(swappy)" \
  " CTRL Print" "screenshot timer 5 secs " "(grim)" \
  " CTRL SHIFT Print" "screenshot timer 10 secs " "(grim)" \
  "ALT Print" "Screenshot active window" "active window only" \
  "CTRL ALT P" "power-menu" "(wlogout)" \
  " CTRL W" "wlogout theme selector" "(wlogout themes)" \
  " CTRL SHIFT W" "wlogout wallpaper selector" "(wlogout background)" \
  "CTRL ALT D" "Toggle dock" "(nwg-dock-hyprland)" \
  "CTRL ALT L" "screen lock" "(hyprlock)" \
  "CTRL ALT Del" "Hyprland Exit" "(NOTE: Hyprland Will exit immediately)" \
  "CTRL ALT + / -" "Brightness Up / Down" "Increase/Decrease brightness" \
  " SHIFT F" "Fullscreen" "Toggles to full screen" \
  " F" "Fake Fullscreen" "Toggles to fake full screen" \
  " ALT L" "Toggle Dwindle|Scrolling|Monocle|Master layouts" "Active workspace layout" \
  " SPACEBAR" "Toggle float" "single window" \
  " ALT SPACEBAR" "Toggle all windows to float" "all windows" \
  " ALT O" "Toggle Blur" "normal or less blur" \
  " ALT SHIFT O" "Cycle Blur Variant" "Hyprland 0.57+ (kawase, frost, ...)" \
  " CTRL O" "Toggle Opaque ON or OFF" "on active window only" \
  " Shift A" "Animations Menu" "Choose Animations via rofi" \
  " CTRL R" "Rofi Themes Menu" "Choose Rofi Themes via rofi" \
  " CTRL Shift R" "Rofi Themes Menu v2" "Choose Rofi Themes via Theme Selector (modified)" \
  " SHIFT G" "Gamemode! All animations OFF or ON" "toggle" \
  " ALT E" "Rofi Emoticons" "Emoticon" \
  " H" "Launch this Quick Cheat Sheet" "" \
  "" "" "" \
  "More tips:" "https://github.com/LinuxBeginnings/Hyprland-Dots/wiki" ""
