# Toggle synced lyrics in KoolDots

Use a shortcut or a Waybar button to show lyrics for the current MPRIS
track in Kitty. The same action closes the widget and leaves playback alone.
Both options are off by default. No new service runs at login.

## Try it first

Install Kitty and [ISAI](https://github.com/sharan-sudoaccess/ISAI) separately.
Choose the **standalone** installer (`./install.sh --standalone` from its
source directory). If ISAI already manages your shortcut and window rules,
keep those and skip the Lua changes below.

From a terminal, run this twice to open and close a silent demo.

```sh
"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/ToggleLyrics.sh" --demo
```

Omit `--demo` for live playback. ISAI can look up lyrics online. Add
`--private` for local files only. The launcher leaves audio visualization off.
On first setup, ISAI can use the Wallust palette from
`hypr/UserConfigs/kitty-themes/01-Wallust.conf`. To try it explicitly,
add `--theme wallust` when the palette exists.

## Float the window and choose a shortcut

Under your Hyprland config directory, find **Optional synced lyrics** in
the following files. If an update preserved your own files, copy the
examples to the **end** of each file, after the local helper definitions.

1. In [user_window_rules.lua](../config/hypr/UserConfigs/user_window_rules.lua),
   uncomment the `apply_window_rule` block. It floats the lyrics window at
   the top right and leaves keyboard focus with your current app.
2. In [user_keybinds.lua](../config/hypr/UserConfigs/user_keybinds.lua),
   uncomment the `bind` line if **Super + Alt + M** is free. Change the
   combination if needed. Skip this step for a mouse-only setup.
3. Reload Hyprland and reopen the widget. Click inside it for keyboard controls.

## Optional Waybar button

If your layout includes `hypr/waybar/UserModules`, merge the following
entry into its existing JSON object. Add `"custom/lyrics"` to one module
list in your active layout and reload Waybar. This button has no polling
command and works alongside the existing player controls.

```json
{
  "custom/lyrics": {
    "format": "♫",
    "tooltip-format": "Toggle synced lyrics",
    "on-click": "\"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/ToggleLyrics.sh\""
  }
}
```

## Undo

Close the widget, comment out the enabled Lua lines and remove the optional
Waybar entry and module name. Reload the components you changed. ISAI remains
available in the terminal. Use its own uninstaller if you also want to remove it.
