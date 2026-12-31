# Toggle synced lyrics in KoolDots

Use a shortcut or a Waybar button to show lyrics for the current MPRIS
track in Kitty. The same action closes the widget and leaves playback alone.
Both options are off by default. No new service runs at login.

## Try it first

Install Kitty and [ISAI](https://github.com/sharan-sudoaccess/ISAI) separately.
KoolDots does not bundle or install ISAI. Choose its **standalone** installer
(`./install.sh --standalone` from the ISAI source directory). This keeps ISAI
outside your KoolDots configuration and avoids adding an application package
dependency to the dotfiles. The launcher accepts `isai` from PATH or the
standard `~/.local/bin/isai` standalone install. If ISAI already manages your
shortcut and window rules, keep those and skip the Lua changes below.

From a terminal, run this twice to open and close a silent demo.

```sh
"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/ToggleLyrics.sh" --demo
```

Omit `--demo` for live playback. ISAI can look up lyrics online. Add
`--private` for local files only. The launcher leaves audio visualization off.
When a Wallust palette exists at either
`kitty/kitty-themes/01-Wallust.conf` or
`hypr/UserConfigs/kitty-themes/01-Wallust.conf`, the launcher passes
`--theme wallust` so the player follows the desktop colors. An explicit
`--theme` argument takes precedence. Without a palette, ISAI uses its selected
theme. Re-run after Wallust regenerates the palette to pick up new colors.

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
list in your active layout and reload Waybar. The button calls the same
launcher and works alongside the existing player controls. Its tooltip
does not follow the current track title.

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
