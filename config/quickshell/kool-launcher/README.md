# KoolDots App Launcher (`kool-launcher`)

A Quickshell application launcher modeled after `KooL_style-6` with a live wallpaper preview banner, 3D beveled cards and drop shadows, four modes (`apps`, `files`, `term`, `window`), Most Recently Used (MRU) ordering, and a Wallust / Catppuccin Mocha theme toggle.

```
┌─────────────────────────────────────────────────────────────────────────┐
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │  [   Search          ]      [ apps] [ files] [>_ term] [ win] │  │
│  │                    ( Current Wallpaper Preview )                  │  │
│  │  [󰋚 Recent on top]                             [󰏘 Theme: System]  │  │
│  └───────────────────────────────────────────────────────────────────┘  │
│                                                                         │
│   ██ Discord                          🔊 Volume Control                 │
│   ▓▓ Warp                             🦊 Firefox                        │
│   🌐 Google Chrome                    ⬛ Alacritty                      │
│   🖥 Displays Settings                🖥 ARandR                         │
│   🌐 Google Chrome (canary)           🎯 AssaultCube-Server             │
│   🎯 AssaultCube                      🎯 AssaultCube-Server-Lan         │
└─────────────────────────────────────────────────────────────────────────┘
```

## Modes

- **` apps`** — Desktop applications with **Most Recently Used (MRU)** entries listed at the top, followed alphabetically by all installed `.desktop` applications. Search matches application names, generic names, comments, keywords, and desktop IDs.
- **` files`** — Simple file manager starting from `$HOME`:
  - Move **down** directory levels by clicking or pressing `Enter` on any folder.
  - Move **up** directory levels with the `⬆ Up` button, the `..` parent row, `Backspace` (when the search box is empty), or `Alt+Up`.
  - Jump back to `$HOME` with the ` Home` button, toggle dotfiles with `󰈉 Hidden` (`Ctrl+H`), or open the current directory in the system file manager with ` Open Dir`.
  - Real-time search filters current directory entries and recursively searches subdirectories.
- **`>_ term`** — Run executables and commands without `.desktop` files:
  - Scans all executable binaries on `$PATH` with recently run commands at the top.
  - Type any command with arguments and press `Enter` to run directly, or toggle ` Run in Terminal` (or press `Shift+Enter`) to launch inside the terminal.
- **` window`** — Currently open Hyprland windows:
  - Lists open windows ordered by focus history with workspace badges (`WS 1 · Class`) and icons.
  - Selecting a window focuses and raises it using Hyprland's Lua dispatcher (`hl.dsp.focus`).

## Themes

- **System (`wallust`, default)** — Follows `~/.config/hypr/waybar/wallust/colors-waybar.css` (with `~/.config/quickshell/qml_color.json` fallback) and repaints live when the wallpaper or theme changes.
- **Catppuccin (`catppuccin`)** — Override button (`󰄛 Catppuccin` / `Ctrl+T`) applies the Catppuccin Mocha palette.

Both the theme preference and MRU history are saved in `~/.config/quickshell/kool-launcher-state.json`.

## Usage

Bound to **`SUPER + SHIFT + R`** in `config/hypr/configs/system_keybinds.lua`, and swapped onto **`SUPER + D`** (with Rofi on `SUPER + SHIFT + R`) in `config/hypr/UserConfigs/user_keybinds.lua`. You can toggle this swap anytime from **Control Center → Quick Toggles → App Launcher (SUPER + D)**.

```bash
~/.config/hypr/scripts/QsLauncher.sh toggle
~/.config/hypr/scripts/QsLauncher.sh open apps
~/.config/hypr/scripts/QsLauncher.sh open files --query Documents
~/.config/hypr/scripts/QsLauncher.sh mode window
~/.config/hypr/scripts/QsLauncher.sh theme catppuccin
~/.config/hypr/scripts/QsLauncher.sh theme wallust
```

Run directly with Quickshell:

```bash
KOOL_LAUNCHER_OPEN=1 quickshell -p ~/.config/quickshell/kool-launcher
```

## Keyboard Shortcuts

| Key | Action |
| --- | --- |
| **Type** | Filter apps, files, `$PATH` binaries, or open windows |
| **Arrow keys** | Navigate the 2-column grid (Up/Down/Left/Right) |
| **PageUp / PageDown** | Step 12 items |
| **Enter** | Launch app, enter folder / open file, run command, or focus window |
| **Shift+Enter** | Run selected app or command inside a terminal |
| **Tab / Shift+Tab** | Cycle between `apps`, `files`, `term`, and `window` modes |
| **Ctrl+1..4** | Jump directly to `apps`, `files`, `term`, or `window` mode |
| **Backspace** (empty search in `files`) | Move up one directory level (`..`) |
| **Alt+Up** (in `files`) | Move up one directory level (`..`) |
| **Ctrl+H** (in `files`) | Toggle hidden dotfiles |
| **Ctrl+T** | Toggle Catppuccin theme override |
| **Esc** | Clear search query, or close launcher when empty |

## Files

| File | Purpose |
| --- | --- |
| `shell.qml` | Entry point, `FileView` watchers, and `IpcHandler` (`kool-launcher`) |
| `Panel.qml` | Layer-shell window, 3D card, wallpaper banner, controls, and 2-column grid |
| `LauncherButton.qml` | 3D beveled button with drop shadow and press animation |
| `Backend.qml` | Wallpaper resolver, MRU app/command engine, `$HOME` file manager, `$PATH` scanner, and Hyprland window switcher |
| `Theme.qml` | Wallust CSS / JSON palette parser and Catppuccin Mocha override |
