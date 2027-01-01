# Detailed Changelog — KoolDots

The full history behind [`CHANGELOG.md`](../CHANGELOG.md): the short summary line for each change, then the detail under it. Newest version first.

## v3.1.0

## Fixed:

- `nwg-displays` Lua output imports and desktop monitors do not overlap — `lib_display_store.sh`, `user_laptops.lua`
  - `nwg-displays` v0.5.0+ writes `~/.config/hypr/monitors.lua` with `hl.monitor({...})` blocks instead of hyprlang `monitors.conf` when running under a Lua config, while `lua/monitors.lua` loads `UserConfigs/monitors.lua`
  - `ds_from_nwg_conf` in `lib_display_store.sh` now parses both hyprlang `monitor=` lines and Lua `hl.monitor({...})` blocks, and `MonitorWatcher.sh`, `DisplayProfileMenu.sh`, and `Kool_Quick_Settings.sh` watch and import the Lua output into `UserConfigs/monitors.lua`
  - `detect_internal_monitor()` in `UserConfigs/user_laptops.lua` returned `FALLBACK_INTERNAL` (`"eDP-1"`) on desktops with no internal panel (`eDP`/`LVDS`/`DSI`), causing `apply_laptop_monitor_layout()` to fire on every reload and hotplug event, emit a bogus `eDP-1` rule, and reset external monitors to `position = "auto"` when `UserConfigs/monitors.lua` was empty
  - `detect_internal_monitor()` now returns `nil` when no internal panel is connected and `apply_laptop_monitor_layout()` returns immediately; `patches/96-user-laptops-no-internal-panel.sh` updates existing installs
  - `tests/test-display-store.sh`, `tests/test-monitor-watcher.sh`, and `tests/test-display-layouts-patch.sh` pin it
- Control Center dialogs and editors no longer retain stale typed input — `WaybarView.qml`, `KeybindsView.qml`
  - Typing into a QML `TextInput` breaks its declarative `text:` binding, so reopening a dialog or switching items left the previous user-typed string in the input box
  - `WaybarView.qml` (`addModal` and `cloneModal`), `KeybindsView.qml` (shortcut editor), `WindowRulesView.qml` (rule editor), `EnvEditor.qml` (variable adder), and `ThemeSelectionModal.qml` now explicitly reset `TextInput.text` whenever a dialog or editor opens
  - `tests/test-control-center-engine.sh` pins it
- Waybar separators match `space` in Add Module and add spacing — `KoolSettingsEngine.sh`, `WaybarView.qml`
  - `get_waybar_layout` stripped JSONC comments with a naive `//.*?\n` regex that matched `https://` inside `"custom/browser"`'s `"on-click"` string in `ModulesCustom`, truncating the string and causing `json.loads` to fail on the entire file
  - Only the two hardcoded fallback separators (`custom/separator#blank` and `custom/separator#dot-line`) appeared in the Control Center `Add Module` menu, hiding `custom/separator#dot`, `custom/separator#line`, `custom/separator#blank_2`, `custom/separator#blank_3`, and all other `ModulesCustom` entries
  - Replaced JSONC comment stripping in `KoolSettingsEngine.sh` with a string-aware regex so `//` and `/* */` inside quoted strings are preserved, added all six separator variants to `core_modules`, included `ModulesVertical` and active layout module definitions, and updated `WaybarView.qml` preview pills to show each separator's variant name
  - `WaybarView.qml` `Add Module` search filter only did a substring match on the module ID, so typing `space` only matched `hyprland/workspaces*` and hid `custom/separator#blank*`; `moduleMatchesQuery` now matches `space`, `spacer`, `spacing`, `gap`, and `divider` against `custom/separator*` modules
  - `custom/separator#blank` had `"format": ""`, which caused Waybar to hide the empty label widget completely so it produced zero spacing on the bar; changed `"format"` to `" "` (1 space, matching `blank_2`'s 2 spaces and `blank_3`'s 3 spaces)
  - `tests/test-control-center-engine.sh` pins it
- Layout switch is inactive when only one layout is configured — `KeyboardLayout.sh`, `Tak0-Per-Window-Switch.sh`
  - `ALT + SHIFT` (and `SHIFT + ALT`) triggered layout switching and notifications even when only one layout was configured in `input:kb_layout`
  - Pressing `ALT + SHIFT + S` for screen capture sent an unnecessary notification overlaying the screen
  - `KeyboardLayout.sh`, `Tak0-Per-Window-Switch.sh`, and `Tak0-Layout-Tracker.py` now check the count of configured layouts and exit cleanly without switching or notifying when only one layout is defined
  - `tests/test-keyboard-layout.sh` pins the inactive single-layout behavior and verifies switching and notifications when a second safe layout (`us,es`) is configured
- Keybinds panel no longer draws a semi-transparent backdrop box — `keybinds/modules/Panel.qml`
  - `Panel.qml` drew a `0.35`-opacity `#000000` `Rectangle` filling `PanelWindow` around the centered card
  - Replaced the dimmed `Rectangle` with a transparent `MouseArea` so clicking outside still closes the panel without drawing a semi-clear box around its borders

## Added:

- `superfile` Rofi and Control Center theme selector (`SUPER CTRL ALT S`) — `Superfile_themes.sh`, `ThemesView.qml`
  - Added `config/hypr/scripts/Superfile_themes.sh` and `config/hypr/rofi/config-superfile-theme.rasi` modeled on `Kitty_themes.sh` (`Enter` to select, `Ctrl+S` to apply, `Esc` to cancel and revert)
  - Bound `SUPER CTRL ALT S` in `config/hypr/configs/system_keybinds.lua` and added `Choose Superfile Theme` to `Kool_Quick_Settings.sh`
  - Added `Superfile Theme` card to `ThemesView.qml` with `Edit` (`~/.config/superfile/config.toml`) and `Change` modal buttons, wired through `KoolSettingsEngine.sh`, `KoolSettingsEngine.py`, and `Backend.qml`
  - `tests/test-superfile-theme-menu.sh` and `tests/test-control-center-engine.sh` pin it
- `superfile` Wallust theme (`spf` restart required after wallpaper change) — `colors-superfile.toml`, `copy.sh`
  - Added `config/hypr/wallust/templates/colors-superfile.toml` rendering to `~/.config/superfile/theme/wallust.toml` and default fallback `config/superfile/theme/wallust.toml`
  - Added `config/superfile/config.toml` defaulting to `theme = "wallust"`; `copy.sh` updates `theme = "wallust"` if `~/.config/superfile/config.toml` exists or copies the default config if missing
  - Caveat: `superfile` loads its theme only at startup and has no runtime reload signal or file watcher, so running `superfile` (`spf`) instances require a restart after a wallpaper or theme change
  - Registered `superfile` in both `wallust.toml` and `wallust-v4.toml` and ensured `~/.config/superfile/theme` exists in `WallustSwww.sh`
  - Mapped backgrounds, foregrounds, borders, and selected items to `{{background}}`, `{{foreground}}`, `{{cursor}}`, and `{{color12}}` so both Wallust and Butterpal palettes stay readable
  - `LaunchFileManager.sh` launches TUI file managers (`spf`, `superfile`, `yazi`, `ranger`, `lf`, `nnn`, `mc`, `vifm`, `broot`) inside the configured terminal and includes `spf` in `RofiUserDefaults.sh`
  - `tests/test-palette-source.sh` validates `wallust.toml` and `wallust-v4.toml` TOML syntax, template parity, and rendered `.toml` templates
  - PR: [#185](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/185)
  - Thanks [@Treinator](https://github.com/Treinator)
- Animation preset selector grid in Control Center — `AnimationsEditor.qml`, `KoolSettingsEngine.py`
  - Settings -> Animations previously only displayed read-only animation leaves and pointed to `SUPER + SHIFT + A`
  - Added `AnimationsEditor.qml` showing the active animation (`Current Animation`) and a 3-column grid of all available preset files in `config/hypr/animations/` directly on the page without a pop-up dialog
  - `KoolSettingsEngine.py` and `KoolSettingsEngine.sh` add `list-animations` and `apply-animation` to list `~/.config/hypr/animations/*.lua`, detect the active preset (or `default` / `custom`), validate syntax with `luac`, back up `user_animations.lua`, copy the selected preset into `UserConfigs/user_animations.lua`, update `UserConfigs/.current_animation`, and reload Hyprland
  - `tests/test-control-center-engine.sh` pins `list-animations`, `apply-animation`, and revert behavior
- Foot terminal themes, server controls and config edit buttons — `Foot_themes.sh`, `FootServer.sh`, `ThemesView.qml`
  - Added `config/hypr/UserConfigs/foot.ini` and `config/foot/foot.ini` so personal Foot settings survive upgrades
  - Added `config/hypr/wallust/templates/colors-foot.ini` rendering to `UserConfigs/foot-themes/01-Wallust.ini`
  - Added `Foot_themes.sh` and `config-foot-theme.rasi` (`SUPER CTRL ALT F`) with dynamic NixOS store and `XDG_DATA_DIRS` theme discovery
  - Added `FootServer.sh` to start, stop, restart, and enable/disable `foot --server` on startup in `UserConfigs/user_startup.lua` using `UserConfigs/foot.ini`
  - Notifies `"Foot terminal not installed"` without enabling when `foot` is missing, and `"Foot themes not installed"` when themes are missing
  - Added Foot Theme card with server status, Start/Stop/Restart, Startup toggle, and config Edit buttons for Foot, Witty, Ghostty, and Kitty (`$VISUAL` -> `$EDITOR` -> `nano`) in `ThemesView.qml`
  - `tests/test-foot-theme-menu.sh` and `tests/test-control-center-engine.sh` pin it
- Foot server live theme reload and `footclient` theme sync — `Foot_themes.sh`, `FootServer.sh`
  - `Foot_themes.sh` now broadcasts OSC 4/10/11/12/112 palette escape sequences to all open `foot` and `footclient` PTYs so existing windows recolor immediately on theme change
  - `FootServer.sh` adds `reload-if-idle` to automatically restart `foot --server` when no client windows are open, and resolves `WAYLAND_DISPLAY` when started outside a terminal environment
  - `LaunchTerminal.sh` passes `-o colors.*` and `-o cursor.*` overrides from the active Foot theme to `footclient` so new client windows always follow the selected theme even if the server was started earlier with another theme
  - `WallustSwww.sh` and `ThemeChanger.sh` trigger `Foot_themes.sh --reload-only` when Foot is set to `Set by wallpaper`
  - `kool-launcher` routes `foot`, `footclient`, and `foot --server` desktop entries through `LaunchTerminal.sh` and `FootServer.sh`
- Foot and footclient workspace icon and red diamond fallback in Waybar — `ModulesWorkspaces`
  - Added `foot`, `footclient`, `foot-client`, and `org.codeberg.dnkl.foot` window rewrite rule mapping to terminal icon ` `
  - Changed `window-rewrite-default` fallback indicator from red `✘` to red diamond `◆` (` <span foreground='#ff0000'>◆</span> `)
  - Documented the Foot/footclient rule example and updated the fallback icon description in `docs/HOWTO-Add-New-Application-Icons-ModulesWorkspaces.md` and `docs/HOWTO-Add-New-Application-Icons-ModulesWorkspaces.es.md`
- Quickshell app launcher with Control Center swap toggle — `kool-launcher/`, `TogglesView.qml`
  - Added `config/quickshell/kool-launcher` modeled after `KooL_style-6` with 3D beveled cards and multi-layered drop shadows
  - Bound `SUPER + SHIFT + R` to `QsLauncher.sh toggle` in `system_keybinds.lua` while keeping `SUPER + R` on `cycle_column_width`
  - Added default swap block in `UserConfigs/user_keybinds.lua` mapping `SUPER + D` to `QsLauncher.sh toggle` and `SUPER + SHIFT + R` to Rofi
  - Added `App Launcher (SUPER + D)` swap toggle in `TogglesView.qml`, `KoolSettingsEngine.sh`, and `KoolSettingsEngine.py`
  - Displays the focused monitor's current wallpaper in the top banner with overlaid search bar and mode switcher buttons (`apps`, `files`, `term`, `window`)
  - `apps` mode lists `.desktop` applications with Most Recently Used (MRU) entries on top, persisted in `~/.config/quickshell/kool-launcher-state.json`
  - `files` mode provides a simple file manager starting at `$HOME` with up/down directory navigation, hidden-file toggle, and recursive search
  - `term` mode scans `$PATH` executables to run commands without `.desktop` files directly or in a terminal
  - `window` mode lists open Hyprland windows and focuses them via `hl.dsp.focus`
  - Follows the active Wallust palette with an override button to switch to Catppuccin Mocha
  - `tests/test-qs-launcher.sh` pins the QML components and `QsLauncher.sh` IPC commands
- Dedicated Themes page with Global and Rofi theme selectors — `ThemesView.qml`, `ThemeChanger.sh`
  - Replaced the bottom appearance strip in `HomeView.qml` with a shortcut card opening `ThemesView.qml`
  - Moved Kitty, Ghostty, Witty, Oh-My-Zsh, Desktop Wallpaper, SDDM, Hyprlock, and Wlogout cards from `TogglesView.qml` to `ThemesView.qml`
  - Added Global Theme (`ThemeChanger.sh`) and Rofi Theme (`RofiThemeSelector.sh`) cards with `--list`, `--current`, and `--set` CLI flags
  - `KoolSettingsEngine.sh` and `KoolSettingsEngine.py` report and apply `global_theme` and `rofi_theme`
  - `tests/test-control-center-engine.sh` pins the new theme targets and `ThemesView.qml` wiring
- Oh-My-Zsh theme selection in Control Center — `ThemesView.qml`, `ZshChangeTheme.sh`
  - Themes switchboard card displays the active Oh-My-Zsh theme from `.zshrc`
  - Change button opens `ThemeSelectionModal.qml` with search filtering and Apply/Cancel actions
  - `ZshChangeTheme.sh` adds `--list`, `--current`, and `--set` CLI flags
  - `KoolSettingsEngine.sh` and `KoolSettingsEngine.py` support `zsh` in `get-toggles`, `list-terminal-themes`, and `apply-terminal-theme`
  - `tests/test-control-center-engine.sh` and `tests/test-zsh-theme-menu.sh` pin it
- Kitty, Ghostty and Witty theme selection in Control Center — `ThemesView.qml`, `ThemeSelectionModal.qml`
  - Quick Toggles switchboard cards display the active theme for Kitty, Ghostty, and Witty
  - Change Theme button opens an interactive selection dialog with real-time theme filtering
  - Dialog provides Apply and Cancel buttons to persist selection or discard changes
  - `KoolSettingsEngine.sh` provides `list-terminal-themes` and `apply-terminal-theme` actions
  - `KoolSettingsEngine.py` reports live terminal themes in `get-toggles`
- Witty Terminal Wallust integration and theme menu — `colors-witty.conf`, `Witty_themes.sh`
  - Added `config/hypr/UserConfigs/witty.conf` and `config/witty/config.witty` so personal settings persist across upgrades
  - Added `config/hypr/wallust/templates/colors-witty.conf` rendering to `UserConfigs/witty-themes/01-Wallust.conf`
  - Registered `witty` target in `wallust.toml` and `wallust-v4.toml`, signaled via `SIGUSR2` in `WallustSwww.sh`
  - Added `Witty_themes.sh` and `config-witty-theme.rasi` with live reload, bound to `SUPER CTRL ALT W` and added to Quick Settings
  - `LaunchTerminal.sh` passes `--config-file` to Witty pointing to `UserConfigs/witty.conf`
  - PR: [#184](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/184)
  - Thanks [@ulises-jeremias](https://github.com/ulises-jeremias)
- Witty Terminal workspace icon in Waybar rewrite module — `ModulesWorkspaces`
  - Added `com.witty_terminal.witty` and `witty` window rewrite rule mapping to terminal icon
  - Windows opened in Witty display the terminal glyph ` ` in dynamic workspace bars

## v3.0.0-2

## Fixed:

- Wallpaper transition effects work when changing wallpaper — `QsWallpaper.sh`, `WallpaperSelect.sh`
  - `QsWallpaper.sh` hardcoded `--transition-type none` preventing animation from the Quickshell carousel
  - `WallpaperSelect.sh` executed a duplicate apply command that immediately aborted in-progress transitions
  - Transition options are now passed before the target image across all wallpaper scripts
  - `WallpaperCmd.sh` configures default random transition parameters (`SWWW_PARAMS`)

## v3.0.0.1

## Fixed:

- Initial installation no longer fails with syntax error — `copy.sh`
  - A stray `local` declaration outside a function caused bash syntax errors during initial installation
  - Removed `local sub` declaration in `copy.sh`

## v3.0.0

## Fixed:

- copy.sh applies machine tweaks outside repo; repository files stay clean — `copy.sh`, `lib_detect.sh`
  - Host adjustments for GPU, VM, keyboard layout, and resolution now apply exclusively to target configs under ~/.config/hypr/
  - Sourced templates inside the Hyprland-Dots repository checkout remain clean and unmodified

- Qt apps use Kvantum via qt6ct; QML apps like kdenlive no longer crash — `env.lua`, `lib_detect.sh`
  - The previous fix set `QT_STYLE_OVERRIDE=kvantum` globally in `lua/env.lua`
  - Qt Quick Controls treats the value of `QT_STYLE_OVERRIDE` as a QML style module, so QML apps failed with `module "kvantum" is not installed`, and `kdenlive` crashed with a segmentation fault
  - `lua/env.lua` no longer sets `QT_STYLE_OVERRIDE`; the shipped `qt6ct.conf` already selects Kvantum with `style=kvantum`
  - `user_overrides.lua`, the `migrate-hypr-to-lua.sh` template and `Polkit.sh` no longer force `QT_STYLE_OVERRIDE=Fusion` or `kvantum`
  - `lib_detect.sh` no longer writes `QT_STYLE_OVERRIDE` into `lua/env.lua` or `configs/system_env.lua`
  - Existing sessions keep the old global override until Hyprland restarts or logs back in

- `copy.sh` keeps the current wallpaper and per-monitor links after an update — `copy.sh`
  - `capture_runtime_personal_state` saved only the global `.current_wallpaper` link and `.wallpaper_current` copy
  - `restore_runtime_personal_state` restored those, but hidden per-monitor links in `hypr/rofi/` were replaced by the repo copy
  - Without `.current_wallpaper_<monitor>`, `QsWallpaper.sh current` returned an internal `.wallpaper_current_<monitor>` copy path
  - The carousel could not match that path to any listed wallpaper, so it focused the first file instead of the current wallpaper
  - Both functions now save and restore every `.wallpaper*` and `.current_wallpaper*` state file and symlink, and keep the global link on the original wallpaper path
- Default Applications dedupes Search Engine and widens string fields — `KoolSettingsEngine.py`, `SettingRow.qml`
  - Legacy `user_defaults.lua` files could contain both `search_engine` and
    capitalized `Search_Engine` assignments
  - `KoolSettingsEngine.py` now normalizes `Search_Engine` to `search_engine`
    when parsing `user_defaults.lua`, preventing duplicate search engine entries
  - String input fields in `SettingRow.qml` were constrained to 220px, truncating
    URLs and paths
  - Fields now expand with `Layout.fillWidth: true` up to 520px
- Default Applications shows the active editor, not `nano` — `KoolSettingsEngine.py`, `user_defaults.lua`
  - Cause: `lua/user_defaults.lua` set `KOOLDOTS_DEFAULTS.edit` to `"nano"` whenever `EDITOR` was unset, then exported it with `hl.env("EDITOR", ...)` and pinned `VISUAL` to the same value
  - Every child process of Hyprland, the Control Center included, therefore started with `EDITOR=nano` and `VISUAL=nano`, so the engine read `nano` from its own environment even when the user's shell had another editor
  - `lua/user_defaults.lua` now sets `KOOLDOTS_DEFAULTS.edit` and `KOOLDOTS_DEFAULTS.visual` only from a non-empty inherited variable before the user override file loads
  - The `hl.env()` export still runs for an explicit `KOOLDOTS_DEFAULTS.edit` or `KOOLDOTS_DEFAULTS.visual`, and does nothing when neither is set
  - `extra_defaults()` in `KoolSettingsEngine.py` now falls back to `default_editor()`, which picks the first installed of `nvim`, `vim`, `nano` like `Kool_Quick_Settings.sh` and `edit-file` in `KoolSettingsEngine.sh`
  - `KOOLDOTS_DEFAULTS.visual` also falls back to the resolved editor when no separate `VISUAL` is set, matching the old session pin
  - Existing sessions keep the old `EDITOR=nano` / `VISUAL=nano` until Hyprland restarts or logs back in
  - `tests/test-control-center-engine.sh` pins the installed-editor fallback with an `nvim` stub and no `EDITOR` or `VISUAL`
- Default Applications reads editor env values from user and system env files — `KoolSettingsEngine.py`, `user_defaults.lua`
  - The Control Center only read `$EDITOR` and `$VISUAL` from its own process environment, and `lua/user_defaults.lua` pins `VISUAL` to `edit`
  - `parse_env_assignments` now reads `hl.env()` values from `configs/system_env.lua` and `UserConfigs/user_env.lua`
  - Precedence matches the keybinds and Quick Settings: `user_env.lua`, then `system_env.lua`, then the session env, then `nano` / empty
  - `lua/user_defaults.lua` keeps a configured `KOOLDOTS_DEFAULTS.visual` instead of overwriting it with `edit`
  - `tests/test-control-center-engine.sh` pins env and env-file resolution
- Installer saves the chosen editor into `user_defaults.lua` — `lib_apps.sh`
  - `apply_editor_selection_to_userconfigs` matched the commented example in the template with `grep`, but `sed` only replaced active lines, so nothing was written
  - It now replaces an active line, uncomments the template example, or appends the assignment
- Default Applications reads editor env values and saves typed edits — `KoolSettingsEngine.py`, `SettingRow.qml`
  - `EXTRA_DEFAULTS` hardcoded `edit = "nano"` and `visual = ""`, so the
    Control Center ignored `$EDITOR` and `$VISUAL`
  - `extra_defaults()` now resolves those two defaults from the environment on
    each run, matching `lua/user_defaults.lua`
  - Text fields only emitted `valueEdited` on `editingFinished`; clicking Apply
    changes focus only to a MouseArea, so the edit never became pending
  - `onTextEdited` now records the typed value as it changes, so every field in
    Default Applications can be applied
- Default Applications in Control Center shows saved app values — `KoolSettingsEngine.py`
  - `parse_defaults_assignments` returned keys without the `KOOLDOTS_DEFAULTS.`
    prefix, so the settings model looked for `KOOLDOTS_DEFAULTS.files` but only
    read the shipped `thunar` default
  - The saved override, for example `luciole`, still worked from
    `user_defaults.lua`, but Control Center showed the default and marked the
    entry modified
  - Each override also appeared as a stray setting without the prefix
  - The parser now prefixes every assignment, so the saved value shows and stays
    saved in Default Applications
- The sensor-proxy fallback reports a missing `stdbuf` instead of crashing — `AutoRotate.py`
  - `SensorProxy` started `stdbuf -oL monitor-sensor --accel` without a guard
  - A host without coreutils' `stdbuf` got a `FileNotFoundError` traceback in
    `journalctl` instead of a message, and the daemon had already given up
  - `stdbuf` is checked before the `Popen`, and an `OSError` is reported the same way
  - Only reached when the direct sysfs read finds no accelerometer channels
  - `tests/test-autorotate.sh` runs the proxy path with `stdbuf` off `PATH`

- Test suites no longer hardcode `/bin/true` or `/usr/bin` — `test-monitor-watcher.sh`, `test-qs-network.sh`
  - NixOS provides neither `/bin/true` nor `/usr/bin`, so two suites failed on it and on nothing else
  - `test-monitor-watcher.sh` named `/bin/true` as its always-matching `pgrep`; it passes `true` instead
  - `test-qs-network.sh` built its lnav-free `PATH` by copying `/usr/bin/*`, which links nothing on NixOS and leaves the script without `mktemp` and `date`; it now links every directory on `PATH`
  - Effect: `run-all.sh` reports 1189 checks, 0 failed on a NixOS host that previously reported 2 failed
  - `test-monitor-watcher.sh` and `test-qs-network.sh` pass in full
- Butterpal extraction failures now notify and log details before fallback — `WallustSwww.sh`, `WallustConfig.sh`
  - `butterpal --json` errors were redirected to `/dev/null` leaving no diagnostic record
  - A failed Butterpal extraction now captures stderr to `~/.cache/butterpal/butterpal.log`
  - `WallustSwww.sh` includes Butterpal error details in `wallust-swww.log` on fallback
  - Sends a clear status notification on fallback instead of obscure Wallust failure messages

- The clipmanager test suite no longer hangs on inherited terminal stdin — tests/test-clipmanager-keybinds.sh
  - Fake `cliphist` in `test-clipmanager-keybinds.sh` ran `cat >/dev/null` unconditionally
  - On `cliphist wipe`, no stdin was provided, blocking on terminal stdin until timeout
  - Fake `cliphist` now drains stdin only on `delete`, and `run_manager` passes `</dev/null`
  - `run-all.sh` now passes `</dev/null` to all test suites
- The laptop panel follows the lid while the screen is locked — `UserConfigs/user_laptops.lua`
  - Hyprland drops binds without `locked` while hyprlock holds the session
  - Opening the lid at the lock screen (e.g. on wake) left the panel dark
  - Closing the lid at the lock screen left the panel on behind the lid
  - Both lid binds in `UserConfigs/user_laptops.lua` now pass `{ locked = true }`
  - `patches/94-user-laptops-lid-locked.sh` adds `{ locked = true }` to installed copies
  - `tests/test-user-laptops-lid-locked-patch.sh` pins the patch and stub binds
  - PR: [#176](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/176)
  - Thanks @Gesti2

- The Waybar preview no longer truncates the end of the bar
  - The strip squeezed every pill below its text to fit the card
  - The right end read as cut off, and only six modules per group showed
  - The preview now draws every module at its natural width
  - It scrolls sideways, with a themed track under the pills
  - The track is draggable, and the wheel steps it while it overflows

- The Control Center engine suite no longer leaves editors running
  - `edit-file` launches the editor in the background by design
  - The suite launched a real `kitty` + `nvim` pair, one per run
  - It now points `KOOLDOTS_DEFAULTS.edit` at a stub that records the file
  - Nothing a run launches outlives the suite any more

- The fastfetch image logo now matches the installed distribution
  - Every `kooldots-*.jsonc` named an image file that no longer exists
  - `copy.sh` copies this distro's image over `images/default.png`
  - It runs on install and on upgrade, express included
  - A kept legacy `config.jsonc` is repaired in place, not overwritten
  - Derivatives map to their base: Mint, Zorin and Pop!_OS to Ubuntu
  - EndeavourOS and CachyOS map to Arch, Kali to Debian
  - An unknown distro falls back to `linux-icon-box.png`
  - `"type": "small"` is commented out in the shipped configs

- The Waybar editor moves modules between columns again
  - The move ran inside the delegate that the move replaced
  - Assigning the array rebuilt the ListView and cut the handler short
  - The row left its column and arrived nowhere; the preview did not change
  - Every column edit now goes through one helper in `WaybarView.qml`
  - The edit is deferred with `Qt.callLater`, so it runs outside the delegate
  - Both arrays are written together, so a move cannot half-apply
  - Reorder, remove and add use the same deferred path
  - The row context menu is one shared popup instead of one per row
  - It was destroyed by the model change its own entry triggered
  - `ThemedMenuItem.qml` draws its rows from the theme
  - The menu now uses the theme font and no longer elides its labels

- Control Center Home shows the installed distribution's logo
  - The header always drew the Arch mark whatever distro was running
  - `KoolSettingsEngine.py` now reports `distro_id` and a Nerd Font glyph
  - Arch, Debian, Ubuntu, Fedora, openSUSE and NixOS map to their own logo
  - Derivatives use their base logo; anything unknown falls back to Tux
  - Glyphs come from the Nerd Font linux range (U+F300-U+F31B)
  - The bundled JetBrainsMono Nerd Font covers every glyph used

- Control Center Settings shows every option and actually saves changes
  - The page showed a handful of hardcoded values that never read from disk
  - Apply only printed a status line; nothing was written or reloaded
  - It now lists the shipped defaults from `lua/` merged with your overrides
  - Every option is grouped, searchable, and tagged `modified` when changed
  - Reset (↺) restores the shipped default for one setting
  - Apply writes changed values to a managed block in the target file
  - The block is validated with `luac`, backed up, then Hyprland reloads
  - Deleting the managed block returns that file to the shipped defaults
  - Startup edits now persist to `user_startup.lua` instead of being lost
  - Monitors lists the connected outputs with resolution, refresh and scale
  - Toggles shows the current clock format and game mode state
  - Window rules and user keybinds can now be deleted with confirmation
  - New `KoolSettingsEngine.py` parses the Lua config with `python3` only

- Waybar styles no longer carry unsupported percentage font sizes
  - Modern Waybar builds ignore percentage values on root and module rules
  - Removed unsupported `font-size: <percentage>` rules across 50 stylesheets
  - Bar dimensions now depend cleanly on module and window pixel declarations

- `copy.sh` preserves custom Waybar configurations and styles on updates
  - Waybar upgrades previously wiped `~/.config/hypr/waybar` and restored files
  - User-added configs, styles or custom modules could be lost or overwritten
  - `copy_waybar` now merges configurations using `rsync` without deletion
  - Custom files in `configs/`, `style/`, `styles/` and `UserModules` are kept
  - Legacy path references are repaired in place without destructive restores

- The keybinds panel no longer takes over the screen
  - Its card is capped at 1100x720, down from 1426x989
  - The second column and a dozen rows still fit before a scroll

- The blueman-applet and nm-applet tray icons are no longer started
  - `custom/qs-network` already covers Wi-Fi, ethernet and bluetooth
  - `enable_blueman()` no longer uncomments the shipped entry at install
  - `patches/93-network-applets-off.sh` comments a live entry on old installs
  - It stops a running applet too, so the icon goes without a relogin

- AGS overview transitions name their properties instead of `all`
  - `style.css` had four bare `<duration> cubic-bezier()` transitions
  - A missing property means `all`, so size and border were animated too
  - The search box names `min-width`, so it still grows smoothly
  - Task windows animate `background-color` and `opacity`
  - The unused radial helpers are now restricted to `opacity`

- Waybar workspace buttons animate only paint, never size
  - `transition: all` also animated `padding` and `border`, forcing relayout
  - The 47 themes that animate buttons now name `background-color` and `color`
  - Timing and easing are unchanged in every theme
  - Active and urgent labels fade instead of snapping from cyan to black
  - `color` is paint-only, so the no-relayout guarantee still holds
  - Aims at the freeze and GTK drawing failures in Waybar issue 4998
  - PR: [#175](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/175)

- The clipboard manager says so when the history is empty
  - rofi was handed no entries, so it exited without opening a window
  - The shortcut looked broken instead of reporting an empty history
  - `ClipManager.sh` now notifies `Clipboard history is empty`
  - Wiping the last entry ends in the same notification

- `ALT + DEL` wipes history again on rofi `libxkbcommon` 1.8 builds
  - Those builds report `Meta` with `Alt`, so `Alt-Delete` never matched
  - The key was typed into the search box as if no binding existed
  - `Meta` is not a rofi modifier token, so naming it failed to parse
  - `Alt-Meta-Delete` made rofi reject `kb-custom-2` with a startup error
  - Wipe is `Alt+Delete,Control+Shift+Delete`, which both builds parse
  - `CTRL + DEL` was unaffected and still deletes a single entry
  - `tests/test-clipmanager-keybinds.sh` guards both bindings and exit codes

- `hyprshot.sh` finishes the clipboard copy before it exits
  - The grab ran in the background while the script exited after one second
  - A process group reaped on exit could leave the image saved but uncopied
  - It now waits for `grim` and `wl-copy`, and no longer spins on `pgrep`

- `hyprshot.sh` reports a failed `wl-copy` instead of swallowing it
  - The image is written before the copy, so a saved file looked like success
  - The notification now says the copy failed, and stderr carries the status

- Clipboard history stores images and screenshots again
  - `SUPER + ALT + V` listed text only, while a screenshot still pasted fine
  - `wl-paste` in `ClipboardWatcher.sh` inherited the startup `.log` as stdout
  - With no `--type`, it infers one from that name, so only text types matched
  - Image-only offers were skipped silently, leaving cliphist with text alone
  - It now writes to `/dev/null`; diagnostics still reach the startup log
  - `tests/test-clipboard-watcher.sh` guards that redirect from being dropped
  - Issue: [#174](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/174)

- Screenshots are copied as `image/png` explicitly
  - `ScreenShot.sh` and `screenshot-region.lua` relied on `wl-copy` sniffing
  - `grim` output is always PNG, so all seven `wl-copy` calls now name the type

- `ToggleOpacity.sh` starts at 100% opacity and steps down to minimum
  - Toggling previously decreased opacity to 85% with 100% at the end
  - First toggle now sets full 100% opacity on the active window
  - Subsequent toggles step opacity down by `STEP` to `MIN_OPACITY`
  - Reaching minimum wraps back to 100% to repeat the cycle
  - Cycle now dynamically respects configured `STEP` and `MIN_OPACITY`

- `nwg-displays` arrangement import no longer fails on v0.5.0+
  - `nwg-displays` v0.5.0 unconditionally appends `,vrr,0` to monitor lines
  - `ds_from_nwg_conf` treated that as an unsupported extra setting
  - The arrangement import was refused and monitors reset to default state
  - Disabled VRR (`vrr,0`) is now ignored as it matches the default state
  - Active extras like `mirror`, `bitdepth` and `vrr,1` are still refused
  - Distros with older versions of `nwg-displays` remain fully supported
  - Issue: [#170](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/170)

- Dotfiles upgrade detects unrecognized distros correctly on Arch hosts
  - `kdu_distro_detect` fell back to host package managers on `unknown`
  - On an Arch host, testing non-Arch fixtures like Alpine matched `pacman`
  - Probing now only runs when checking `/etc/os-release` without overrides
  - An unrecognized distro fixture now keeps its check-only notice

- `SUPER + ALT + C` opens the Qalculate! window instead of a rofi prompt
  - The bind ran `RofiCalc.sh`, a rofi dmenu backed by the `qalc` CLI
  - It now launches `qalculate-gtk` directly, and `docs/Keybinds.md` says so
  - `lua/window_rules.lua` floats and centers its window at 55% x 45% of the
    monitor, matching both classes the app has reported (`qalculate` and
    `qalculate-gtk`); the old rules matched only the latter
  - `UserScripts/RofiCalc.sh` and its `rofi/config-calc.rasi` theme are removed
    because that bind was their only consumer

- A `Text Editor` choice in Quick Settings is no longer overridden
  - A `visual` of `nvim` or another TUI editor replaced it, shadowing `edit`
  - An inherited `$VISUAL` did the same, even with no `visual` configured
  - `visual` now wins only when it is a GUI editor set in the config file
  - `EDITOR` and `VISUAL` are exported from `edit`, so the CLI uses it too

- Per-window keyboard layout no longer resets unpredictably
  - `Tak0-Per-Window-Switch.sh` could start duplicate `--listener` processes
  - The `pgrep` check raced when two binds fired close together
  - The listener now takes an `flock` and exits if one already runs
  - Issue: [#168](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/168)

- `quirks:skip_non_kms_dmabuf_formats` no longer errors on Hyprland 0.56
  - It is a 0.57 option, and `lua/settings.lua` wrote it on every build
  - Now written only when the running build answers for the option

- The network panel closes when you click outside it
  - The card was the whole window, so there was no outside to click
  - The window now fills the monitor while the panel is open
  - That surface is the dismissal target; the card swallows its own clicks
  - It collapses to a single pixel while closed, so the desktop stays clickable
  - No dim, unlike the keybinds frame: this is a drop-down, not a modal
  - `WlrLayershell.namespace` is set, so `hyprctl layers` names the surface

- The network panel no longer opens itself
  - `Panel.qml` started with `shown: true`
  - Any shell (re)start showed it, including a config reload after `copy.sh`
  - It starts hidden now, like the keybinds and wallpaper applets
  - `QsNetworkPanel.sh` starts the shell and then opens the panel

- The Waybar network module stops probing containers and Tailscale every second
  - `status` built the whole snapshot, `docker stats` and all
  - The module draws only the device, Wi-Fi and Bluetooth records
  - Those probes can take longer than the second between the calls
  - `status` uses `snapshot_status` now, the subset it actually renders
  - `launch_panel` polls the new `ready` IPC call instead of `isOpen`

- Waybar no longer disappears after `copy.sh`
  - The copy replaces the config, style and modules a running bar watches
  - Waybar has no way to reload from a file that is gone, so it exits
  - `copy_phase2` moves the whole `hypr` tree aside for the fresh copy
  - A distro that runs the bar through `waybar.service` also saw it stopped
  - Nothing in `copy.sh` ever started the bar again
  - A bar that was running before the copy is now restarted at the end
  - The restart goes through `WaybarStartup.sh`, so exactly one bar returns
  - Reported on Fedora, Arch, Debian and Ubuntu

- `movetoworkspace +1` no longer moves the window to workspace 1
  - Lua reads `"+1"` as the number `1`, so the relative move was lost
  - Hyprland turns a Lua number back into `"1"`, an absolute workspace
  - A signed value now stays a string, which Hyprland parses as relative
  - Fixed in `system_keybinds.lua`, the helper and the migration template
  - `SUPER SHIFT + ]`, `SUPER CTRL + ]` and user binds using `+1` work again
  - Thanks to @andreineustroev for the report and the original fix
  - PR: [#165](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/165)

- `user_startup.lua` is no longer broken by an installer autostart entry
  - `enable_ags()`, `enable_asusctl()`, `enable_blueman()` matched the table
  - That `sed` address was unanchored, so it matched the COMMENTED opener
  - Every template before v2.3.28 ships the startup block commented out
  - The entry then landed outside any table, which is not valid Lua
  - The file stopped parsing, so none of its startup commands ran
  - `user_overrides.lua` reports that as one `[WARN]`, and nothing else
  - `lib_apps.sh` anchors the address and falls back to a live `exec_once()`
  - `patches/91-user-startup-orphan-entry.sh` repairs the files already broken

- The 24H answer at install now reaches every Waybar clock
  - The install prompt applied 12H only, so the 24H answer changed nothing
  - Its `sed` patterns had drifted off the modules files and matched nothing
  - `clock`, `clock#2` and `clock#5` therefore stayed on 12H as shipped
  - `ModulesVertical` was never edited at all
  - `format-alt` is toggled too, so the extended display cannot disagree
  - `clock#forest` and `clock#text` were outside the toggle entirely
  - Both now have a 12H/24H pair and are edited with the rest
  - The Waybar half is delegated to `ToggleWaybarTime.sh`
  - That is the script Quick Settings already runs, so they cannot drift
  - The prompt now offers 24H or 12H and applies whichever is answered
  - The shipped modules and hyprlock templates now default to 24H
  - The hyprlock hour label is swapped rather than set one way
  - Answering 24H used to leave a 12H lock screen
  - `hyprlock-2k.conf` had a live seconds label inside a commented block
  - `test-waybar-clock.sh` covers both answers and the shipped defaults
  - Issue: [#163](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/163)

- Workspace to display bindings from `nwg-displays` are applied again
  - `nwg-displays` writes them to `workspaces.conf`, which nothing loads
  - The Lua config reads `UserConfigs/workspaces.lua`, which held no rule
  - So `SUPER` + `1`..`0` put the workspace on whichever monitor had focus
  - `MonitorWatcher.sh` now imports that file as `hl.workspace_rule` entries
  - Imported rules are marked, so a rule of your own is never rewritten
  - A workspace you unassign in `nwg-displays` keeps its layout
  - `ChangeLayout.sh` no longer binds a monitor when a layout is changed
  - A layout belongs to the workspace, not to the display it was on
  - An old rule left with `monitor` in it is cleared on the next layout change
  - `PersistWorkspaceLayout.sh` no longer writes the dead `workspaces.conf`
  - Issue: [#162](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/162)

- `custom/qs-network` now matches each Waybar style's module treatment
  - Styles had a pasted `#custom-qs-network` rule with padding and radius
  - The module was missing from each style's shared module selector list
  - It now inherits the same pill, underline or background as `#network`
  - `Garuda.css` and `Wallust-Box-type.css` use an underline, not a pill
  - `Matt-bright-style.css` has no shared list, so it gets a standalone rule
- Quickshell applets no longer render pure white in dark themes
  - `templates/qml_color.json` mapped `layerBackground1` to `color7`
  - In dark palettes `color7` is the light foreground text color
  - Workspace cards in overview read `colLayer1`, which became pure white
  - `templates/qml_color.json` now maps to `background` and `color12`
  - `overview/common/Appearance.qml` derives surface layers via `ColorUtils.mix`
  - `MaterialThemeLoader` discards light layer overrides in dark mode
- Network widget paths no longer fail on non-standard XDG environments
  - `Backend.qml` and `QsNetworkPanel.sh` resolved from an obsolete path
  - Relative and environment-based path resolution restores functionality

- A saved config file applies again after a dots upgrade
  - An inotify watch follows the inode, not the path
  - The upgrade backs `~/.config/hypr` up and copies a new tree in
  - The watches then pointed at deleted directories and never fired again
  - `inotifywait` stayed alive, so the watcher looked healthy but was deaf
  - `LuaConfigWatch.sh` records each directory's inode and re-arms on a change
  - Re-arming reconciles every watched file, so a save meanwhile still lands
- The `custom/dot_update` Waybar tooltip is no longer blank
  - `tooltip-format` is rendered as Pango markup, not plain text
  - The text held a bare `&` in `Download & upgrade`
  - Pango rejects that, so the tooltip parsed to nothing
  - It is escaped as `&amp;` now

- Clients that need an alpha buffer can start again, e.g. `kitty` on a VM
  - `quirks:skip_non_kms_dmabuf_formats` defaults to `true`
  - It narrows advertised renderer dmabuf formats to the display's scanout set
  - On `virtio-gpu` that left only `XRGB8888`, so no alpha `EGLConfig` existed
  - `kitty` failed with `EGL: No EGLConfigs returned`
  - GLFW asks for `EGL_ALPHA_SIZE 8`, which no offered config had
  - `lua/settings.lua` now sets `skip_non_kms_dmabuf_formats = false`
  - Existing installs get it from the refreshed system config, no patch needed
- The dots upgrade no longer stops at the first clone
  - `kdu_clone_args` listed the clone options but not the `clone` subcommand
  - `KooLsDotsUpgrade.sh` ran `git --depth=1 <url> <dest>`, which git rejected
  - It aborted with `Could not clone Debian-Hyprland.` before downloading
  - The argument list now starts with `clone`, so the plan matches the run
- Gentoo is detected again, so the dots upgrade runs there
  - `/etc/os-release` quotes its values with single quotes on Gentoo
  - `kdu_os_release_value` stripped only double quotes
  - `ID` read as `'gentoo'`, so detection fell through to `unknown`
  - The upgrade then refused with `Automatic upgrade is not available`
  - Either quote style is stripped, and Gentoo takes the dotfiles-only path
- Rainbow Borders applies the border again on Hyprland 0.57
  - 0.57 removed the legacy `keyword` socket command
  - `hyprctl keyword` still exits 0, answering `unknown request`
  - Both scripts read that as a successful write, so nothing was applied
  - `RainbowBorders-low-cpu.sh` now writes every tick with `hyprctl eval`
  - `RainbowBorders.bak.sh` does the same for the one-shot write
  - `hl.config()` runs in Hyprland's Lua state, which answers exactly `ok`
  - A rejected command is no longer mistaken for a write that worked
  - `keyword` stays as a fallback for builds with no `eval` command
  - The animated loop exits on `SIGTERM`/`INT` after restoring
  - Without the exit it resumed and overwrote the restored border
  - It also survived `SIGTERM`, leaving a loop that kept rewriting
  - Restore reads the 0.57 `gradient data:` line and adds the `0x` prefix
  - That line prints bare hex, which the colour parser rejected
- The Rainbow Borders mode survives a config reload
  - A reload re-runs the config, which never sets `general:col.active_border`
  - `lua/decorations.lua` is a template and is deliberately not loaded
  - So every reload put the border back to the default `ffffffff 0deg`
  - Only `WallustSwww.sh` re-applied a mode, and only on a wallpaper change
  - `RainbowBordersReloadWatch.sh` subscribes to the Hyprland event socket
  - On `configreloaded` it runs `RainbowBordersStartup.sh`
  - That is the one implementation every other caller already used
  - A reload burst is settled first, so one reload re-applies the mode once
  - Started unconditionally from `lua/startup.lua`; it costs one idle `socat`
  - The socket path is re-resolved on reconnect, so a Hyprland restart is followed
- The config is no longer reloaded every ~2 seconds
  - `DisplayProfile.sh` rewrites `UserConfigs/monitors.lua` on every apply
  - The `configreloaded` that follows made `MonitorWatcher.sh` re-apply
  - It re-applied the named layout, rewriting the same bytes with a new mtime
  - `LuaConfigWatch.sh` reloaded for that mtime, so the two looped
  - It now hashes every watched file and skips a write that changed nothing
  - A real save, a new file and a deletion still reload
  - The baseline is seeded at startup, so restoring it is ignored too
  - The polling fallback applies the same check
  - Measured: 3 `configreloaded` per 6s before, 0 after
- `Wallust Color` and `Gradient Flow` use the wallpaper palette again
  - `RainbowBorders.bak.sh` read the palette with an awk parser
  - It accepted `0x…`, `#RRGGBB` and `rgb(r,g,b)`
  - Wallust writes `rgb(RRGGBB)`, six hex digits and no commas
  - Nothing matched, so `WALLUST_COLORS` came out empty
  - The script then silently fell back to the plain rainbow palette
  - So both modes rendered the same border as `Original Rainbow`
  - The parser now also reads `rgb(RRGGBB)` and `rgba(RRGGBBAA)`
  - That is the form `lua/user_decorations_helper.lua` already parsed
- `Original Rainbow`, `Wallust Color` and `Gradient Flow` read as a gradient
  - `RainbowBorders.bak.sh` wrote the gradient at a fixed `270deg`
  - A one-shot gradient at an axis-aligned angle is flat on two edges
  - At `270deg` the long top and bottom edges were one colour each
  - A 1px `border_size` made that read as a solid hairline border
  - The angle is now a `45deg` diagonal, so all four edges carry colour
  - `RB_ANGLE` overrides it; `0` and `90` are the flat-edge cases
- Quickshell's generated palette holds valid colours again
  - `templates/qml_color.json` prefixed two values with its own `#`
  - Wallust writes `#RRGGBB`, so those lines rendered `##RRGGBB`
  - `accentSecondary` and `borderSecondary` were both invalid colours
  - The stray `#` is gone; every other value already used `{{colorN}}`
  - Written on every wallpaper change, so it reached every install
- A wallpaper change no longer kills Ghostty's own theme list
  - `Ghostty_themes.sh` and `GhosttyThemeGuard.sh` run `ghostty +list-themes`
  - `pidof ghostty` matched that run as well as the running terminal
  - The reload signal went to both, so the list came back empty or short
  - The guard read that as the theme not being installed
  - It then commented the theme out and fell back to wallpaper colours
  - `TerminalSignal.sh` resolves the application and skips CLI invocations
  - A ghostty subcommand is a `+` argument; kitty adds `@` for remote control
  - `WallustSwww.sh`, `ThemeChanger.sh`, `Ghostty_themes.sh` use it
  - `GhosttyThemeGuard.sh` and `Kitty_themes.sh` use it too
  - The list is read in about 65ms, so the window was short but real
  - `tests/test-terminal-signal.sh` covers the skip
- `Refresh.sh` brings Waybar back on NixOS
  - It handed `/bin/bash` to `systemd-run` and to `setsid`
  - NixOS ships no `/bin/bash`, so the bar was never relaunched
  - Both now use `"$BASH"`, the bash already running the script
  - That is absolute, so systemd's own `PATH` does not matter
  - `tests/test-shebangs.sh` checks the rule repo-wide
- The Ghostty theme menu lists the installed themes again
  - It keeps only themes `ghostty +list-themes` reports
  - Ghostty 1.4.0 tags the bundled set `(resources)`
  - The filter stripped only `(user)` and `(builtin)`
  - So the exact match missed and every built-in read as missing
  - The menu offered only themes present as user theme files
  - From a terminal it looked full: the resources path is set there
  - Under rofi that path is unset, so the list came up nearly empty
  - Any lowercase tag in parentheses is stripped now
  - `GhosttyThemeGuard.sh` had the same filter and is fixed too
  - A theme commented twice no longer produces two identical rows

- The network widget lists every wired interface with all of its addresses
  - Only the first `IP4.ADDRESS` from `nmcli device show` reached the panel
  - Aliased and secondary IPv4 addresses and global IPv6 were dropped
  - A second wired NIC appeared with an empty info block
  - `QsNetworkPanel.sh` now reads `ADDR` records from `ip -o addr`
  - `Backend.qml` attaches them to the device, so aliases list under `Address`
  - Link-local `fe80::` addresses are left out
- The network panel drops down under the Waybar module again
  - It was pinned to the top-right corner with a fixed right margin
  - Layer shell exposes no module geometry, so the pointer is the anchor
  - The panel centres on the pointer whenever that is on a screen edge
  - A keybind opened with the pointer elsewhere keeps the default corner
  - It is 620px wide, so the six tabs no longer wrap onto a second line

- The Ethernet tab lists a NIC that NetworkManager leaves unmanaged
  - Some VM images hand the NIC to `/etc/network/interfaces` instead
  - NetworkManager then reports the device `unmanaged` and the tab stayed empty
  - `QsNetworkPanel.sh` marks every device `managed`; `Backend.qml` carries it
  - An unmanaged device is listed read-only, with no Connect or Disconnect
  - It still gets its info block, with the address the kernel reports
  - `connected (externally)` counts as connected now, not as unmanaged
  - The script and `Backend.qml` both read the state that way

- The network widget keeps working without `nmcli`
  - `nmcli` missing, or a snapshot that lists no devices at all, blanked the tab
  - The wired list then comes from `ip` and `/sys/class/net` instead
  - Each NIC keeps its addresses, gateway and MAC, read-only
  - The footer says why, in the error colour, from an `ERR` snapshot record
  - The Waybar tooltip carries the same line
  - One `notify-send` per session names the missing NetworkManager
  - Its marker is only written when `notify-send` exists, so it repeats otherwise
  - DNS falls back to `resolvectl` when `resolv.conf` lists 127.0.0.53/54 or nothing
    - systemd-resolved leaves only its stub there, so the real servers are asked
    - The `resolvectl` answer replaces the list whenever it has one
  - The README covers the fallback, the unmanaged case and a NIC migration recipe

- The Docker tab's switch showed off while the daemon was running
  - That switch was the `Stopped` filter, which hid stopped containers
  - The tab reads the daemon with `docker info`; the switch starts/stops it
  - The stopped-container filter moved beside `Containers`, as `Show stopped`
  - Podman behaves the same way through `podman info`

- The panel footer showed a Bluetooth note with another tab open
  - `NOTE` now carries the tab it belongs to
  - The footer only shows a tagged note while that tab is the open one

- The container log viewer opened behind the network panel
  - The panel is an overlay surface, so it covered the window it launched
  - It closes first now, and the window floats centred under its own class

- Deleting the active Waybar layout no longer reports a missing file — `KoolSettingsEngine.sh`, `Backend.qml`
  - The delete removed the file and repointed `config`, then the editor reloaded
    the name it had just deleted and showed `Config file not found`
  - The delete had worked: restarting the editor showed the file gone
  - `delete_waybar_config` repairs `config` after the removal, so a symlink that
    was already dangling is fixed too
  - `get_waybar_layout` with no name answers `TOP-Default`, or the first layout,
    when the symlink resolves to a file that is not there
  - `Backend.qml` reloads through the symlink after a delete, never by the
    deleted name
  - `test-control-center-engine.sh` pins both the delete and the dangling link

## Added:

- Bluetooth un-pair and remove buttons in network widget — `BluetoothTab.qml`, `QsNetworkPanel.sh`
  - Added dedicated unpair (`󰌹`) and remove (`󰆴`) buttons for connected and paired Bluetooth devices
  - `QsNetworkPanel.sh` handles BlueZ `unpair` and `remove` commands to resolve pairing key desyncs

- Hyprlock wallpaper selection uses Quickshell Wallpaper Carousel — `HyprlockWallpaperSelect.sh`, `Carousel.qml`
  - HyprlockWallpaperSelect.sh launches Quickshell Carousel in dedicated hyprlock mode, with Rofi fallback via --rofi
  - Carousel.qml supports hyprlock target mode and direct wallpaper application

- Quickshell Wlogout theme preset selection menu — `QsWlogoutTheme.sh`, `wlogout-theme/`
  - New Quickshell GUI applet in `config/quickshell/wlogout-theme/` displaying theme preset cards with live Wallust theming
  - `RofiWlogoutTheme.sh` defaults to the Quickshell applet while preserving the Rofi menu via `--rofi` fallback

- SDDM and Wlogout wallpaper selection uses Quickshell Wallpaper Carousel — `sddm_wallpaper.sh`, `RofiWlogoutWallust.sh`
  - `sddm_wallpaper.sh` and `RofiWlogoutWallust.sh` launch Quickshell Carousel in dedicated SDDM or Wlogout mode, falling back to Rofi
  - `Carousel.qml` supports SDDM and Wlogout target modes and adds `Ctrl+W` shortcut for Wlogout background

- Options for SDDM wallpaper, Hyprlock screen, and Wlogout theme in Control Center — `HomeView.qml`, `TogglesView.qml`
  - Control Center Home and Toggles views gain direct launch cards for SDDM wallpaper, Hyprlock background, and Wlogout theme presets
  - `Backend.qml` routes the actions to `sddm_wallpaper.sh`, `HyprlockWallpaperSelect.sh`, and `RofiWlogoutTheme.sh`
- SDDM (`Ctrl+S`) and Hyprlock (`Ctrl+H`) wallpaper shortcuts in Wallpaper Carousel — `Carousel.qml`, `QsWallpaper.sh`
  - `QsWallpaper.sh` adds `apply-sddm` and `apply-hyprlock` subcommands with direct `--file` parameter support
  - `Carousel.qml` binds `Ctrl+S` to apply the centered wallpaper to SDDM and `Ctrl+H` to apply it to Hyprlock

- Quickshell calculator applet with four modes and two themes — `quickshell/calculator/`, `QsCalculator.sh`
  - New applet in `config/quickshell/calculator/` with a mode tab row: Standard, Scientific, Programmer and Units
  - Standard and Scientific share `ExpressionCore.qml` and `math.js`, a tokenizer and recursive-descent parser (no `eval`), so precedence, parentheses, `!`, `%` and functions evaluate exactly
  - Scientific adds `sin`, `cos`, `tan`, `ln`, `log`, `√`, `x²`, `xʸ`, `1/x`, `abs`, `π`, `e`, parentheses, `n!` and a `DEG`/`RAD` switch
  - Programmer mode restricts digit entry per base, shows HEX/DEC/OCT/BIN readouts live, and adds bitwise `AND`, `OR`, `XOR`, `NOT`, shifts and integer arithmetic
  - Units mode in `units.js` covers length (km/miles, m/ft), mass (kg/lb), speed (km/h to mph), temperature (°C/°F/K), volume, area, data and time, with From/To cycling and a swap button
  - The keyboard drives every mode in `Panel.qml`: digits, operators, Enter, Backspace, Delete and Esc; `QsCalculator.sh` toggles, opens and closes the applet
  - `copy.sh` and `lib_copy.sh` copy the calculator applet beside the other quickshell apps
- Calculator theme slide switch selects system Wallust or Catppuccin dark — `Theme.qml`, `Panel.qml`
  - Header slide switch shows System (left, default) and Catppuccin (right)
  - System mode follows `colors-waybar.css`, then `qml_color.json`, then built-in dark colours, and repaints live when the wallpaper changes
  - Catppuccin mode applies the Catppuccin Mocha dark palette and ignores Wallust updates
  - The choice is saved in `~/.config/quickshell/calculator-state.json` through `shell.qml` and restored on start
  - `QsCalculator.sh theme wallust|catppuccin` and the `calculator setTheme` IPC call switch it too
- Control Center Window Rules supports layer rules — `KoolSettingsEngine.sh`, `WindowRulesView.qml`
  - Layer rules defined in `UserConfigs/user_layer_rules.lua` and `lua/layer_rules.lua`
    were not parsed or editable from the Control Center
  - `list-rules` now parses both `apply_window_rule` and `apply_layer_rule`, tagging
    each rule with `rule_type: "window" | "layer"` and `source: "system" | "user"`
  - Added `apply-layer-rule` and `delete-layer-rule` commands to `KoolSettingsEngine.sh`
  - Window Rules tab gained a dedicated Layer Rules category filter, namespace
    matching, and action chips for blur, xray, dim_around, ignore_alpha and animation
  - Settings options now show explicit `system` vs `user` tags in `SettingRow.qml`
- Control Center Settings lists and edits environment variables — `KoolSettingsEngine.py`, `EnvEditor.qml`
  - The Settings tab had no page for `UserConfigs/user_env.lua`; session variables
    were only editable by hand
  - The new `Environment` section lists every `hl.env()` variable in effect, not
    only the ones you changed
  - Shipped values come from `lua/env.lua` and `configs/system_env.lua` and are
    tagged `system`; your own lines are tagged `user`
  - A `system` row has no switch because `lua/env.lua` sets it on every start and
    there is nothing of yours to switch off: editing the value takes it over and
    writes the override into `user_env.lua`, after which the row gains the
    switch, the ↺ reset and delete
  - The switch is the line itself, so off is `-- hl.env("NAME", "value")`, the
    shape `WaybarFont.sh` and `copy.sh` already write when they clear an override;
    those scripts keep matching a line inside the block
  - `env-list` merges both files by variable name and reports `value`, `default`,
    `has_default`, `enabled`, `source`, `overridden` and `readonly`
  - `env-render` rewrites the managed block in `user_env.lua` and folds a
    hand-written `hl.env()` line into it, so it becomes editable and deletable
  - Everything outside the block survives, so the shipped template's header and
    example lines are kept
  - A name the panel never showed is kept when it applies: it was written while
    the panel was open, and only a name the panel showed can have been deleted
    on purpose
  - `DOTS_VERSION` is read-only, as is a shipped value built from an expression
    such as `KITTY_CONFIG_DIRECTORY`, which is listed as it is written
  - An invalid or duplicate name is refused with the reason, and the file is not
    touched
  - `_install_rendered` now reports the engine's own reason for a rejected
    render, which the GUI showed as a generic failure before
  - Applying re-reads the settings and the toggles, because Default Applications
    reads `EDITOR`/`VISUAL` from the same file and the weather toggle reads
    `WEATHER_UNITS` from it
  - `EnvRow.qml` redraws from a `revision` counter rather than a rebuilt model,
    so typing in a value field does not drop its focus
  - `test-control-center-engine.sh` pins the merge, the override, the switch
    falling back to the shipped value, a delete, the fold, the untouched
    expression, both refusals and the weather toggle; the wiring checks also
    cover every command `Backend.qml` sends and every field the page reads
- Waybar workspace icons show Luciole as a file manager — `ModulesWorkspaces`
  - `dev.noctalia.luciole` joins the existing file manager class regex
  - It uses the same `󰝰` glyph as Thunar, Nemo and Nautilus
- Luciole opens as a centered floating window at 80% size — `lua/window_rules.lua`
  - The `float-center-luciole` rule matches `^dev\.noctalia\.luciole$`
  - It sets `float = true`, `center = true` and
    `size = "(monitor_w*0.8) (monitor_h*0.8)"`
- Luciole file manager follows the Wallust palette live — `colors-luciole.toml`, `copy.sh`
  - Luciole is not GTK or Qt; it reads its own 28-role palette from
    `$XDG_CONFIG_HOME/luciole/colors.toml` and reloads it live when it changes
  - `templates/colors-luciole.toml` maps the Wallust palette to `[colors]` and `[dark]`
  - `wallust.toml` and `wallust-v4.toml` write both
    `~/.config/luciole/colors.toml` (the live palette) and
    `~/.config/hypr/luciole/colors.toml` (the dots copy)
  - `config/hypr/luciole/colors.toml` ships a default palette matching the dots theme
  - `copy.sh` seeds `~/.config/luciole/colors.toml` with that default as a real
    file, replacing the old symlink; Luciole only watches the `luciole` folder,
    so a symlink across folders produced no event and required a restart
    unless a real user palette already exists there
- Hyprlauncher menu themed by Wallust with rounded corners, icons and terminal commands — `hyprlauncher.conf`, `hyprtoolkit.conf`, `HyprLauncher.sh`
  - `hyprlauncher.conf` enables `show_apps_on_open`, desktop icons and `desktop_terminal = kitty`
  - `ui:window_size` is `462 608`, 20% wider and 35% taller than `385 450`
  - Hyprtoolkit font sizes are 50% larger: `h1_size = 29`, `h2_size = 23`,
    `h3_size = 20`, `font_size = 18`, `small_font_size = 15`
  - `cache:enabled` sorts commonly used apps above others; installed apps show on open
  - `SUPER SHIFT D` opens `HyprLauncher.sh`; `SUPER D` stays the default Rofi drun launcher
  - `templates/colors-hyprtoolkit.conf` is a new Wallust template for `hyprtoolkit.conf`
    with palette colors, `rounding_large = 16` and `rounding_small = 10`
  - `wallust.toml` and `wallust-v4.toml` write `~/.config/hypr/hyprtoolkit.conf`
  - `HyprLauncher.sh` toggles hyprlauncher and generates terminal-command desktop
    entries from `hyprlauncher-commands.conf`, then falls back to rofi when
    hyprlauncher is missing
  - The dock launcher and session startup use `HyprLauncher.sh`
- Control Center toggles hide the Hyprland update and support banners — `KoolSettingsEngine.py`, `TogglesView.qml`
  - Hyprland ships two nag banners: `ecosystem.no_update_news` on start and `ecosystem.no_donation_nag` for support
  - Both ship disabled in `lua/settings.lua` (`no_update_news = true`, `no_donation_nag = true`)
  - The Toggles page shows a card for each banner and calls `set-toggle update_news` / `donation_nag`
  - `toggle_nag` flips the value through the managed block in `user_settings.lua`, so it is validated, backed up and reloaded like other settings
  - `get-toggles` reports `update_news_enabled` and `donation_nag_enabled` from the merged defaults and overrides
  - `test-control-center-engine.sh` pins the disabled default, both toggles and the reset

- The Waybar editor can rename and delete layouts — `WaybarView.qml`, `KoolSettingsEngine.sh`
  - `Rename` and `Delete` sit on the bottom bar, after `Edit`, in the Waybar tab only
  - `ActionButtons.qml` gained opt-in `canRename` and `canDelete` flags, so the
    other five tabs keep the bar they had
  - Both act on the layout loaded in the arranger, not on a config-drawer pick,
    which the drawer has already cleared
  - Rename refuses an empty name, a name with `/`, and a name another layout
    already uses; the confirm button stays disabled and says why
  - `rename_waybar_config` checks the same rules again and replies without
    touching the file, so the editor cannot overwrite a layout
  - Renaming the active layout moves `config` with it and restarts Waybar
  - Delete asks for confirmation, keeps a copy in `backups/`, and removes the
    file and its `.bak`
  - Deleting the active layout points `config` at `TOP-Default` (else the next
    layout), restarts Waybar and reloads; the last layout cannot be deleted
  - `test-control-center-engine.sh` covers the refusals, both symlink moves,
    the fallback and the restart

- Optional screen auto-rotation for convertibles and tablets — `AutoRotate.py`, `autorotate.service`, `copy.sh`
  - Screen, touchscreen and pen turn together; on laptops with a tablet-mode
    switch (Lenovo Yoga) only in tablet and tent mode
  - Reads the accelerometer directly from sysfs (`*_raw`, or the already-scaled
    `*_input` channels on sensors that have no raw ones); `iio-sensor-proxy` is the fallback
  - Opt-in: `copy.sh` asks on a Lenovo Yoga with Yes as the default, otherwise
    with No; `--autorotate` / `--no-autorotate` answer it up front, and
    `--no-autorotate` disables an existing unit on an upgrade
  - Runs as the `autorotate.service` user unit and finds the running Hyprland itself
  - A Waybar toggle in the laptop group and `SUPER ALT T` freeze or resume
    rotation; the Waybar module stays hidden until the opt-in exists
  - The Control Center's Toggles page reports the state and switches it, reading
    the opt-in and state files rather than starting the daemon
  - Only the internal panel rotates when an external monitor is attached;
    `AUTOROTATE_OUTPUT` names the outputs to rotate instead
  - Every write is checked for Hyprland's `ok` reply and retried, so a rejected
    rotation is never reported as applied
  - `AutoRotate.py toggle` freezes and resumes rotation

- Auto-rotation diagnostics gather hardware, state and logs into one file — `AutoRotate-diags.sh`
  - Writes `~/Documents/AutoRotate-<datetime>.log` and creates the directory if it is missing
  - Records the Hyprland write path (`eval` vs `keyword`), monitors, devices,
    the opt-in and freeze state, the daemon and the user service
  - Dumps every IIO accelerometer channel with its `ACCEL_MOUNT_MATRIX`, the
    tablet/switches input block and the live `SW_TABLET_MODE` bits
  - Reports missing dependencies instead of failing, and skips access it does not have
  - Runs `tests/test-autorotate.sh` (no hardware needed) and appends 100 journal lines
  - `--rotate-test` turns the panel through 0/90/180/270 and back through
    `AutoRotate.py` itself, so mode, position and scale follow the daemon's path
  - `--sample <seconds>` records the accelerometer while the device is turned
    through its positions, with per-sector mean vectors and the angle `CENTRE`
    expects, which is what separates an axis-sign bug from a mount-matrix one
  - `AUTOROTATE_DIAGS_DIR` moves the log; `AUTOROTATE_DIAGS_SELFTEST=0` skips the suite

- Both user guides gain a "When something goes wrong" table — `KoolDots-UserGuide.md`, `KoolDots-UserGuide.es.md`
  - Section 10 in English and Spanish, with its table of contents entry
  - The first row is `AutoRotate-diags.sh` (and `--sample`), the one that needs a log for triage
  - The rest point at `hyprctl configerrors`, the keybind search, the Waybar restart and the upgrade HOWTO
  - Until now the guides only linked the per-topic HOWTOs and had no place to look when something failed
- Opt-in fix for the fullscreen video delay — `Toggle-FullScreen-delay.sh`, `HOWTO-fix-fullscreen-delay.md`
  - Opening a video fullscreen blanked the display for 5+ seconds on 2K+ panels
  - Nothing crashed: the display was renegotiating its picture mode
  - `render:send_content_type` reports what is on screen, so the monitor can
    switch its own profile
  - `render:cm_auto_hdr` switches into HDR mode for a fullscreen HDR app
  - Both cost a feature, so neither is a shipped default; this is opt-in
  - `Toggle-FullScreen-delay.sh on|off|toggle|status` applies it to the session
  - It writes with `hyprctl eval` and counts only the reply `ok` as success
  - `hyprctl keyword` answers `unknown request` while exiting 0 on 0.57+, so a
    refused write read as success; `keyword` is kept only for 0.56 and older
  - It reads both values back, because exit status alone is not proof
  - The commented block in `UserConfigs/user_settings.lua` makes it persistent
  - On an HDR display, `send_content_type` alone is the narrower choice
  - `render:direct_scanout` and `misc:vrr` are already 0 by default, so the
    commonly quoted `--batch` form changes nothing for them, and
    `render:cm_fs_passthrough` is not an option on 0.57.2 at all
- `patches/95-fullscreen-delay-block.sh` gives old installs the delay block
  - `copy.sh` only ADDS missing `UserConfigs` files, so old installs never saw it
  - The appended block is commented, so it changes no running config
  - Skipped when the sentinel, the shipped header, or the user's own setting is
    already present
- `CTRL SHIFT W` opens the legacy wallpaper menu — `system_keybinds.lua`
  - `SUPER W` opens the Quickshell carousel where it can run, and reaches the
    rofi menu only as the fallback when it cannot
  - `CTRL SHIFT W` runs `WallpaperSelect.sh`, listed as `Legacy Wallpaper Menu`
    in the keybind menu
  - The chord was free; no other bind changed
- Wallust generates btop colors matching the active wallpaper palette — `templates/colors-btop.theme`, `wallust.toml`
  - Added btop theme template `config/hypr/wallust/templates/colors-btop.theme`
  - Registered `btop` template and target in both `wallust.toml` and `wallust-v4.toml`
  - Configured `config/btop/btop.conf` to use `color_theme = "wallust"`
  - Shipped default `config/btop/themes/wallust.theme` fallback so btop starts cleanly before first Wallust run
  - PR: [#177](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/177)
  - Thanks @tak0dan
- Waybar modules can be dragged to reorder them — `ModuleRow.qml`, `tests/test-waybar-drag-reorder.sh`
  - Press the handle on the left of a row and drag it up or down its column
  - The row follows the pointer, so one gesture can move it several places
  - A line shows where the row will land, and the drop applies on release
  - The arrows still step a row one place at a time
  - Right click the handle, or anywhere on the row, for the move menu
  - `ModuleRow.qml` holds the row once instead of once per column
  - `tests/test-waybar-drag-reorder.sh` pins the drag arithmetic

- Phase 2 Waybar visual layout arranger and module editor in Control Center
  - Visual 3-column arranger for Start (left), Center, and End (right) modules
  - Real-time layout preview bar reflecting module positions and ordering
  - Reorder modules with move up/down and cross-column migration buttons
  - Direct editor button on each module opens definition in default editor
  - Displays current active config filename with `Current cfg: <name>`
  - Auto-clones system presets to `[Custom-#]-<name>` to protect defaults
  - Automatically increments clone number when cloning existing custom files
  - Pre-flight JSONC syntax validation and instant Waybar restart on apply
  - Searchable Add Module modal covering 48+ core and custom Waybar modules

- Option to edit focused UserConfigs file in default editor from Control Center
  - Adds direct editor launcher for active configuration files
  - Supports both GUI and terminal-based editors via `LaunchTerminal.sh`
  - Action button in bottom bar dynamically targets whichever file is in focus
  - Clickable file badge in contextual help drawers opens file in editor
- KoolDots Control Center native Quickshell GUI settings application
  - `KoolControlCenter.sh` launches unified GUI on `SUPER + SHIFT + E`
  - Legacy quick settings sits on `SUPER + ALT + E`; emoji menu on `SUPER + CTRL + E`
  - Horizontal tabs: Home, Keybinds, Settings, Rules, Startup, Toggles, Monitors
  - Pre-flight syntax validation and duplicate check via `KoolSettingsEngine.sh`
  - Automated timestamped backups in `backups/` and one-click revert
  - In-app diagnostic error modal with `Copy Error for AI` button
  - Centralized `HelpService.qml` with page summaries and section help drawers
  - `docs/KoolDots-Control-Center.md` documents architecture and next steps
  - `tests/test-control-center-engine.sh` validates engine and error logging

- Global Waybar font family and font size modifier with Quickshell applet
  - `WaybarFont.sh` modifies font-family and font-size across all 52 styles
  - Reads and writes `WAYBAR_FONT` and `WAYBAR_FONT_SIZE` in `user_env.lua`
  - `quickshell/waybar-font` provides floating centered GUI at 45% screen
  - Real-time searchable font list, size presets, live preview and restore
  - Apply restarts Waybar while keeping window open for visual verification
  - `patches/45-waybar-font.sh` preserves overrides across `copy.sh` updates
  - Added to Quick Settings menu under `Waybar Font & Scaling Settings`
  - `tests/test-waybar-font.sh` validates engine, overrides, and update patch

- The layout tracker can run as a user service, enabled from `copy.sh`
  - `copy.sh` asks once on install, and `--layout-tracker` answers yes
  - `config/systemd/user/tak0-layout-tracker.service` is copied with the rest
  - Upgrades and express upgrades leave the service as it is
  - Without it the tracker still starts on the first per-window toggle
  - Adapted from [tak0-layout](https://github.com/tak0dan/QoL-Script-For-Hyprland-By-Tak00/tree/main/layout-tracker)
  - PR: [#172](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/172)

- Per-window keyboard layout learns which layout each app uses
  - `Tak0-Layout-Tracker.py` counts focus time per layout, per app
  - A new window opens in that app's most used layout
  - Counts fade with a 14-day half-life, so recent habits count most
  - Layouts removed from `kb_layout` keep their history
  - The data file is compacted on every write and stays small
  - `Tak0-Per-Window-Switch.sh` starts it on the first toggle
  - Without `python3` the previous listener is used as before
  - Adapted from [tak0-layout](https://github.com/tak0dan/QoL-Script-For-Hyprland-By-Tak00/tree/main/layout-tracker)
  - PR: [#171](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/171)

- Network widget Docker and Podman tabs list each container's state and actions
  - Every container shows its state, then start/stop, restart and logs buttons
  - The terminal button opens `bash` in the container, `sh` where it has none
  - Logs are captured to a file and opened in `lnav`, so they can be searched
  - Otherwise `$EDITOR`, then `emacs`, `hx`, `nano`, `more`
  - Shift-click the logs button to follow the stream live through `lnav`
  - Ctrl-click copies the captured log file's path
  - Hovering the button shows that path in the panel footer
  - `Restart N` and `Stop N` beside `Containers` act on the running ones
  - The `Containers` heading says `3 of 5` when the list scrolls
  - A gear beside `Show stopped` opens an editable viewer field
  - The field shows the editor `$EDITOR` names, not the `$EDITOR` keyword
  - Long container lists page with `‹ Prev` / `Next ›` under the list
  - A missing `$EDITOR` reports `viewer app not found` in a notification
  - Restart and terminal are dimmed while the container is not running
- Tailscale host SSH management, testing and config sync in network widget
  - Connect button left of status launches SSH session in configured terminal
  - Connect button is disabled and dimmed when the peer host is offline
  - Settings icon opens host modal to edit hostname, IP, port, user and auth
  - Detects installed local terminals and validates custom terminal commands
  - Dropdown selector for SSH private keys in `~/.ssh` with path verification
  - Test connection button verifies network reachability and SSH authentication
  - Failed connection tests and launches record to log and notify via desktop
  - Export config, import config and view logs buttons added to Tailscale tab
  - Log viewer modal supports Text and structured JSON format with save to disk
  - Host profiles persist across updates in `UserConfigs/tailscale-hosts.json`
  - Tailscale toggle elevates with `pkexec` and sets operator for desktop use
  - Captures Tailscale web authentication URLs and opens default browser

- `ttt` recognized as a TUI editor in Quick Settings and User Defaults
  - `Kool_Quick_Settings.sh` adds `ttt` to `is_tui_editor()`
  - `RofiUserDefaults.sh` lists `ttt` in the `Text Editor` candidates
  - Issue: [#169](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/169)

- Quickshell weather applet and Waybar `custom/qs-weather` module
  - `quickshell/weather` displays conditions, hourly and 7-day forecast
  - Sized at 40% of screen width, centered with Wallust color palette
  - Interactive settings panel with Celsius, Fahrenheit and dual C/F display
  - Auto-location via IP and forward geocoding search for cities or coordinates
  - Multi-location side-by-side tabs with single auto-location enforcement
  - `scripts/QsWeather.sh` provides Waybar status, caching and Quickshell IPC
  - Open-Meteo primary API with automatic wttr.in fallback
  - Waybar configs swap `custom/weather2` for `custom/qs-weather`
  - All 52 bundled Waybar styles include `#custom-qs-weather` styling
  - `copy.sh` syncs `quickshell/weather` during installs and upgrades
  - `test-qs-weather.sh` covers status, unit modes, search and multi-location

- `SUPER ALT SHIFT + O` cycles the Hyprland 0.57 blur variants
  - `ChangeBlur.sh --variant-next` steps through the eleven variants
  - `--variant <name>` picks one directly, alone it reports the current one
  - Like the strength cycle it changes the session, not the config file
  - It refuses to write on a build without `decoration:blur:variant`
- `patches/92-blur-variant-block.sh` gives old installs the 0.57 blocks
  - `UserConfigs` is preserved, so the shipped blocks never arrived there
  - It appends a gated blur-variant block and the wobble table
  - A file that already configures either one is left alone
- Blur variants can be chosen from `UserConfigs/user_decorations.lua`
  - Hyprland 0.57 added `decoration:blur:variant` and a table per variant
  - The names and each table's defaults sit in a comment next to the setting
  - `kawase` is set, so the look is unchanged until another name is picked
  - The block is written only when `hl.get_config` answers for the option
  - 0.56 has no such option, and writing it is a config error on every reload
  - `decoration:wobble` is gated by the same test, for the same reason

- A search bar floats under the wallpaper carousel's deck
  - Wider than a card, so a long file name stays readable
  - Typing filters the deck in place and it re-centres on the current one
  - The arrows and `Home`/`End` move the caret, so the deck steps with `Tab`
  - The wheel and a click still step it; `Enter` applies the centred card
  - `Escape` clears the filter first, a second press closes the deck
  - It writes the same `wallpapers.query` the IPC filter already used
  - So `QsWallpaper.sh open --query TEXT` opens the bar already filled
  - `Q` no longer closes the deck: it is a printable key, so it filters
  - `test-qs-wallpaper.sh` covers the bar and the filter

- A Quickshell wallpaper carousel on `SUPER W`
  - A frameless deck of portrait previews, tallest in the middle
  - The cards fan over the wallpaper; nothing is drawn behind them
  - `←` `→` or the wheel step, `Enter` applies, `Esc` or empty space closes
  - It opens centred on the wallpaper that is on screen
  - `QsWallpaper.sh open --query TEXT` opens it already filtered
  - Quick Settings has a `Wallpaper Carousel` entry for the same deck
  - Symlinked wallpapers and a capitalised `Wallpapers/` folder both work
  - Adapted from the ML4W `WallpaperApp` carousel, GPL-3.0
  - It reads this project's Wallust palette, not ML4W's `qs.CustomTheme`
  - `QsWallpaper.sh` lists and applies through the existing wallpaper scripts
  - `SUPER W` still opens the rofi menu where Quickshell is not installed
  - Videos, GIFs and the effects stay with `WallpaperSelect.sh`
  - `test-qs-wallpaper.sh` covers the listing, the apply and both menus

- Tailscale, Docker and Podman tabs in the Quickshell network widget
  - A tab exists only when the tool is installed or one of its links is present
  - `LINK` and `FEATURE` records come from `ip -o link`, so no daemon is needed
  - `tailscale0` reads its state from IFF_UP; its operstate reports `unknown`
  - Tailscale: up/down switch, `TS-STATE`, exit node picker and peers
  - Peers are `TSPEER` records with IP, OS, online state and this-device mark
  - Exit nodes are `TS-EXIT`; "Suggest" runs `tailscale exit-node suggest`
  - The prose output is matched against known exit node names and IPs
  - Docker and Podman: bridge links with addresses, then the containers
  - `BOX`/`BOXSTAT` give name, status, runtime, CPU and memory
  - Clicking a container stops it, or starts it when stopped ones are shown
  - A "Stopped" switch lists them; running containers is the default
  - New: `quickshell/network-widget/VirtualNetTab.qml`
  - New subcommands: `container docker|podman start|stop|restart NAME`,
    `tailscale up|down|exit-node NAME|none` and `tailscale suggest`
  - Exit node suggestions need `jq`; their section stays hidden without it
- `docs/KoolDots-UserGuide.md` and spanish translation `docs/KoolDots-UserGuide.es.md`
- Quickshell keybind panel: a searchable frame of key caps, grouped by function
  - Lists what the compositor has bound, not what the config text says
  - Reads the same live index `SUPER SHIFT K` hands to rofi
  - One 3D key cap per key in the chord, drawn rather than shipped as images
  - Modifier caps are tinted with the palette accent
  - Sorted into categories, with a header and a count per category
  - Two binds to a row in one scrollable page; frame up to 1426x989
  - Type to filter on the chord or the description
  - `↑`/`↓` move the selection, `Enter` copies the chord
  - `Esc` or a click outside dismisses it
  - `SUPER SHIFT K` opens it, the keybind the rofi menu had
  - Where quickshell is missing that keybind opens the rofi menu instead
  - So the Ubuntu 24.04 based installs keep the menu they always had
  - `QsKeybinds.sh which` prints which of the two would open
  - Colours follow wallust; the layer rule blurs the card only
  - New: `quickshell/keybinds/` and `QsKeybinds.sh`
- Quickshell network / Bluetooth widget for waybar
  - Ethernet, Wi-Fi and Bluetooth tabs, with address, gateway, DNS and MAC
  - Waybar `custom/qs-network` icon on every bundled bar layout
  - Each bundled style carries a matching `#custom-qs-network` rule
  - Colours follow wallust, so the panel tracks the current wallpaper
- Waybar's dots update check can now download and run the upgrade
  - Right-click `custom/dot_update`, or pick `Upgrade now` in its window
  - It clones the installer for your OS and `Hyprland-Dots` into a temp dir
  - Both land in a random `kooldots-upgrade-*` directory under `$HOME`
  - It runs the installer's `install-scripts/update-deps.sh` first
  - Then `copy.sh --tty --express-upgrade` for the dots
  - A terminal opens for both, since they use `sudo` and ask questions
  - It asks before removing the temp dir, and keeps it when a step fails
  - It reminds you to update the OS first, and links the Debian Hyprland guide
  - Linux Mint and Zorin OS are supported as Ubuntu 24.04 based
  - Ubuntu 26.10 is not supported and uses the 26.04 branch, with a warning
  - On NixOS and Gentoo only the dots are updated, after a `[Y/n]` prompt
    - Neither has an installer to clone or an `update-deps.sh` to run
    - The window offers `Upgrade Dots only` and links `Packages Required`
    - Install the packages the dots need yourself before upgrading
  - An unrecognised distro still gets the check-only message
  - `KooLsDotsUpgrade.sh --dry-run` prints the plan and changes nothing
- `WaybarStartup.sh` records why it started, or why it did not
  - Every early exit was silent, so a missing bar had no explanation
  - A lock timeout, an already-running bar and a failed launch looked alike
  - It now logs the environment, the resolved config and the branch taken
  - `WAYBAR_STARTUP_LOG` defaults to `$XDG_RUNTIME_DIR/waybar-startup.log`
  - It logs whether a bar actually appeared, not just that one was launched
  - Waybar's own stderr now goes to `$XDG_RUNTIME_DIR/waybar.log`
  - It was sent to `/dev/null`, so a config or CSS error left no trace
  - `WAYBAR_LOG` still overrides that destination
- Window wobble can be toggled from `SUPER SHIFT X` or quick settings
  - Hyprland 0.57 added `decoration:wobble`, and it ships disabled
  - `scripts/ToggleWobble.sh` flips it and reloads
  - The toggle is persistent: it rewrites `UserConfigs/user_decorations.lua`
  - The wobble table there also holds the physics, so one place to tune
  - `ToggleWobble.sh` refuses to write below Hyprland 0.57
  - Older compositors get a notification naming the version required
  - `Kool_Quick_Settings.sh` lists it under `[[ Toggle Options ]]`
  - `system_keybinds.lua` binds `SUPER SHIFT X`
  - `ToggleWobble.sh --status` prints `On`/`Off`/`Unsupported`
- The wallpaper palette can come from `butterpal` instead of `wallust`
  - `butterpal --json` emits a pywal colorscheme, which `wallust cs` reads
  - So wallust still renders every template and the two swap cleanly
  - `WallustConfig.sh` holds the source resolution and the scheme path
  - `WallustSwww.sh` and `copy.sh` both use it
  - Named themes (`wallust theme`) stay wallust's, which has no equivalent
  - Falls back to `wallust run` when butterpal produces no scheme
  - butterpal reads PNG, JPEG, BMP and GIF; WebP and video take that fallback
  - `KOOLDOTS_PALETTE_SOURCE` or `state/hypr/palette_source` picks the source
  - Without either, wallust, which is the default
  - butterpal is opt-in: it is not installed by default
  - Quick Settings lists `Choose Palette Source` under `[[ Misc ]]`
  - It marks the current source and regenerates on a change
  - Picking Butterpal with butterpal missing notifies and changes nothing
  - The state file would otherwise claim a source that cannot run
  - `ButterpalWallust.sh --source butterpal` refuses the same way
  - `ButterpalWallust.sh` renders on demand and takes `--dry-run`
- `butterpal` is installed from a bundled asset
  - `copy.sh` unpacks `assets/butterpal.gz` to `/usr/local/bin`
  - Only when it is not already installed, and never on NixOS
  - The check looks at `PATH`, then `/usr/bin` and `/usr/local/bin`
  - An install can run under `sudo` with a `PATH` holding neither
  - The asset is dynamically linked, so it cannot run on NixOS
  - A flake is expected to provide it there instead
  - butterpal stays optional: the palette source still defaults to wallust
- Quickshell network & bluetooth panel for Waybar
  - Horizontal tabs for Ethernet, Wi-Fi and Bluetooth, one screen each
  - `custom/qs-network` shows the active link, left click opens the panel
  - Right click keeps the old `nmtui` behaviour
  - Ethernet and Wi-Fi tabs show address, gateway, DNS and MAC
  - Wi-Fi tab lists networks, click one to connect, the active one to drop
  - Locked networks ask for the password inline
  - Bluetooth tab groups connected devices and shows their battery
  - Panel follows wallust: background, accent and text from the palette
  - Both `colors-waybar.css` and `qml_color.json` are watched for changes
  - New: `quickshell/network-widget/` and `QsNetworkPanel.sh`
  - Enabled on the `TOP-Default` and `TOP-Default-Laptop` bars
- `config/hypr/scripts/KeybindProbe.sh` and `docs/HOWTO-Keyboard-Mappings.md`
  - A bind is written against a keysym, and the Fn row legends often lie
  - A keysym nothing emits registers a bind that is listed and never fires
  - The script asks the compositor instead of the key legend
  - Its probe is loaded with `hyprctl eval` and claims a net of candidate keysyms
  - Each one logs the keysym Hyprland actually received
  - Every chord it claims is unbound first, so a keypress only logs
  - The probe lives in the running compositor and `hyprctl reload` discards it
  - Needs a Hyprland 0.57+ session: no root, no `wev`, no packages
  - `--check-deps` prints what is missing and how to install it
  - The HOWTO covers why guessing fails, which file to edit and the bind form
- `docs/Plan-Adding-SilentSDDM.md`, a design doc for a SilentSDDM integration
  - Design only: `copy.sh` and the config do not implement it yet
- The user guide documents the network / Bluetooth panel
  - Section 8 covers the tabs, the click behaviour and the two degraded cases
  - `docs/KoolDots-UserGuide.es.md` carries the same section

## Updated:

- `SUPER + ALT + C` opens the Quickshell calculator — `system_keybinds.lua`, `QsCalculator.sh`
- Calculator has larger text and 3D frame and buttons — `quickshell/calculator/`
  - The card widths grew to 430-580 px, buttons grew to 64x50, and display, header and label fonts are larger so text no longer clips
  - The theme switch is wider and its labels are larger, so `Catppuccin` fits
  - The card, theme switch, close button, display fields and buttons use gradients, light top bevels and dark bottom edges
  - Buttons move down 2 px when pressed
  - The card no longer clips its children
  - The calculator bind ran `qalculate-gtk` directly
  - It now runs `$HOME/.config/hypr/scripts/QsCalculator.sh toggle`, which opens or hides the Quickshell calculator applet in `~/.config/quickshell/calculator`
  - `docs/Keybinds.md` names the new command
  - The `qalculate` window rule stays in place for anyone who still launches Qalculate! by hand
- Trimmed `fastfetch` logos to one per distro with just distro name
- Quickshell wallpaper app - increased hight and width
- The minimum supported Hyprland is now 0.56
  - `copy.sh` used 0.55 as the floor for the Lua config
  - 0.56 is the oldest build the dots are kept working on
  - The Debian/Ubuntu warning and the surrounding comments say 0.56
  - `MIN_LUA_HYPRLAND_VERSION` is `0.56`, so 0.55 gets the too-low warning
  - Hyprlang (`.conf`) is no longer supported, and every message says so
  - An existing `.conf` config is migrated to LUA (`.lua`) on upgrade
  - The old files are archived under `LegacyConfigs/`, not loaded

- The wallpaper carousel previews are 15% larger
  - Card height was a fixed `0.36` of the monitor height
  - The size is now `cardHeightFraction` and `cardAspect` in `Carousel.qml`
  - Width follows from the height and the portrait ratio, so both grew
  - `test-qs-wallpaper.sh` still pins the portrait shape

- `custom/qs-network` follows a link change in about a second
  - The module ran `QsNetworkPanel.sh status` every 10s
  - A cable pulled, or a NetworkManager state change, sat unnoticed in the bar
  - `interval` is 1 now; the script takes tens of milliseconds per run
  - It stays polling, not an event subscription: Waybar has no push API for `exec`
  - The README states the rate and the cost

- Quickshell applets unified on dynamic Wallust theme resolution
  - Portable `MaterialThemeLoader` installed across applets
  - `overview` and `qs-hyprview` update dynamically on wallpaper change
  - Legacy M3 aliases preserved for compatibility with existing widgets

- `SUPER SHIFT B` opens the Rainbow Borders mode menu
  - It ran `RainbowBorders-low-cpu.sh --run-once`, one fixed gradient
  - The menu was two levels into Quick Settings, so it was rarely reached
  - `Kool_Quick_Settings.sh --rainbow-borders` opens that submenu directly
  - Disable, Wallust Color, Original Rainbow, Gradient Flow, Low CPU Rainbow
  - It calls the same menu function, so the mode marker is shared
  - Both entry points show the same current mode and apply the same way
- `Wallust Color` and `Gradient Flow` animate, like `Low CPU Rainbow`
  - `RainbowBorders.bak.sh` wrote one frame and exited
  - `gradient_flow` advanced its glow only at the end of a run
  - Every run was a fresh process, so the glow stayed at stop 0
  - Half the border was the one base colour, which read as solid
  - `Wallust Color` picked each of its ten stops independently at random
  - The scrambled order averaged out to a mid-tone on a thin border
  - The script is a loop now; `--once` still writes a single frame
  - `Wallust Color` slides a ten-colour window along the palette
  - `Gradient Flow` moves the glow one stop per frame
  - `Original Rainbow` rotates the gradient angle
  - Both loops hold a PID lock, so each start stops the other
  - `RainbowBordersStartup.sh` and Quick Settings stop it on a mode change
- `hl.meta.lua` refreshed to the stub Hyprland 0.57.0 ships
  - It is generated upstream by `meta/generateLuaStubs.py`
  - The installed copy is `/usr/share/hypr/stubs/hl.meta.lua`
  - The vendored copy was 1252 lines; the shipped stub is 2015
  - Editors flagged `decoration.wobble.*`, which the dots already set
  - New `HL.ConfigOpt` tree types `hl.config({ ... })` as well
  - Refresh with `cp` from that path, then add the trailing newline
- `colors-ghostty.conf` no longer claims it is always included
  - It said the file "is included by `~/.config/ghostty/config` when present"
  - Both shipped configs ship that line commented, with a theme active
  - So the file was written on every wallpaper change and read by nothing
  - That is why the Ghostty reload signal went unnoticed for so long
  - The header now names the `config-file` line that turns the include on
- The wallpaper accent is the palette's `color12`, for both sources
  - `color12` is the accent the borders, menus and bar read
  - wallust already puts its accent in that slot
  - butterpal keeps `color12` ANSI blue and puts its accent in `cursor`
  - `WallustConfig.sh` moves that accent into `color12` before rendering
  - So the templates stay on `{{color12}}` and serve both sources
  - An earlier attempt pointed the templates at `{{cursor}}` instead
  - wallust's cursor is a warm tone, so a blue wallpaper came out pink
  - Rofi's selection is no longer rebuilt from `color12`/`color13`
  - Under butterpal, terminal slot 12 is the accent, as wallust did before
- Ghostty's wallpaper colours need a Ghostty reload, not a signal
  - `WallustSwww.sh` sends `SIGUSR2`, which Ghostty receives and acts on
  - On 1.4.0 that reload does not repaint a surface that is already open
  - Writing the palette into the main config fails the same way
  - So the colours appear only after Ghostty's own reload or a restart
  - The signal stays: it is right for builds that do apply it
- The Ghostty palette lives under `UserConfigs` now
  - It was written to `~/.config/ghostty/wallust.conf`
  - Kitty's palette has always been in `UserConfigs/kitty-themes/`
  - So it moves to `UserConfigs/ghostty-themes/01-Wallust.conf`
  - That directory is protected, so another tool cannot overwrite it
  - `patches/22-ghostty-wallust-target.sh` moves it on an upgrade
  - The patch rewrites the include in both configs, keeping its state
  - It is idempotent and skips a fresh install
- The two shipped Ghostty configs no longer disagree
  - `config/ghostty/config` shipped `font-family = "Iosevkeley Mono"`
  - `UserConfigs/ghostty.conf` shipped `JetBrainsMono Nerd Font Mono`
  - The runtime template carried a name `21-ghostty-font.sh` exists to fix
  - Which font was in effect depended on what ran last
  - They are identical now, and a test keeps them that way
- The additional wallpaper download reports progress instead of looking hung
  - `git clone` sent both streams to the log, and git draws no meter off a tty
  - `copy.sh` passes `--progress` and tees the output, so the meter is visible
  - A pipeline reports `tee`'s status, so git's is read from `PIPESTATUS`

## Removed:

- `SUPER + CTRL + SHIFT + R` modified Rofi theme selector bind removed — `system_keybinds.lua`
  - Removed keybinding for `RofiThemeSelector-modified.sh` from `system_keybinds.lua`
  - Removed corresponding keybind documentation entry in `docs/Keybinds.md`

- ROG and ASUS software integration is removed — `system_keybinds.lua`, `window_rules.lua`
  - Removed ROG and ASUS keybindings (`xf86Launch1`, `xf86Launch3`, `xf86Launch4`) from `system_keybinds.lua`
  - Removed `tag-settings-rog-control` and `center-rog-control` window rules from `window_rules.lua`
  - Removed `enable_asusctl` startup injection helper from `scripts/lib_apps.sh` and `copy.sh`
  - Removed `asusctl` backlight handling in `BrightnessKbd.sh` in favor of standard `brightnessctl`
- AGS shell config, installer option and overview fallback removed — `config/ags/`, `copy.sh`, `OverviewToggle.sh`
  - Removed the `config/ags/` directory and the AGS copy block in `copy.sh`
  - Removed `enable_ags()` and its call in `scripts/lib_apps.sh`; `copy.sh` no longer writes `ags` to `user_startup.lua`
  - `Refresh.sh` and `RefreshNoWaybar.sh` no longer stop or start AGS
  - `OverviewToggle.sh` no longer falls back to AGS; it now reports when the Quickshell overview is unavailable
  - Removed the `SUPER + CTRL + A` AGS overview bind and its documentation
  - `test-user-startup-entries.sh` now tests `enable_asusctl()` only
- `hyprmod` integration, sync script and window rule removed
  - Superseded by the native Quickshell KoolDots Control Center
  - Removed `HyprModSync.sh`, `test-hyprmod-sync.sh`, and `hyprmod.toml`
  - Removed `hyprland-gui.lua` loading hooks and external sync workarounds
- Hard coded keybard `pc105` from `config/hypr/lua/settings.lua`
- Deprecated `dwindle.special_scale_factor` setting
  - `hyprctl deprecated-config` flags it on Hyprland 0.57
  - The special workspace is inset with a workspace rule instead
  - The rule is a system default in `lua/workspaces.lua`, so updates carry it
  - Override it with a rule in `UserConfigs/workspaces.lua`
  - `gaps_out` is absolute pixels, unlike the old `0.8` factor
  - Raise `gaps_out` on a display larger than 1080p
  - `special:scratchpad` needs no rule: the dropdown terminal is floating
- The gaps and border example in `user_settings.lua`
  - It showed `gaps_in`, `gaps_out` and `border_size` under `general`
  - `user_decorations.lua` loads later and sets all three
  - So the example never applied, and read as the place to edit them
  - The comment now points at `UserConfigs/user_decorations.lua`
- The `dots-tui` installer binaries
  - `dots-tui` and `dots-tui-ubuntu-2404` were a packed Python TUI, 18MB
  - Nothing in the dots called them, in config, scripts, keybinds or docs
  - It had fallen well behind the current config layout
  - A replacement install/upgrade TUI is planned
- `docs/LuaScriptsMigrationPlan.md`
  - The bash-to-Lua migration it tracked is finished
  - Its verification notes described steps that no longer exist

---

## v2.3.28.3

## Fixed:

- Per-window keyboard layout no longer resets unpredictably — `Tak0-Per-Window-Switch.sh`
  - `Tak0-Per-Window-Switch.sh` could start duplicate `--listener` processes
  - The `pgrep` check raced when two binds fired close together
  - The listener now takes an `flock` and exits if one already runs
  - Issue: [#168](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/168)

---

## v2.3.28.2

## Fixed:

- Clients that need an alpha buffer can start again, e.g. `kitty` on a VM — `lua/settings.lua`
  - `quirks:skip_non_kms_dmabuf_formats` now defaults to `false`
  - The old default advertised only the display's scanout formats
  - On `virtio-gpu` (VirGL) that left only `XRGB8888`
  - So no alpha `EGLConfig` existed for `kitty` to use
  - `kitty` failed with `EGL: No EGLConfigs returned`
  - GLFW asks for `EGL_ALPHA_SIZE 8`, which no offered config had
  - `lua/settings.lua` sets `skip_non_kms_dmabuf_formats = false`
  - Existing installs get it from the refreshed system config, no patch

## Updated:

- `hl.meta.lua` refreshed to the stub Hyprland 0.57.0 ships
  - It is generated upstream by `meta/generateLuaStubs.py`
  - The installed copy is `/usr/share/hypr/stubs/hl.meta.lua`
  - The vendored copy was 1252 lines; the shipped stub is 2015
  - Editors flagged `decoration.wobble.*`, which the dots already set
  - New `HL.ConfigOpt` tree types `hl.config({ ... })` as well

## Removed:

- Deprecated `dwindle.special_scale_factor` setting — `lua/workspaces.lua`, `UserConfigs/workspaces.lua`
  - `hyprctl deprecated-config` flags it on Hyprland 0.57
  - The special workspace is inset with a workspace rule instead
  - The rule is a system default in `lua/workspaces.lua`
  - Override it with a rule in `UserConfigs/workspaces.lua`
  - `gaps_out` is absolute pixels, unlike the old `0.8` factor
  - Raise `gaps_out` on a display larger than 1080p
  - `special:scratchpad` needs no rule: the dropdown terminal is floating

---

## v2.3.28.1

## Fixed:

- `unbind(...)` works on installs older than v2.3.26.2
  - v2.3.24 to v2.3.26.1 shipped a `user_keybinds.lua` with only `bind` in it
  - The helper exported `unbind` and `dispatch`, the template never pulled them
  - A call was `attempt to call a nil value`, which aborts the whole file
  - `user_overrides.lua` reports that as one `[WARN]`, so the key looked inert
  - A hand-written `pcall(hl.unbind, ...)` worked, bypassing the helper
  - So the helper read as having no `unbind` at all, which is what was reported
  - `copy.sh` only ADDS missing `UserConfigs` files, so v2.3.26.2 never arrived
  - `patches/90-user-keybinds-helper-locals.sh` adds the two missing lines
  - It adds them after the helper lines the file already has, and nothing else
  - Issue: [#164](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/164)

---

## v2.3.28

## Fixed:

- A `monitors.lua` refresh-rate edit survives `hyprctl reload`
  - `MonitorWatcher.sh` re-applied the recorded layout on `configreloaded`
  - The record still held the previous mode, so the edit was undone in ~2s
  - It now asks `DisplayProfile.sh config-newer` and stands down when edited
  - The check compares mtimes against the recorded layout
  - `UserConfigs/monitors.lua`, `lua/monitors.lua`, `user_laptops.lua` count
- `HDMI-A-1-HighRefreshRate` no longer drops to 1024x768
  - `mode = "highrr"` is the highest refresh rate at any resolution
  - A 1920x1080@75 panel also advertises 1024x768@75.03, which won
  - The profile now asks for `1920x1080@75` explicitly
  - `Monitor_Profiles/` is restored from backup, so an install needs a patch
  - `patches/85-monitor-profile-refresh-rate.sh` replaces it when unedited
- Disabled monitor broke `nwg-displays` parser
- Moved waybar `network#speed` network mgr `nmtui` to Modules
  - It was per bar and not consistent
  - Thanks Leonardo Araujo @leolca
- Legacy `hyprctl dispatch` calls no longer silently do nothing
  - Since Hyprland 0.55, `hyprctl dispatch` is a shorthand for `hl.dispatch(...)`
  - A dispatcher name plus arguments is parsed as Lua, so `workspace e+1` fails
  - `waybar/ModulesWorkspaces` scroll handlers use `hl.dsp.focus({ workspace = ... })`
  - All 7 modules carried the same dead pair, 14 handlers in total
  - `raw_dispatch_cmd` emitted `hyprctl dispatch <name>`, which could never run
  - It now warns once per name at config load and returns `hl.dsp.no_op()`
  - The two copies are `system_keybinds.lua` and `user_keybinds_helper.lua`
  - `Logout.sh` drops the `exit 1` / `exit 0` / `exit x` variants
  - `exit` takes no argument in either mode, so they could never succeed
  - `Logout.sh` spawns hyprshutdown through `hl.dsp.exec_cmd(...)`
- Editing `UserConfigs/*.lua` applies on save, with no `hyprctl reload`
  - Hyprland's built-in autoreload watches only the entrypoint `hyprland.lua`
  - Other files the config loads arrive through `dofile`, which it never sees
  - A saved `UserConfigs` file stayed inert until a manual reload
  - `scripts/LuaConfigWatch.sh` watches `lua`, `configs` and `UserConfigs` for `*.lua`
  - On a save it debounces, then touches `hyprland.lua`, the watched path
  - Saves of non-`.lua` files in those directories are ignored
  - One instance per user; it exits cleanly on `SIGTERM` and removes its pidfile
  - Falls back to `hyprctl reload` when `misc:disable_autoreload` is on
  - Falls back to 1s polling where `inotify-tools` is not installed
  - A syntax error in a saved file raises a notification
- Waybar no longer fails to start on boot or after screen lock
  - `startup.lua` chained `WallpaperDaemon.sh` and `WaybarStartup.sh` with `&&`
  - A wallpaper delay or failure blocked Waybar from ever launching
  - `WaybarStartup.sh` used `flock -n`, dropping concurrent restarts
  - `WallustSwww.sh` sent `SIGUSR2` while Waybar was still initializing
  - `startup.lua` now launches them as separate startup commands
  - `WaybarStartup.sh` uses bounded wait on its lock, preserving restarts
  - `WaybarStartup.sh` discovers and exports `HYPRLAND_INSTANCE_SIGNATURE`
  - `WallustSwww.sh` skips signalling while Waybar holds the startup lock
- Duplicate waybars when opening laptop lid
- Opening the lid turns the laptop panel back on
  - `user_laptops.lua` replayed the stored `monitors.lua` rule as it was
  - A rule that omits `disabled` does not switch an output back on
  - So the panel stayed dark and its workspaces stayed on the external screen
  - The branch now always sets `disabled = false`, keeping the stored mode
  - `patches/83-user-laptops-lid-open.sh` fixes existing installs
- The only screen stays on, at the origin, when nothing else is connected
  - The no-externals branch replayed the stored `monitors.lua` rule as it was
  - A rule that omits `disabled` does not switch an output back on
  - A rule from a monitor set that had more kept its old position
  - So the only screen could come back dark, or off the origin
  - The branch now forces `disabled = false` and `position = "0x0"`
  - A stored `transform` is carried over too, which the branch dropped
  - `patches/84-user-laptops-single-monitor.sh` fixes existing installs
- The animation chosen from the menu no longer resets to the defaults
  - `copy.sh` copies the repo's `UserConfigs` before the migration runs
  - The shipped comment-only `user_animations.lua` was already in place
  - The migration kept any existing `user_animations.lua`, placeholder and all
  - On a hyprlang install the choice lives in `UserAnimations.conf`
  - `migrate-hypr-to-lua.sh` converts it to `hl.curve`/`hl.animation` Lua
  - A preset the Animations menu wrote is still left untouched
- Rofi and wlogout selections no longer reset on an upgrade
  - `copy_phase2` replaces `hypr/` and `wlogout/` with the repo copies
  - The rofi `@theme` line and `wlogout/.current_theme` were never restored
  - `restore_hypr_assets` now carries the active rofi theme into `config.rasi`
  - `restore_wlogout_selection` re-applies the saved wlogout preset
  - `RofiWlogoutTheme.sh` reads `.current_theme` back into `CURRENT_PRESET`
- The restore helpers no longer look in the wrong backup directory
  - They declared `local BACKUP_DIR`, hiding the cached suffix
  - `get_backup_dirname` then generated a fresh timestamp per call
  - A run crossing a minute boundary restored from a path that never existed
- Monitors no longer default to the largest mode a panel advertises
  - `ds_generate` took the biggest available mode, not the one in use
  - A VM's `Virtual-1` was pinned to `5120x2440@50` on every boot
  - It now keeps the mode already on screen, the panel's own `preferred` choice
- A boot no longer overwrites `UserConfigs/monitors.lua`
  - `DisplayProfile.sh auto` rewrote the file on every login, not on an apply
  - Hand edits were replaced, and the shipped `Virtual-1` rule was overridden
  - Only an explicit apply or an nwg-displays drag writes it now
- The shipped wildcard monitor default is `preferred`, not `highres`
  - `lua/monitors.lua` chained `preferred`/`highrr`/`highres` for `output = ""`
  - The last matching rule wins, so every output was asked for `highres`
  - `Monitor_Profiles/default.lua` had the same chain
- Layout-aware focus binds no longer fork a script per keypress
  - `SUPER + j`/`k` and `SUPER + arrow` ran `LayoutKeybindDispatch.sh`
  - It spawned bash, 4-8 `hyprctl` and `jq` processes on every press
  - Ported to `lua/window_actions.lua` as `layout_cycle`/`layout_focus`
  - Tries the layout message first, falls back only if focus did not move
  - Scrolling uses `hl.dsp.layout("focus l/r")`, monocle `cyclenext`/`cycleprev`
  - Everything else uses `hl.dsp.focus` and `hl.dsp.window.cycle_next`
- `ALT + Tab` and user `cyclenext` binds now cycle in-process
  - `LuaCycleWindow.sh` spawned bash, 2 `hyprctl` and a `jq` program per press
  - Ported to `lua/window_actions.lua` as `cycle_window`, address-sorted order
  - `dispatch("cyclenext")` in user configs fell through to a dead legacy name
  - `lua/user_keybinds_helper.lua` now maps it to the in-process action
- Waybar no longer polls `hyprctl` on a timer
  - `custom/hypr_layout` ran `HyprLayoutModule.sh` every 2s
  - That reached `ChangeLayout.sh` and then `hyprctl -j activeworkspace | jq`
  - `custom/keyboard` ran `KeyboardLayout.sh status` every 1s
  - It makes four `hyprctl devices -j | jq` calls per run
  - About 4.5 `hyprctl` + 4.5 `jq` forks per second, for the whole session
  - Both now subscribe to the Hyprland event socket in `HyprEventWatch.sh`
  - They re-render only when the state they show actually changes
  - `HyprLayoutModule.sh` reads the layout over the socket, not `hyprctl`
- Gesture zoom no longer freezes the compositor
  - The 3-finger swipe ran `io.popen("hyprctl ...")` on the compositor thread
  - `io.popen` waits for the child, so the session stalled for the round trip
  - It also wrote through `hyprctl keyword`, the legacy hyprlang form
  - Now one in-process `hl.get_config` / `hl.config` pair, clamped to 1.0-16.0
- Laptop monitor layout no longer shells out from the compositor
  - `user_laptops.lua` used `io.popen` for the lid-state fallback
  - `connected_drm_connectors()` ran one `io.popen("ls ...")` per DRM card
  - Lid state now reads fixed sysfs paths, connectors use plain file reads
- Layout label refresh now goes through the Hyprland socket
  - Waybar only re-execs a custom module while the script is not running
  - Both status modules loop, so `signal: 8` never fired
  - The label went stale until the next workspace switch
  - `ChangeLayout.sh` and the layout menu now emit `custom>>kool:layout`
  - `hypr_emit_event` in `HyprIPC.sh` sends it; the listener re-renders on it
- `HyprLayoutModule.sh` had lost its `change_layout` path
  - `set_layout` called an empty variable, so the layout menu set nothing
- Night light icon updates on change instead of a 3s poll
  - `custom/nightlight` re-ran bash + pgrep every 3s for a manual label
  - `Hyprsunset.sh` pushes RTMIN+9 on change and reads its state without `cat`
  - The module keeps a 60s interval for hyprsunset exiting outside the script
- Existing installs never received the layout-refresh throttle
  - `copy.sh` protects `UserConfigs`, so shipped copies kept the old code
  - `patches/70-user-laptops-refresh-throttle.sh` inserts it in place
- Two Waybar bars no longer kill each other's status listeners
  - The guard was keyed by module name only, so a second bar replaced it
  - Waybar then reported `stopped unexpectedly` and re-ran it every 10s
  - It is now keyed by the parent bar; a listener exits when its bar does
- A shut laptop lid no longer switches off its only screen
  - `user_laptops.lua` disabled the internal panel whenever the lid closed
  - With no external monitor that left the session with no output at all
  - The panel now stays on unless another monitor can show the session
  - `patches/80-display-layouts.sh` applies the same fix to existing installs
- A killed `MonitorWatcher.sh` no longer strands its own lock
  - The event stream runs in a process-substitution subshell that outlives it
  - `9>&-` on the call inside `<(...)` left bash's saved copy of fd 9 open
  - So the subshell held the flock, and no watcher could start until socat ended
  - The subshell now closes fd 9 with `exec 9>&-` before it starts the stream
- Existing installs kept the old `Monitor_Profiles/README`
  - On upgrade it is restored from the backup, so the shipped copy never lands
  - `patches/81-monitor-profiles-readme.sh` appends the current notes instead
  - It appends rather than replaces, so a user's own notes there survive
- Waybar no longer goes missing after a restart
  - A bar that was just signalled can linger while it dumps core
  - `pgrep` kept matching it, so the relaunch thought a bar was already up
  - It skipped its own launch, so the session had no bar until the next try
  - `is_waybar_running` now ignores `Z` (exited) and `D` (dumping core)
  - A stop waits for the bar to leave, and a restart forces the launch
  - `LidSwitch.sh` asks the same question before signalling a bar
  - Issue: [#158](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/158)
    - Thanks again Angel Spano @jasueh for the info to find issue
- The keybind search menu was missing binds that were active
  - `KeyBinds.sh` regexed the keybind files with `keybinds_parser.py`
  - It printed the source text, so it could not see what the helpers derive
  - 12 were absent: 10 `SUPER SHIFT + number` variants, 2 lid switches
  - Media keys read as `xf86audiomute` rather than `XF86AudioMute`
  - The menu now lists the binds the compositor actually has
  - So it cannot under-report, and it follows an override or an unbind
- Waybar's `network#speed` module no longer ignores right-click
  - The `network` block set `on-click-right`, `network#speed` set none
  - Waybar looks up `config["network#speed"]`, not the parent module
  - The instance now runs `WaybarScripts.sh --nmtui`, as `network` does
  - Issue: [#161](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/161)

## Added:

- `END4-smooth.lua` animation preset
  - From current END4 dotfiles
  - https://github.com/end-4/dots-hyprland
  - Drops three `expressive*Spatial` curves nothing referenced
  - Adds `global` and `fade`, which upstream leaves unset
  - Affects `fadeSwitch`, `fadeShadow`, `fadeGlow`, `fadeDim`, `fadePopups*`
  - Those now take the preset's timing, not Hyprland's stock values
  - Retimed: `windowsIn`/`fadeIn` 4.9, `windowsOut`/`fadeOut` 2.9
  - `workspaces` 30, so the slide is visibly slower than upstream's 7
- `PR43` animation preset
  - https://github.com/43PR/dotfiles
- Indicator to mark current animation
- Indicator to mark the current Rainbow Borders mode
  - `Kool_Quick_Settings.sh` marks the mode in effect and pre-selects it
  - The marker is stripped before the choice is used as a mode
- Indicator to mark the current selection in the other pickers
  - `Kitty_themes.sh`, `Ghostty_themes.sh`, `RofiThemeSelector.sh`
  - `ChangeStarshipPrompt.sh` and `ZshChangeTheme.sh` had none at all
  - `ThemeChanger.sh` marked the theme but never pre-selected the row
  - `select-hyprview-layout.sh`, `MonitorProfiles.sh`, wlogout blur level
  - The marker is stripped again before a choice is read as a name or path
- `config/hypr/scripts/tests/test-migrate-animations.sh`
  - Covers carrying the animation from `UserAnimations.conf` into Lua
  - 11 checks, from a sandbox `XDG_CONFIG_HOME` with no session
- `config/hypr/scripts/tests/test-installer-selections.sh`
  - Covers the rofi `@theme` carry and the wlogout preset restore
  - 20 checks, from a sandbox `XDG_CONFIG_HOME` with no session
- `config/hypr/scripts/tests/test-rainbow-borders-menu.sh`
  - Covers the Rainbow Borders indicator and the marker strip
  - 11 checks, from a sandbox `XDG_CONFIG_HOME` with no session
- Marker tests for the four theme pickers
  - `tests/test-kitty-theme-menu.sh`, `tests/test-ghostty-theme-menu.sh`
  - `tests/test-starship-prompt-menu.sh`, `tests/test-zsh-theme-menu.sh`
  - Each asserts the marker never reaches a config, a link or `ZSH_THEME`
  - 20 checks, from a sandbox `XDG_CONFIG_HOME` with no session
- `patches/82-monitors-lua-reset.sh` recovers an upgraded install
  - Removes a `UserConfigs/monitors.lua` that an older version generated
  - Keeps a `monitors.lua.generated-backup-<date>` copy beside it
  - Saved layouts live in `display-layouts.json` and are untouched
  - Runs once, so a layout applied later is never removed
- Lua syntax validation in Quick Settings (`Kool_Quick_Settings.sh`)
  - Automatically validates edited `.lua` files with `luac -p` on editor close
  - Sends desktop notifications for syntax errors, successful check, or if `luac` is not installed
- `scripts/HyprIPC.sh` and `scripts/HyprEventWatch.sh`
  - Socket helpers, plus the event listener the two status modules use
- `patches/60-user-laptops-nonblocking.sh`
  - Removes the blocking `io.popen` calls from an installed `user_laptops.lua`
- `patches/70-user-laptops-refresh-throttle.sh`
  - Adds the layout-refresh throttle to an installed `user_laptops.lua`
- `waybar/configs/Matt-Legacy-config` and `waybar/style/Matt-bright-style.css`
  - A top bar layout built on the project module files via `include`
  - `custom/menu`, `custom/power` and `tray` come from those files
  - `custom/swaync`, `custom/hint`, `custom/keyboard` are icon/text pairs
  - Only the text half of a pair runs a script, so listeners cannot collide
  - The style inlines its gruvbox palette, so it ships as one file
- Multi-monitor display layouts
  - A layout belongs to a monitor set, keyed by device, not by port
  - `SUPER + ALT + D` opens the menu; `SUPER + ALT + W` applies layout `Work`
  - A layout you apply is written to `UserConfigs/monitors.lua`, which Lua loads
  - So a layout survives a reload, a restart and a lid event
  - Per layout: on/off, mode, scale, rotation, position, primary, Waybar bars
  - `nwg-displays` is bridged, and a run you start yourself is imported too
  - The watcher watches nwg's own `monitors.conf` and imports it when it changes
  - A run the menu did not start leaves no pause file, so it is found by name
  - Lid handling stays in `user_laptops.lua`, which reads the same file
  - 568 checks run from JSON fixtures with no monitors attached
- `Monitor Profiles` uses the same layout store
  - From Quick Settings (`SUPER + SHIFT + E`), lists this set's layouts
  - `Monitor_Profiles/*.lua` is offered as a one-way import into the store
- `patches/80-display-layouts.sh` activates the feature on existing installs
  - `copy.sh` only adds missing `UserConfigs` files, so the edits never landed
  - It starts `MonitorWatcher.sh` and adds the two display keybinds
- `config/hypr/scripts/tests/test-lua-syntax.sh`
  - Parses every `.lua` file under the config with `luac -p`
  - One syntax error anywhere takes the whole config load down with it
  - The `UserConfigs` files load through a `pcall`, so that failure is silent
  - It also catches a stray copy of a broken file left in the config tree
  - Reports and passes where `luac` is not installed
- `Monitor_Profiles/Work.lua`, a shipped profile to copy or edit
  - One `preferred` / `auto` / `1` rule per output, matched by port
  - Covers `eDP-1`, `DP-1`..`DP-3`, `HDMI-A-1` and `HDMI-A-2`
  - Apply it from Choose Monitor Profiles, then `SUPER + ALT + W` applies it
  - `preferred` rather than `highres`: the panel's own choice, always usable
- `waybar/configs/TOP-Garuda`, `waybar/style/Garuda.css`, `waybar/launcher.png`
  - A Nord top bar ported from a Garuda Linux Waybar
  - `modules-left` opens with `custom/menu`, the rofi app menu
  - Workspace indicators are numbers (`hyprland/workspaces#numbers`)
  - `modules-right` ends with `custom/power`, the wlogout menu
  - `custom/power` is the project module, pulled in through `include`
  - `custom/menu` is mirrored locally to draw the launcher image
  - It keeps the same rofi action; only `format` differs
  - `launcher.png` sits at the waybar root, where `url()` resolves
  - The style inlines its Nord palette, so it ships as one file

## Updated:

- `docs/HOWTO-Upgrade-Dotfiles.md` says what an upgrade keeps
  - The rofi theme, the wlogout preset and the saved display layouts
  - The `.es.md` translation is kept in sync
- Do not add `require("monitors")` to your Hyprland config
  - `nwg-displays` 0.4.3+ writes a Lua sibling at `~/.config/hypr/monitors.lua`
  - This config never loads that path, so the sibling stays inert on purpose
  - Adding the `require` makes it live and it competes with `monitors.lua`
  - Its own README suggests the line for Hyprland 0.55+; ignore it here
- The display-layout docs no longer say a direct `nwg-displays` run is lost
  - `README-display-layouts.md` and the operational guide cover it instead
- Removed KB default "pc105" from `user_settings.lua`
- `docs/HOWTO-Change-Keybindgs.md` now covers `dispatch(...)` resolution
  - Documents the in-process helper mapping and the native `hl.dsp.*` form
  - Corrects the `["repeat"]` and `dispatch("pin")` examples
  - Notes that `LayoutKeybindDispatch.sh` and `LuaCycleWindow.sh` are gone
  - The `.es.md` translation is kept in sync

## Removed:

- The dead lid close/open paths in `scripts/LidSwitch.sh`
  - Nothing called them: `user_laptops.lua` binds the lid switch itself
  - Close switched the panel off with no external monitor to show the session
  - Open replayed a rule without `disabled = false`, so the panel stayed off
  - `lua/laptop-lid.lua`, the sample that bound them, is now a pointer only
- `scripts/LayoutKeybindDispatch.sh` and `scripts/LuaCycleWindow.sh`
  - Both are replaced by in-process actions in `lua/window_actions.lua`
  - `docs/Keybinds.md` names the in-process actions instead of the scripts
- `scripts/keybinds_parser.py`
  - 528 lines of regex that read the keybind files as text
  - `lua/keybind_index.lua` records every `hl.bind()` in the Lua VM instead
  - `KeyBinds.sh` asks that module to re-render the list before every run
  - No `python3`, no file parsing, and no list left behind by a live change

---

## v2.3.27.7

## Fixed:

- Hyprview layout menu was almost twice as wide as it needed to be
  - Width override added in `select-hyprview-layout.sh`
- `configs/system_keybinds.lua` was out of sync with the `lua/` template
- `cursor:no_hardware_cursors` now defaults to 2 (auto) in `lua/settings.lua`
  - NVIDIA and hybrid systems set 1, VMs set 1 in `lib_detect.sh`
- Keybinds that used legacy dispatcher names silently did nothing
  - Since 0.55 the old hyprlang dispatcher names are not Lua globals, so `hyprctl dispatch resizeactive -50 0` evaluates to `hl.dispatch(resizeactive -50 0)` and errors, while the `hl.dsp.exec_raw("resizeactive -50 0")` path spawned a process named `resizeactive`, which does not exist - both were silent failures
  - Affected `SUPER SHIFT + arrow` (resize), `SUPER ALT + arrow` (swap), `SUPER CTRL + F9..F12` (move workspace to monitor), `ALT + Tab` (bring to top), `SUPER CTRL + J/L/H` (group move) and `SUPER + M` (`splitratio`)
  - Resize and swap now bind native dispatcher objects directly (`hl.dsp.window.resize({ ..., relative = true })` and `hl.dsp.window.swap({ direction })`), the rest get explicit `hl.dsp.*` handlers, and `raw_dispatch_cmd` falls back to `hyprctl dispatch` instead of `hl.dsp.exec_raw` in both `configs/system_keybinds.lua` and `lua/user_keybinds_helper.lua`
- Hold-to-repeat keybinds never repeated
  - The Lua bind option is `repeating`; `["repeat"] = true` is silently ignored, so volume, brightness and the resize binds fired once however long the key was held
- Quick Settings could open a keybind file that Hyprland never loads
  - `resolve_system_keybinds_file()` in `Kool_Quick_Settings.sh` preferred `lua/keybinds.lua`, an orphaned template that `hyprland.lua` does not load, so "Edit System Default Keybinds" edited a file with no effect; `KeyBinds.sh` also passed it to `keybinds_parser.py` first
  - Both now resolve `configs/system_keybinds.lua` first, with `UserConfigs/system_keybinds.lua` and then the old template as last-resort fallbacks

## Added:

- `AGENTS.md` project rules for AI agents
- `config/hypr/lua/window_actions.lua` - in-process replacements for the `float.all.samesize.lua` and `ScrollCycleColumnWidth.sh` helper scripts, with no `hyprctl` calls and no JSON parsing
- `docs/LuaScriptsMigrationPlan.md` - the bash-to-Lua migration plan, verified API notes, work queue and agent handoff completion log

## Removed:

- Dead keybind helper scripts and the orphaned keybind template
  - `scripts/ResizeActive.sh`, `scripts/LuaMoveWindowDirectional.sh`, `scripts/LuaFocusWorkspaceRelative.sh`, `scripts/LuaMoveWindowWorkspaceRelative.sh` and `scripts/LuaFullscreenMaximized.sh` had no live callers
  - `scripts/LuaSwapWindow.sh` (bash + 2 `hyprctl` + a 25-line `jq` overlap test) is replaced by `hl.dsp.window.swap`, which is already a no-op when there is no window in that direction
  - `scripts/float.all.samesize.lua` shelled out to `hyprctl` four times and carried a hand-rolled JSON decoder; it is now `lua/window_actions.lua` running inside Hyprland's Lua VM
  - `scripts/LuaAutoReload.sh` is redundant: Hyprland reloads the Lua config automatically when a file is saved
  - `lua/keybinds.lua` and `lua/keybind_helpers.lua` were never loaded by `hyprland.lua`; they duplicated `configs/system_keybinds.lua` and carried the same legacy-dispatcher bug

## Update:

- To make easier to find I updated descriptions for:
  - waybar restart `SUPER ALT R`
  - Hyprview `SUPER CTRL TAB`

---

## v2.3.27.6

## Fixed:

- `cursor:no_hardware_cursors` was never enabled, even on NVIDIA-only systems
  - `scripts/lib_detect.sh` classifies GPUs from `lspci -k` output, and the AMD vendor match was `amd|advanced micro devices|ati`; the bare `ati` alternative matched the "ati" inside "compatible", and lspci describes every VGA device as "VGA compatible controller"
  - So `has_amd` was 1 on any machine with a VGA device, the "Hybrid GPU detected" branch always won, and `no_hardware_cursors` was forced to 0 - it was never set to 1, so NVIDIA users never got the software-cursor workaround
  - The vendor matches are now word-bounded (`\bintel\b`, `\b(amd|ati)\b|advanced micro devices`), so NVIDIA-only systems take the `no_hardware_cursors = 1` branch while genuine Intel/AMD + NVIDIA hybrids still get 0
- Virtual machines lost the `no_hardware_cursors = 1` tweak
  - `detect_vm_adjust()` only uncommented `WLR_RENDERER_ALLOW_SOFTWARE`; the Hyprlang version also forced `no_hardware_cursors` to 1 for VMs, and that step was dropped when the `.conf` targets were pruned
  - Virtual GPUs (virtio, VMware, VirtualBox) mis-render hardware cursors, so the VM branch now sets `no_hardware_cursors = 1` like the NVIDIA path
  - It runs after `detect_nvidia_adjust`, so a VM with a passed-through NVIDIA GPU ends up enabled as well

---

## v2.3.27.5

## Fixed:

- The Rainbow Borders mode was lost on logout
  - The mode is stored in `~/.config/hypr/UserScripts/rainbow-borders.mode`, but nothing applied it at login, and `RainbowBorders.sh` is a one-shot
  - `scripts/WallustSwww.sh` is the last writer of `general:col.active_border` on every wallpaper/theme change, so it replaced the rainbow border with the Wallust palette and the choice survived only until the next wallpaper change
  - Added `config/hypr/scripts/RainbowBordersStartup.sh`, which reads the mode file and applies the matching script: `rainbow` / `wallust_random` / `gradient_flow` -> one-shot `RainbowBorders.sh`, `low_cpu` -> animated `RainbowBorders-low-cpu.sh` (stopping any previous instance first), `disabled` -> leaves the Wallust border alone
  - It resolves a usable `WAYLAND_DISPLAY` / `HYPRLAND_INSTANCE_SIGNATURE` before calling `hyprctl` and detaches with `setsid`, so it works both from the login hook and from the wallpaper pass
  - `WallustSwww.sh` calls it immediately after its own border write, `Refresh.sh` and `RefreshNoWaybar.sh` delegate to it instead of their own inline Rainbow Borders blocks, and `startup.lua` calls it once for a login where no wallpaper resolves
  - One implementation, so the callers cannot drift apart; with no mode file a present `RainbowBorders.sh` still enables rainbow borders, matching the Quick Settings detection
- Startup commands could run before the session was usable
  - `exec_once` waited only for the Wayland socket and for a Hyprland socket file to exist, but the socket appears before Hyprland has finished coming up, so clients could initialise against a compositor with no outputs yet
  - The readiness gate now also waits for `hyprctl -j monitors` to report at least one output (bounded), replacing the ad-hoc `sleep N` that startup commands needed to work around this
  - Commands are now spawned through `hl.exec_cmd` - the same path the native `exec-once` used - instead of `os.execute`, so GUI clients, tray applets and D-Bus services get the session environment, a clean signal mask and their own session; `&` / `disown` are no longer needed, and the wrapper no longer relies on a login shell (`sh -lc` -> `sh -c`)
  - The per-session marker check uses `test -e`, not `[ -e ... ]`: `hl.exec_cmd` hands the command to Hyprland's exec path, which glob-expands the string, and an unquoted `[` is a character-class glob - so `[ -e <marker> ]` never evaluated as a test and every entry was silently skipped (no marker, no log, no command)
    - Symptom: adding an entry to `UserConfigs/user_startup.lua` appeared to do nothing, and none of the system startup entries (`nm-applet`, `quickshell`, `hypridle`, clipboard watcher, ...) came up either
  - `lua/startup.lua` no longer keeps its own copy of `exec_once`; both startup lists call the shared `lua/user_startup_helper.lua`, so the system and user lists cannot drift apart again
- A terminal autostarted from `UserConfigs/user_startup.lua` could be hidden on the special workspace at login
  - `scripts/Dropterminal.sh --startup kitty` spawns its dropdown and then polls for the window to adopt; when no `kitty-dropterm` window had mapped yet it fell back to "whichever window appeared since launch" - an address set-difference with no class filter
  - At login that fallback ran while the user's own `kitty` entry was starting, so it adopted the plain kitty window, recorded it as the dropdown terminal and moved it to `special:scratchpad`, which looked exactly like the entry never ran
  - The fallback now only accepts a window whose class (or initial class) matches the terminal that was launched - `kitty-dropterm` for kitty, the binary name for anything else - so the plain `kitty` window is left where it opened

## Updated:

- `docs/HOWTO-Add-Apps-To-user_startup.lua` (English and Spanish): documents the readiness gate, the `hl.exec_cmd` spawn path, that `&` / `disown` are unnecessary, and that Rainbow Borders is a Quick Settings mode rather than a startup entry

---

## v2.3.27.4

## Fixed:

- `copy.sh` aborted an express/upgrade run when it was started with a shell other than bash
  - Symptom: `adjust_qt_quick_controls_style:27: no matches found: /usr/lib/*-linux-gnu/qt*/qml`, after which the script exited before copying anything
  - Root cause: `copy.sh` is bash-only (`BASH_SOURCE`, `shopt`, `[[ ]]`, arrays), but it can be launched as `zsh copy.sh --express-upgrade` (or `sh copy.sh` where `sh` is zsh), and zsh treats an unmatched glob as a fatal error (`nomatch`); the Qt QML probes in `adjust_qt_quick_controls_style()` only match on systems that ship those paths
  - `copy.sh` now re-execs itself under bash whenever `BASH_VERSION` is unset, and exits with a clear message if bash is not on `PATH`
  - The Qt QML probes in `scripts/lib_detect.sh` now expand to nothing when they match no path (`null_glob` under zsh, `nullglob` under bash, restored afterwards), so the optional directories are skipped instead of ending the run
  - `config/hypr/scripts/Polkit.sh` carried the same unmatched-glob loop in its Kvantum fallback and was given the same treatment

## Added:

- Bluetooth icon for Blueman windows in the Waybar workspaces module
  - `config/hypr/waybar/ModulesWorkspaces` now maps `blueman-manager` and `blueman-applet` to the Bluetooth icon; both previously fell through to `window-rewrite-default`
  - The `blueman-manager` pattern is `[Bb]lueman-manager` so `blueman-manager` and `Blueman-manager` window classes both match, following the file's convention for other GTK apps such as `[Pp]avucontrol` and `[Ss]potify`

## Removed:

- Dead Hyprlang compatibility code left over from the Lua migration
  - `config/hypr/lua/user_overrides.lua` no longer scans `UserConfigs/*.conf` (`WindowRules.conf`, `LayerRules.conf`) for active rules just to print a "not loaded in Lua mode" warning, and the now-unused `has_active_hyprlang_content()` helper went with it
  - The legacy `UserConfigs/UserKeybinds.conf` importer - which replayed `bind`/`unbind` lines through `hyprctl keyword` when `user_keybinds.lua` was missing - is gone from both `config/hypr/lua/user_overrides.lua` and the shim that `scripts/migrate-hypr-to-lua.sh` generates

---

## v2.3.27.3

## Fixed:

- Pruned the leftover Hyprlang `.conf` plumbing that no longer had a file to act on
  - `WallpaperSelect.sh` dropped `modify_startup_config()`, which rewrote `UserConfigs/Startup_Apps.conf`; live wallpapers are configured in `lua/startup.lua`, where the `mpvpaper` entry is documented
  - `lib_detect.sh` now writes only the Lua targets for the NVIDIA/VM tweaks (`lua/env.lua`, `lua/settings.lua`); the `configs/ENVariables.conf`, `configs/SystemSettings.conf` and `hypr/monitors.conf` seds were dead, and the `Virtual-1` rule they uncommented already ships enabled in `lua/monitors.lua`
  - `lib_prompts.sh` writes the keyboard layout to `UserConfigs/user_settings.lua` and `lua/settings.lua` only; the `UserSettings.conf` and `SystemSettings.conf` steps were no-ops
  - Removed `scripts/fix-systemsettings-lua.sh`, an uncalled one-shot that regenerated `configs/system_settings.lua` from the removed `SystemSettings.conf` (its output is byte-identical to the shipped file)
  - Refreshed stale comments in `TouchPad.sh`, `WallpaperCmd.sh`, `update_WindowRules.sh` and `keybinds_parser.py` that still pointed at removed `.conf` files
- Waybar's terminal / file-manager / btop / nvtop / nmtui clicks did nothing
  - `WaybarScripts.sh` still required `UserConfigs/01-UserDefaults.conf`, which was removed with the other Hyprlang files, so it exited 1 with "Configuration file not found!" and every Waybar action calling it was dead
  - It now resolves `term` and `files` the way the rest of the repo does: `UserConfigs/user_defaults.lua` override, then `lua/user_defaults.lua`, then `$TERMINAL` / `$FILE_MANAGER`
  - `--term` (and the `btop` / `nvtop` / `nmtui` payloads) delegates to `LaunchTerminal.sh`, and `--files` to `LaunchFileManager.sh`, so both get the existing installed-terminal / file-manager fallback chains
  - Also dropped the dead `01-UserDefaults.conf` branch from `apply_editor_selection_to_userconfigs()` in `scripts/lib_apps.sh`; the editor default is written to `user_defaults.lua` only

---

## v2.3.27.2

## Fixed:

- Suspend was delayed by ~30s on every suspend, caused by `hypridle`
  - `systemd-logind` logged `Delay lock is active (UID 1000/... PID .../hypridle) but inhibitor timeout is reached`, so logind waited out the whole `InhibitDelayMaxSec` (30s on Ubuntu, 5s upstream) before suspending
  - Root cause: hypridle releases its logind sleep "delay" inhibitor only once `before_sleep_cmd` returns, and `before_sleep_cmd = loginctl lock-session` blocks when the session lock is never acknowledged (a stale `hyprlock` instance had been running for 42 hours)
  - `before_sleep_cmd` now runs the lock in the background so the inhibitor is released immediately; `patches/25-hypridle-suspend-delay.sh` migrates existing installs and leaves a custom command untouched
  - Duplicate `hypridle` daemons were also possible: each instance registers its own sleep delay inhibitor, so two doubled the suspend path's inhibitor handling
  - `startup.lua` now calls `HypridleStartup.sh`, which starts hypridle once (preferring the systemd user unit) and terminates any stray duplicate daemon, keeping the unit-owned instance
  - `patches/25-hypridle-suspend-delay.sh` installs that helper and runs it once, so an already-running session is de-duplicated without a re-login

---

## v2.3.27.1

## Fixed:

- swaync path wasn't corrected on updates
  - Added patch to copy.sh to fix on updates
- Waybar kept the old wallpaper's colors after a wallpaper change
  - Root cause: Waybar only re-reads its stylesheet when it is reloaded, and `WallustSwww.sh` never signalled it - the script rewrote `colors-waybar.css` and applied the Hyprland borders in-process, so borders followed the wallpaper while the bar stayed on the previous palette
  - Most visible on the automatic wallpaper rotation (`WallpaperAutoChange.sh` -> `RefreshNoWaybar.sh`, which deliberately does not touch Waybar) and on `WallpaperEffects.sh` / `WallpaperDaemon.sh`, which ran no refresh at all
  - `WallustSwww.sh` now reloads a running bar once the palette is written (`waybar-msg cmd reload`, falling back to `SIGUSR2`); a missing bar is still left to `WaybarStartup.sh`, and the reload is a signal, not a restart
- Stale Wallust imports in installed Waybar styles could survive updates
  - `copy.sh` refreshes `~/.config/hypr/waybar` (with a stale-path auto-repair), but the menu's update action only pulls the repo and runs patches
  - Added `patches/40-waybar-wallust-import.sh`, which repairs legacy/doubly-nested Wallust `@import` paths in the installed Waybar styles - the same class of breakage swaync had
- Explicit per-output monitor rules were overridden at login and on hotplug
  - `UserConfigs/user_laptops.lua` applied a synthetic "preferred" fallback to every display that was not listed in `UserConfigs/monitors.lua`, and that pass runs last on `hyprland.start` / `monitor.added` / `monitor.removed`, so it silently replaced explicit rules such as `Virtual-1 = 1920x1080@60`
  - `user_laptops.lua` now resolves the user overrides first and falls back to explicit per-output rules from `hypr/lua/monitors.lua`; the system file's wildcards are left to Hyprland's own fallback chain
  - Added `patches/50-monitor-layout-override.sh`, which applies the same change to installed copies (`copy.sh` protects existing `UserConfigs` files) and leaves the file untouched if it does not match the expected layout

## Updated:

- Docs for the Waybar -> `~/.config/hypr/waybar` move and its fallout
  - `docs/HOWTO-Migrate-Waybar-To-Hypr.md` (+ Spanish): correct `@import` depth per file, automatic and manual migration, and why the bar needs a reload to pick up new colors
  - `docs/Patching-UserConfigs.md` now documents that patches may target any user-owned config file, not just `hypr/UserConfigs` / `hypr/UserScripts`

---

## v2.3.27

## Fixed:

- `ghostty` config error at startup
  - Also fixed missing themes
  - Add change to blur setting to patches/
  - Root cause: the shipped default `theme = "Catppuccin Mocha"` is resolved against `~/.config/ghostty/themes` and `share/ghostty/themes`; distros that ship Ghostty without its built-in theme collection (Gentoo, some minimal/Flatpak builds) install neither, so the theme could never resolve
  - Bundled `Catppuccin Mocha` under `config/ghostty/themes/` and install bundled themes into `~/.config/ghostty/themes` on `copy.sh` (user themes are never overwritten)
  - Added `GhosttyThemeGuard.sh`: validates the active theme and falls back to the wallpaper (wallust) colors, or plain defaults, when it cannot resolve, then signals Ghostty to reload. Runs at login from `startup.lua` and is idempotent
  - `Ghostty_themes.sh` now only offers themes that actually resolve on the system
  - Replaced the deprecated `background-blur-radius` with `background-blur` in the shipped configs (Ghostty 1.3 renamed it; the previous intensity is preserved)
  - Set default Ghostty font to `JetBrainsMono Nerd Font Mono` with `Symbols Nerd Font Mono` fallback
  - `patches/20-ghostty-background-blur.sh` migrates existing installs in place, only when the old key is present
  - `patches/21-ghostty-font.sh` updates existing Ghostty configs to use JetBrainsMono Nerd Font Mono and migrates non-standard font references
- Duplicate waybars at startup (still reproducible on Ubuntu and Gentoo)
  - Root cause: a laptop login fires several `monitor.added`/`monitor.removed` events at once
  - Each event ran `LidSwitch.sh refresh`, which fell back to `Refresh.sh` when Waybar was not yet up
  - Those concurrent `Refresh.sh` runs each killed/relaunched Waybar with no shared lock, so both bars survived
  - `WaybarStartup.sh` now owns the Waybar lifecycle and serializes every start/restart on one lock, and gains a `--restart` mode plus a duplicate-instance cleanup
  - `Refresh.sh` delegates to `WaybarStartup.sh --restart` instead of its own unlocked kill+launch
  - `LidSwitch.sh refresh` now coalesces event bursts and only signals a running bar (`SIGUSR2`), starting it via the locked startup script when missing
  - `user_laptops.lua` throttles post-layout refreshes so a login burst collapses into one
- `LidSwitch.sh` used the legacy `hyprctl dispatch dpms on` form
  - The Lua parser rejects it, so DPMS never actually turned on during lid/refresh handling
  - Switched to the `hl.dsp.dpms` dispatcher
- Replaced `io.open` calls with LUA API
  - This prevents hyprland stall when code active
- Mouse zoom guesture causing hyprland to stall
  - Thank you Angel Spano `@jasueh`
- Quickshell `overview` mouse functions restored
  - Thank you to `@nettucui` for the code to fix it
- Wlogout menu too short to display all options
- Another cause of duplicate waybars
- NixOS installed wrong fastfetch config file
- Kitty background color was bright red
- Waybar service not restarting with `Refresh.sh`
- Hyprland-Dock wasn't reliably toggleing on/off
- Improved version detection in `copy.sh`
- Duplicate waybars at startup (still reproducible on Ubuntu and Gentoo)
  - Root cause: a laptop login fires several `monitor.added`/`monitor.removed` events at once
  - Each event ran `LidSwitch.sh refresh`, which fell back to `Refresh.sh` when Waybar was not yet up
  - Those concurrent `Refresh.sh` runs each killed/relaunched Waybar with no shared lock, so both bars survived
  - `WaybarStartup.sh` now owns the Waybar lifecycle and serializes every start/restart on one lock, and gains a `--restart` mode plus a duplicate-instance cleanup
  - `Refresh.sh` delegates to `WaybarStartup.sh --restart` instead of its own unlocked kill+launch
  - `LidSwitch.sh refresh` now coalesces event bursts and only signals a running bar (`SIGUSR2`), starting it via the locked startup script when missing
  - `user_laptops.lua` throttles post-layout refreshes so a login burst collapses into one
- `LidSwitch.sh` used the legacy `hyprctl dispatch dpms on` form
  - The Lua parser rejects it, so DPMS never actually turned on during lid/refresh handling
  - Switched to the `hl.dsp.dpms` dispatcher
- `find` process in `copy.sh` would consume disk and cpu
  - Process now finishes in 0.1ms
- Animations weren't actually changing
- Terminal variable `$term` not properly quoted causing failed starts
- Moved `kitty` config fully to `.config/hypr/UserConfigs`
- Potential issue with `lockscreen.sh` not logging out
  - If hypridle dies status is updated but no lock is enabled
  - Updating weather info is impromved as well
  - No longer killing/restarting hypridle using wayland inhibit instead
    - Keeps hypridle service active
  - Thanks to `Jitendra dara @jitendradara12` for finding this and proposing fix
- New wlogout themes weren't logging out correctly
- Fixed wlogout theme sending notifications at login
- Fixed Hyprsunset staying enabled after reboot and failing to toggle off
  - Switched toggle handling to use `hyprctl hyprsunset` IPC for seamless, flicker-free adjustments
  - Added robust termination helper with `SIGKILL` fallback to prevent stuck processes
  - Fixed Waybar status detection to respect the state file rather than forcing 'on' whenever the daemon is running
  - Added cleanup on startup to ensure lingering processes from previous sessions are reset when disabled
- `ALT + SHIFT` not working to change keyboard layout
  - Updated modifier normalization and keybinds to use canonical modifiers and keys
- Media Key `stop/pause/play` not working
  - Updated `system_keybinds.lua` to fix this
- Fixed black wallpaper on resume or lid open
  - Added post-layout refresh in `user_laptops.lua` and `LidSwitch.sh refresh`
- Fixed Waybar not displaying on external monitor on lid close/open ("space reserved but no bar")
  - Reloads Waybar via `SIGUSR2` after layout shifts to update layer surface coordinates and recreate bars
- Fixed monitor scale fallback in `user_laptops.lua`
  - Uses `default_fallback.scale` / `auto` instead of hardcoding scale 1 so HiDPI/4K laptop displays retain proper scaling
- Fixed `copy.sh` recreating deleted `Startup_Apps.conf`
  - Updated `scripts/lib_apps.sh` to target `user_startup.lua` for `asusctl`, `blueman`, and `ags`
  - Removed obsolete `Startup_Apps.conf` cursor edit from `scripts/lib_detect.sh`
  - Guarded `WallpaperSelect.sh` when `Startup_Apps.conf` is absent
  - Retired obsolete `ensure_keybinds_init` hook for dynamic Lua keybind workflow
- Fixed `awww` to actualy randomize transistions
- Huge delay and HL IPC stall when changing themes
  - Removed hyprlang code and replaced with LUA
- Huge delay and HL IPC stall when changing themes
  - Removed hyprlang code and replaced with LUA
  - Thank you Angel Spano @jasueh
- Custom scripts weren't preserved on updates
- WindowRules weren't being migrated
- Support for `nwg-look` to set theme / icons
  - REMOVED `DarkLight.sh` and `ApplyThemeMode.sh`
  - Working to greatly simplify theming
  - These two features have added many issues / complexities
- Global Theme now persistent
  - Option added to return to wallpaper theme
- Fixed default apps source order
  - User variables now properly sourced before keybinds
- Wallust directory moved to `~/.config/hypr/wallust`
- `swaync` restarted with `SIG1`
  - `swaync` doesn't have a handler for that
  - Added `systemd --user` service and in-place IPC reloads instead
  - Prevents race conditions and service crash loops
  - Thanks to @hyperion-ak for finding and fixing this
- Hardcoded `eDP-1` caused restore from sleep to fail and lose custom settings
- Hardcoded entries in backlight scripts
- TouchPad, keypad, slidepad detection
  - Thanks to @goldyfruit for the fixes
- `copy.sh` tries to update `~/.zprofile`
  - NixOS systems using Home Manager use RO hard links
  - Updated `copy.sh` to handle those and not exit with error
- Shell script lint cleanup — all `*.sh` now pass `shellcheck --severity=error`
- `Polkit.sh` used `local` outside a function
  - Bash rejected it, so the Kvantum QML fallback never ran
  - Now a plain assignment so `QT_STYLE_OVERRIDE=Fusion` is applied when needed
- `Polkit-Diag.sh` never reported override write errors
  - The redirect swallowed the command output, so `Details:` was always empty
- `RofiEmoji.sh` emoji list made the script unparseable
  - `bash -n`, shellcheck and shfmt all failed on it
  - List moved into a quoted here-doc; contents unchanged
- `RofiThemeSelector-modified.sh` re-split theme paths containing spaces
  - Theme flag is now passed as an array instead of a re-split string
- `KeyboardLayout.sh` exit message mixed `$@` inside a quoted string
- GIF previews in `HyprlockWallpaperSelect.sh` and `WallpaperSelect.sh`
  - `"$pic_path[0]"` is now `${pic_path}[0]` so the ImageMagick frame selector is unambiguous

## Updated:

- `copy.sh` properly syncs quickshell apps w/o overwritting user apps/widgets
- `copy.sh` express upgrade copies waybar files now
- Improved `Cliphistory.sh`
  - Fixed quoting issues
  - Improved error and image handling
- Rofi Emoji menu shows most recently used first
  - Thank you `@BenedettiLucca` for the PR
- `kitty.conf` added `remember_window_size no`
  - Kitty v0.49+ split window opens terminal w/o this setting
  - Thanks to `@卄乇尺ㄩ'ㄩ尺` for posting it
- HOWTO doc on changing icons and themes
  - Hard incorrect info on using env variables
- Added check if `wallpaper-bank` already installed and current
  - Thanks to JoshuaRVLS for the fix
- Express upgrade removed redundant questions
  - Text and Visual editors
  - Waybar 12/24hr setting
- Full upgrade removed redundnat questions
  - Restoring hyprlang based configs
- Removed hyprlang code from `hypr/scripts`
- Began removal of hyprlang based config files
- Kitty has a remote exploit current when `enable_remote_acces = yes`
  - It's now disabled by default
- Moved `$HOME/.config/waybar` to `$HOME/.config/hypr/waybar`
  - Updated scripts, and theming
  - `copy.sh` now has check for stale links and updates them
- Keyboard brightness improved across different HW
- TouchPad auto detection of HW
- Waybar backlight detection improved
- Laptop lid switch detection improved with multi-monitor detection
- Made global theme persistent
  - Menu option to disable and go back to theme by wallpaper
- `WindowRules.conf` isn't used in LUA mode
  - Updated file to point to the .lua file
  - Also added WindowRules.conf to the migration process properly
- Moved `~/.config/wallust` to `~/.config/hypr/wallust`
  - Phase 2 of moving out common config dirs for HL

## Added:

- A `UserConfig`, `UserScripts` patch system
  - Will allow important updates w/o overwritting user changes
- `submap` helper to make creating and managing submaps easier
  - Thank you `@Treinator` for the code
- `submap` active indicator in Waybar
  - Hidden when not in use
  - Shows name of the active submap
- Script `Fix-Fedora-45-overview.sh`
  - The QT libs require `quickshell-git` to resolve errors
    - `qs: symbol lookup error: qs: undefined symbol: _ZN23QUntypedPropertyBindingC1EP23QPropertyBindingPrivate, version Qt_6.11_PRIVATE_API`
- Wlogout theme - `hadi493` adapted from `hadi493/wlogout` repo
  - Fully acreditied in source files
- Wlogout theme from `hadi493` but icons from `LordWorm1996`
- `Hyprland - OEM Default animation`
  - A simple low overhead animation from the default LUA file
- `wlogout` themese
  - Thanks to `@Mr-Hasan-Hamid `
    - For the code and examples
    - There is a menu to select a theme `SUPER+CTRL+W`
- Manage User Defaults Menu
  - From Quick Settings menu
    - Set default:
      - Text editor
      - GUI editor
      - File manager (thunar, etc)
      - Default search engine for search keybind
        - Has list of commont search engines pulldown
        - Not all use same search format in URL
    - Validates apps are installed
- Docs:
  - Bindings
  - Window Rules
  - Adding Apps at startup
  - HowTo Install and Upgrade KoolDots
    - In English and Spanish

---

## v2.3.26.5

- Fixed:
  - Keyboard layout switcher ALT + SHIFT

---

## v2.3.26.4

- Fixed:
  - Missing or incorrect Keybinds
    - Kitty
    - Group/Ungroup
  - Broken keybinds
    - SUPER-R (Column presets scrolling layout)
    - SUPER-G (Group/Ungroup)
    - SUPER-ALT-Mouse Wheel (zoon)
- Added:
  - Docs for overriding GTK and Icon themes
    - In English and Spanish

---

## v2.3.26.3

## Fixed:

- Global Theme now persistent
  - Option added to return to wallpaper theme
- Fixed default apps source order
  - user variables now properly sourced
- Wallust directory move to `~/.config/hypr`
- `swaync` restarted with `SIG1`
  - `swaync` doesn't have a handler for that
  - Added `systemd --user` service instead
  - Also prevents potential race condition
  - Thanks to @hyperion-ak for finding and fixing this
- Hardcoded `eDP-1` caused restore from sleep to fail and lose custom settings
- Hardcoded entries in backlight scripts
- TouchPad, keypad, slidepad detection
  - Thanks to @goldyfruit for the fixes
- `copy.sh` tries to update `~/.zprofile`
  - NixOS systems using Home Manager use RO hard links
  - Updated `copy.sh` to handle those and not exit with error

## Updated:

- Keyboard brightness improved across different HW
- TouchPad auto detection of HW
- Waybar backlight detection improved
- Laptop lid switch detection improved with multi-monitor detection
- Made global theme persistent
  - Menu option to disable and go back to theme by wallpaper
- `WindowRules.conf` isn't used in LUA mode
  - Updated file to point to the .lua file
  - Also added WindowRules.conf to the migraiton process properly
- Moved `~/.config/wallust` to `!/.config/hypr/wallust`
  - Phase 2 of moving out common config dirs for HL

---

## v2.3.26.2

## Fixed:

- DropDownterminal warping you to another workspace
- Changes to `user_keybinds.lua` not loading
- `system_keybinds.lua` wasn't copied on updates
- `togglesplit` in LUA mode
- swaync: missing semicolons in style.css
  - Thx to @hyperion-ak for fix
- Waybar `ModulesCustom` rofi menu called default rofi menu
- Some `.lua` files not copied on updates
- `SUPER+CTRL L/R/U/D` Updated to using existing API
- Added preservation code for `UserConfigs`
  - Fixed migration code was another path to overwrite user files
- Improved handling of RO symlinks in NixOS
- Hypridle updated for LUA commands
- Thanks to @goldyfruit
  - He found four issues and filed them, including how to fix
    - `LuaAutoReload` did not stop when it receives SIGTERM on the polling path.
    - `MonitorProfile` overwrote `monitors.lua`
    - Changes to workspace layouts wasn't persistent
    - Animation selected not loading in LUA config
    - Also some animation files had invalid settings
- KB layout settings not set in `user_settings.lua`
  - Added: Prompts for KB variant and model

## Updated:

- Improved weather units control.
  - Now has system wide variable
  - The Toggle Waybar Units now reads current value
  - Change value restarts systemd environment variable

## Added:

- More defensive code for migration to lua
- More examples in `.config/hypr/UserConfigs/user_keybinds.lua`
  - Showing how to add or rebind keybinds

---

## v2.3.26.1

## Fixed:

- Added preservation code for `UserConfigs`
  - Fixed migration code was another path to overwrite user files
- `copy.sh` was overwritting `UserConfigs/monitor.lua`
- On upgrade waybar config/style got reset (fix 2)
  -Eliminated possible race condition in `awww-daemon`
- Thanks to: @hyperion-ak for the fixes
- Removed dead code from `initial-boot.sh`
  - Thanks to @silesai
- LCD keyboard brightness controls
- Gestures fix 2
  - `copy.sh` was overwritting gesture changes
- Race condition in `awww-daemon` caused it to crash
  - Changed `break 2` to just `break`
  - Fix is applied with `copy.sh` on updates
- Some users reported only light mode
  - Fixed `LightDark.sh` script
- Improved handling of user started apps
- `startup.lua` wasn't calling `LuaAutoReload.sh`
- Fixed user defaults
  - Setting `nautilus` as file manager still called Thunar
- Couldn't exit specialworkspace
- Waybar config getting changed on each boot
- Gestures in LUA workflow
- Fixed Quick settings not opening system keybinds file

## Added:

- Added keybinds to increase/decrease brightness
  - `CTRL+ALT+`` the `-/+` keys
- `.luarc.json` file to the LUA subdirs
  - Some editors will report `undefined global hl`

## Updated:

- Re-added laptop keybinds for brightness

---

## v2.3.26

## Added:

- `docs/HOWTO-Upgrade-Dotfiles.md`
- Spanish translation: `docs/HOWTO-Upgrade-Dotfiles.es.md`
- `nwg-dock-hyprland` that themes with wallpaper
- LUA script `float.all.samesizze.lua`script
  - `SUPER + CTRL + SPACE` to activate
  - sets the sizes based on number of windows and resolution
  - Note: Only works in LUA worklow, not Hyprlang
- Documented `fastfetch` `config.json` on how to add graphical logo
- `ToggleOpactiy.sh`

- Selecting `zsh` now updates `.zprofile`

  ```sh
    if [ -f /etc/profile ]; then
       source /etc/profile
    fi
  ```

  - This should help resolve flatpak apps not showing in rofi menu
  - Thanks to `@jfabernathy` for finding it

- `docs/Keybinds.md` a layout of all the default keybinds
- Option for event drive disable of eDP-1 on lid close
- `kitty.conf` and `ghostty/config` are now saved to `UserConfigs` directory
  - If file is gone or can't be read it will fall back to defaults
- `qs-hyprview` an alternative to quickshell `overview`
  - `CTRL-TAB` to activate
  - Has search filter
  - Optional layouts available
    - Edit system keybinds to change the layout
  - Added blur and dimming to layerrules for `qs-hyprview`
  - Sample values for LUA `user_startup.lua` file
- `select-hyprview-layout.sh`
  - Runs rofi menu to select `qs-hyprview` layout
  - Stores value in `.config/hypr/UserConfigs/hyprview-layout.conf`
    - This prevents overwrite on updates

## Fixed:

- On upgrade waybar config/style got reset (fix 2)
- Eliminated possible race condition in `awww-daemon`
  - Thanks to: @hyperion-ak for the fixes
- Removed dead code from `initial-boot.sh`
  - Thanks to @silesai
- Returning from `game mode` didn't restore user decoration values
- `remove master` in `master layout` generate LUA runtime error
- `cava` and `waybar` cava colors weren't syncing with wallpaper
- Logout on powermenu hanging at black screen
- Improved `RofiBeats.sh`, `RofiCalc`, `RainbowBorders-low-cpu`
  - More compatible with LUA and improved hardening
- `OMZ`themes changed. `copy.sh` checks and downloads them
- `copy.sh` didn't replace LUA system files when already in LUA workflow
- Duplicate waybars on Debian Forky+
- `Float-all-windows.sh` in LUA mode no toggles float/tiled
- Typo in change starship prompt menu
- Extra `read` in `build-awww.sh`
- `Toggle-Active-Windown-Audio.sh`
  - Updated to work in LUA workflow
- `Tak0-Per-Window-Switch.sh` for LUA workflow
- `ToggleOpactiy.sh` in LUA workflow
  - Added more levels to opacity
  - Added desktop notficiations
- `ChangeBlue.sh` in LUA workflow need `-r` flag
  - Added levels blur `Disbled, Low, Medium, High, Ultra`
  - LUA workflow the existing bindings didn't work
- Fixed 2nd issue in yazi
- ENV variables not set in LUA workflow
- Logout session not working in LUA workflow
- `togglesplit` in LUA workflow
- Waybar doesn't restart after Dark/Light theme in Debian
  - Thanks to @tomirgang for the fix
- Not all waybar clocks togggled from 12hr/24hr correctly
  - Thanks to @tomirgang for the fix
- `hyprpolkitagent` fails to start at login
  - Patched `Polkit.sh` to check for systemd service
  - It was trying to run the agent twice causing crash
- Fixed `ChangeBlur.sh` to be compatible with LUA workflow
- Waybar fix caused two waybars to start in Debian. Fixed the fix
- waybar startup delayed in Fedora when not using `hyprland-uwsm` session
  - Found several issues with Fedora b/c of `waybar.service` with Fedora
  - Redid the startup sequences
  - Added gated check for `ags` as that was causing errors when not installed
- Updated startup sequence, wallpaper, theme scripts to remove waybar startup delays
- Default LUA startup file updated to match Hyprlang changes made for waybar
- LUA migration script properly edits `~/.config/hypr/UserConfigs/monitors.lua`
- LUA migration script failed to translate disabled monitors to LUA format
  - I.e. for `eDP-1` laptop screens
- Fixed `Spring-Curves.lua`
  - Hyprland v0.56+ changed springs timing
- Fixed `RainbowBorders` script to work with LUA config
- Fixed lua migrate script to force uppercase `SHIFT`
  - LUA API doesn't allow `shift`
- Duplicate keybinds
- `copy.sh` was ovewritting sddm background and wallpaper
  - Also removed prompt for `Hypridle` restore
- Background image in rofi didn't get updated in LUA workflow
- Some animation bezier values out-of-range
  - Fixed both hyprlang and lua config files

## Updated:

- Added bottom margin to `nwg-dock-hyprland`
- `nwg-displays` removed add `Edit monitor config` in quick settings
- Yazi config to support new APIs in current version
  - Backed up old `main.lua` file for older versions of yazi
- Layout menu has current bindings for each layout
- Shortened `waybar` startup time
- `copy.sh`
  - Defaults to LUA on Fresh Install
  - Upgrades and express upgrade now migrate Hyprlang to LUA
  - It will also convert UserConfigs/\*.conf to LUA
- Moved `qs-hyprview` to `alt - tab`
  - Won't conflict with `alt - tab` used in applications
- `copy.sh` to not overwrite all configs on update
  - rofi menu, kitty/ghostty theme, waybar, wallpaper, etc.
  - Also remove restore options for kitty /ghostty
    - Those config files are in UserConfigs now
- Quick Settings menu into submenus and quick links
- Added script to toggle `qs-hyprview`
  - It checks that it's running and if not restarts it
- Quickshell config files now compatible with all debian versions
- QuickShell config files were blocked on Trixie
  - Trixie now supports quickshell, removed block
- QuickShell overview to current version
  - One issue fixed is moving apps between workspaces
  - `overview` has not been updated in this project for a long time

## Changed:

## v2.3.25

## Fixed

- Pane selection bindings fail in lua configuration
- duplicate bindings for terminal
- Created wrapper script for `thunar`
  - Wasn't always starting in Debian lua config
- keybindings in scrolling layout
- `copy.sh` not copying all lua files
- `WallpaperEffects.sh` in lua config it changed theme not just wallpaper
- system keybinds in LUA config
- handling of SUPER-Q close active in LUA config
- keybinds handingling in LUA config
- wallpaper effects it would not restore original wallpaper
- wallpaper selector it was resetting waybar style sheet
- Layout code refactor:
  - Layouts are now per monitor/workspace
  - When you set a layout mode, i.e. scrolling
  - It will udpate the `~/.config/hypr/workspaces.conf` file
  - Therefore it will be persistent on next login
  - The current layout is shown in upper left corner
  - This fixes issue with setting `workspaces.conf` manually
    - When you selected a layout from menu the bindings didn't match
    - Also previously the layout was globally applied
      - Thanks to `@aki` for finding and reporting this issue
- WIP: Fixing icon spacing issues in Waybar
- Waybar would start then be restarted at login
  - Changed start order, `ThemeMode.sh` runs before waybar start
  - This restores users dark/light theme choice before waybar starts
- LUA: `QT_STYLE_OVERRIDE` in LUA was hard coded to `kvantum`
- LUA: Fixed `LuaAutoReload.sh` wasn't activating changes on save
- LUA: `lua_user_overides.lua` wasn't loading `system_keybinds.lua`
- `xdg-desktop-portal-hyprland` shows failed after CachyOS update
  - A regression bug in CachyOS is causing the issue
  - Screensharing doesn't work as a result
  - I created a script to create and override until they release the fix
    - In the `Hyprland-Dots` directory
      - Often located in `~/Arch-Hyprland=/Hyprland-Dots`
    - Run the script `config/hypr/scripts/Add-override-Hyprland-Portal.sh`
      - I will also be uploading the script to the Discord server
- NVIDIA Hybrid laptops have issues with cursors and GDM
  - Added more defensive code with fallbacks
- Dynamic wallpaper is now also per monitor

## Fixed:

- Disabled LayerRule for swaync
  - Caused execessive blurring of background
- WindowRule for `qcalculate-gtk`
  - Had same rule as `gnome-calculator` needed own sizing
- Hybrid NVIDIA cursor handoff improvements
  - Enables Xcursor fallbacks and optional setcursor refresh on hybrid laptops

## Added:

- Check for existing `KoolDots` installations
  - Distros are now shipping hyprland with LUA workflow
  - Previous `copy.sh` did not disable `~/.config/hypr/hyprland.lua`
  - After KoolDots installation it would not start, resulting in black screen
  - Now checks for this and backs up `.config/hypr` directory
- Rofi menu to select starship prompt
  - Requires that starship is already configured and running
  - The menu is in the Quick Settings Menu `SUPER SHIFT E`
- `config/rofi/config-layout.rasi` menu for Change Layout menu
- `.config/hypr/scripts/kooldots-add-ssh-agent.sh`
  - will create `systemd` user service to store ssh keys
- Sample `starship` config files
  - `copy.sh` now copies them to `.config/starship`
  - Will be adding menu later
- Migrated animation files from hyprlang to lua
- Launch scripts for `$term` and `$files`
  - Scripts check for presence or crashes
  - Has several fallbacks for each
    - kitty, ghostty, wezterm, alacritty, konsole, gnome-terminal
    - Thunar,dolphin,nautilus, $term -e yazi
- Added the additional LUA UserConfig files
  - `user_settings.lua`
  - `Window_rules.lua`
  - `layer_rules.lua`
  - `user_laptops.lua`
  - `user_env.lua`
  - `user_defaults.lua`
  - Etc..
- Migration to LUA script will migrate UserConfigs to LUA format
- Keybind `SUPER + ALT + F` to maximize window in `scrolling` layout
- Keybind `SUPER+R` to toggle column widths in `scrolling` layout
- Sample LUA workspace rules for setting layout per monitor/workspace
  ```lua
      hl.workspace_rule({ workspace = "1", monitor = "HDMI-A-1", layout = "scrolling" })
      hl.workspace_rule({ workspace = "1", monitor = "HDMI-A-1", layout = "dwindle" })
      hl.workspace_rule({ workspace = "1", monitor = "HDMI-A-1", layout = "master" })
      hl.workspace_rule({ workspace = "1", monitor = "HDMI-A-1", layout = "monocle" })
  ```
- Sample `hyprlang` (.conf) versions also
  ```ini
      workspace = 1, monitor:HDMI-A-1, layout:scrolling
      workspace = 1, monitor:HDMI-A-1, layout:dwindle
      workspace = 1, monitor:HDMI-A-1, layout:master
      workspace = 1, monitor:HDMI-A-1, layout:monocle
  ```
- Menu item in Quick settings, (SUPERSHIFT + E) to set Hyprlock background
- Dark / Light theme toggle is now persistant
  - At startup it checks and restores selection
  - `config/hypr/scripts/DarkLight.sh`
  - added persistent state file:` ${XDG_STATE_HOME:-$HOME/.local/state}/hypr/theme_mode`
  - keeps legacy sync with` ~/.cache/.theme_mode` for compatibility
  - defaults to Dark when no saved state exists
  - added flags:
  - `--apply-current`
  - `--mode Dark|Light`
  - `--no-notify`
  - `--preserve-wallpaper`
  - kept normal toggle behavior for manual use
  - `config/hypr/scripts/ApplyThemeMode.sh`
  - startup helper that runs:
  - `DarkLight.sh --apply-current --preserve-wallpaper --no-notify`
  - `config/hypr/configs/Startup_Apps.conf`
  - added startup call to re-apply saved mode:
  - `exec-once = sh -c 'sleep 4; sh $HOME/.config/hypr/scripts/ApplyThemeMode.sh'`
  - `config/hypr/lua/startup.lua`
  - added equivalent startup command for Lua startup flow

  ## Updated:
  - Moved `UserScripts/Wallpaper*.sh` and `ZshChangeTheme.sh` to `$scriptsdir`
    - They are system scripts not intended for user modification
  - Archived `UserScripts/Tak0-Autodispatch`
    - Not supported and no longer needed
  - Reset binding for fullscreen and maximize
    - `SUPER + F` is maximize
    - `SUPER + SHIFT + F` is fullscreen
    - Now works in all layouts
  - Enabled 12 min timer on turning off monitor
    - For a very long that's been disabled by default
    - The suspend option is still disabled
  - Changed `$HOME` to `${XDG_CONFIG_HOME:$HOME}`
    - Compliant with standard especially with `UWSM`

---

- `Hyprlock.conf` and `Hyprlock-1080.conf` were removed, re-added

## v2.3.24

## Fixed:

- `awww` default didn't work for wide screen monitors
  - Default is to `resize --crop`
  - Made wallpaper scripts monitor determinsitic
    - Just overriding default won't work for non ultrawide screens
    - Also add UserConfig override variabe to force default if needed
  - Thanks to **CateDesu** for finding issue & correct parameters
  - Found some corner cases and fixed them
- After LUA migration
  - Logout issues:
    - logout stopped working
    - Long delay 20s+ for logout when using SDDM
  - Duplicate keybinds
  - layout persistance code failed
- `cava` colors reloaded dynamically with wallpaper change
- Updated `initial-boot.sh` to set `prefer-dark `
  - This will set flatpak apps to dark
  - PortalHyprland now also has the ubuntu portal code
- Added script `scripts/DisableWaybarService.sh`
  - Some OS's / distros add a `waybar.service` to manage waybar
  - This breaks theming and waybar restarts
- `scripts/lib_copy.sh` wasn't preserving `UserConfigs` dir
- Bad import path in `.config/waybar/style/ML4W/glass.css` file
- Migration script didn't properly create the `system_settings.lua` file
- Logout is NixOS.
  - Added fallback if hyprshutdown not installed or fails
  - Fixed pathing issues where not all logout options used`Logout.sh`
- Removed sleep statments from startup to trim login time
- Network icon on waybar invisible
  - Changed the CSS files it's better but should revisit it
- NixOS waybar issues:
  - User waybar service enabled
    - `install.sh` checks for and disables on install
    - `Refresh.sh` now supports systemctl service as well
      - On NixOS waybar startup is wrapped `Refresh.sh` handles that also
- Parser for `UserConfigs` mistook border size 1 as as true/false value
- `UserConfigs/user_decorations.lua` was not being imported correctly
- My custom keybinds were included in defaults by mistake
  - Removed from both .lua and .conf files
- Theme by wallpaper and global theme
  - Neither were updating waybar nor border colors
  - Adjusted colors on style sheet `Wallust-Chrome-Fustion.css`
    - Current workspace showed as single color blob
- Migrate-hypr-to-lua to lua script
  - Wasn't properly handling variables list `$scriptDir`
- Sourcing of `UserConfig/user_keybinds.lua`
- Duplicate import of keybinds
  - was reading `lua/keybinds.lua` and `UserConfigs/configs`
  - Udpated `Kool_Quick_Settings.sh`
    - Only reads `configs` and `UserConfigs` dirs
- MonitorProfile for `eDP-1-disable.lua` incorrect
  - Changed to `disable = true`
- `copy.sh`
  - Didn't handle `hyprland.lua` properly
  - Re-copied `*.conf` files when LUA enabled
  - `monitors.lua` not copied to `UserConfigs` dir
  - `MonitorProfiles.sh` wasn't set up for LUA configuration
- `scrpts/migrate-hypr-to-lua.sh`
  - It didn't convert `monitors.conf` nor `workspaces.conf`
  - Impropved summary to show converted and what's left native
    - I.e. `hyprlock.conf` and `hypridle.conf` still use `.conf`
- `DropDownterminal`
  - Created `silent-mode` for startup
    - It now goes directly to specialworkspace
  - Adding lua support broke legacy hyprlang
  - Part Dos: Fixed the fix to work in lua workflow
  - Part Tres: `DropDownterminal.sh` exited on hide not persisted
- logout keybinding and logout from menu not working in LUA config
- logic issue in migration script
- Updated description for logout/exit keybinding
  - It only said `exit` if you search for `logout` nothing is returned
- Improved migration process to properly backup and move the .lua files
  - `/.config/hypr/lua` are the pristine source files
  - Migration script will convert the .conf files to .lua
    - Them move the system configs to `.config/hypr/configs`
    - Then move thhe user configs to `.config/hypr/UserConfigs`
    - Preserving user changes on subsquent updates
- `JavaManger.sh` field width cut off JDK version
- `Tak0-Autodispatch.sh`
  - Reworked code to support LUA config
- `Tak0-Per-Window-Switch.sh`
  - Had syntax error
  - Added support for both Hyprlang and LUA configs
- Incorrect XDGDATA dirs for flatpak
- `Gamemode.sh`
  - It supports both HYPRLANG and LUA configs
- `Float-all-windows.sh`
  - It works with HYPRLANG and LUA
- `MonitorProfiles.sh` script to work with LUA or HYPRLANG
  - Added additional profiles also
    - Virtual-1 1920x1080
    - Virtual-1 2560x1080
    - HDMI-A-1 High Refresh Rate
    - eDP-1 disable
- Legacy import of `UserKeybinds.conf`
- `Toggle-Active-Windown-Audio` script to work with LUA workflow
- `layerrules` made menus look terrible
- `OverviewToggle.sh` handling of quickshell vs. ags

## Updated:

- OpenSuse is not longer supported
- Updated lua defaults to disable hyprland wallpaper at start
- `ENVariables.conf` and `env.lua`
- migration script to make/keep proper Window Rule names
- LUA function to handle lid switch to enable/disable laptop display
- Thank you `@star` on `TheBlackDons` Discord Server
- keybind description for `hyprsunset` to include `hyprsunset`
  - Makes it easier to find in keybind search tool
- `ExternalBrightness.sh`
  - Taken from code modified by `@RAH-iĐ905`
  - Discovers montiors, and LUA compatible

## Added:

- System menu item to toggle 12/24hr waybar clock
  - Under Edit System Settings `SUPER + SHIFT + E`
  - Search for `waybar`
- `yazi` config to `copy.sh`
- Waybar widget for layouts
  - Shows current layout
    - `D` for `dwindle`
    - `S` for `scrolling`
    - `M` for `Monocole` (Capital M)
    - `m` for `master` (lowercase m in a circle)
  - Click on icon brings up menu to select layout
- Created helper lua modules for `UserConfigs` lua files
  - `user_keybinds_helper.lua`
  - `user_startup_helper.lua`
  - `user_window_rules.lua`
  - `user_layer_rules.lua`
  - `user_decorations.lua`
    - The removes the basic setup user lua files
    - The generated `user_keybinds.lua` now only has the bindings config
    - Removing all the setup code, functions, makes editing easier
    - Also any updates to the user keybind code is done outside of `UserConfigs`
      - `UserConfigs` dir is preserved on updates
- `SUPERCTRL + G` for ghostty theme selector
- Kitty theme selector to `Kool_Quick_Settings` to match entry for ghostty
- `.luarc.jsonc` and `hl.meta.lua` (Thank you @Tony,btw) for the latter
- This will get rid of `function not defined` errors in Editor LSP's that support LUA
- And provide fuction info as well with properly configured editors
- support for `$VISUAL` editor
- Setting the env variable to your GUI editor will override `$EDITOR`
- You can use `neovide`, `code/codium`. `geany`, `emacs` etc
- Providing a richer environment, and faster.
- Created a `keybind_helpers.lua` file
  - Moved all the helper functions which should need to be edited
  - This cleans up the `keybinds.lua` file to be more user friendly, easier editing
- Edited `keybinds.lua` to make it easier to understand and edit
  - Added a clear “User-editable bindings” header block.
  - Grouped bindings with section labels:
  - Application launchers and utility scripts
  - Window/session controls
  - Layout and tiling controls
  - Audio/media/hardware keys
  - Screenshot bindings
  - Window resize/move/swap/grouping
  - Workspace navigation/assignment
  - Mouse drag/resize bindings
- `Javamanger.sh`
  - Manage Java runtime instances
  - 1st pass, only tested for Arch
    - Added code for other distros, needs testing
- helper script `logout.sh` to call `hyprshutdown`
  - Added pkill `waybar`, `awww-daemon`, and `swww-daemon` before `hyprshutdown`
- menu option for `LayerRules` in Quick settings menu

## Removed:

- "-config-v3.conf" files for
  - `WindowRules.conf/lua`
  - `LayerRules.conf/lua`
    - They are no longer needed
- Hard-coded rofi terminal overrides in theme configs
  - `themes/KooL_dwm.rasi`
  - `dwm-config-horiz.rasi`
  - `dwm-config-vert.rasi`
- Thanks to [@TeaJhay](https://github.com/TeaJhay) for finding this

## Misc:

- Started planning changes to Wallust code to support v4.0
- `wallust v4.0.0` isn't backward compatible
- There seem to be more options but the color palletes are worse IMO
- Suggest current users ping wallust to v3.5.2

## Lua migration related:

- Improved move/resize and window swapping using native calls
  - Thanks to `TheAhumMaitra`
    - His LUA code is better than mine
    - I will probably be "borrowing" more ;)
    - https://github.com/TheAhumMaitra/Aurora
    - https://github.com/TheAhumMaitra
- Moved layer rules to own file `LayerRules.conf`
  - Added additional rules from `TheAhumMaitra`
  - Updated LUA config accordingly
- Began Migration process to LUA
  - Created `scripts/migrate-hypr-to-lua.sh`
  - Script converts `configs` and `UserConfigs` to LUA
  - Backs them up in local directories
  - Allows a revert option to restore hyprlang config files
- Making `Kool_Quick_Settings.sh` script LUA/HYPRLANG aware
- Broke out the `hypr/configs` and `hypr/UserConfig` LUA files
- Added project header to all .LUA files
- Migration script will add that to the converted .conf files as well
- Updated keybinds parser to support LUA
- Fixed resize by keybind, SUPERSHIFT= + Arrow keys
- Then modified that script to support mouse resize
  - SUPER + Left Mouse to move
  - SUPER + Right Mouse to resize

## v2.3.23

- Changed `whiptail` GUI to dark colors
  - Some terminals rendered incorrectly made menu unreadable
- Added more icons to `ModulesWorkpaces`
- Removed the following from hyprland settings:
  - `vfr` -- Been enabled by default
  - `psuedotile` -- In `dwindle` layout
  - As of Hyprland v0.55 they will generate confiuration errors
- `OverviewToggle.sh` wasn't checking properly for quickshell service
  - Found by `@TeaJhay`
  - Changed script to look for `qs` not `quickshell`
- Minimum Hyprland version is now v0.54.x
  - The addtion of scrolling and monocle require 0.54 or greater
  - Updated warning banner when you run `copy.sh`
- Added check for `kde-polkit`
  - With KDE installed users reported escalation fails
  - `kde-polkit` is crashing preventng privledge escalation
- Added `.config/hyprland/scripts/Polkit-Diag.sh`
  - This runs a series of Read Only commands to triage polkit issues
- Fixed syntax errors in a few waybar CSS files
  - What should have been `<TAB> color`
  - Was `\tcode` Caused by bad search and replace
  - It caused waybar to crash
- Updated `Keyhints.sh`
  - Was missing `scrolling` and `monocle` layouts
- Fixed display order for layout change binding
  - It showed `master` after `dwindle`
  - Correct order is `dwindle`, `scrolling`. `monocle`, `master`
- Added doc on how get `ventoy` GUI to run properly
  - Seems to be a known bug
  - `https://github.com/ventoy/Ventoy/issues/3570`
- Fixed issue with long pause starting lockscreen
  - In `~/.config/hypr/UserScripts/WeatherWrap.sh`
    - I put the weather cache check in the background
    - Shortened network timeouts for ping and curl
- Changed `ERROR` to `NOTE` when first installing dotfiles
  - The backup directory isn't there but reports as error
  - Thank you `@moukhtar22` for finding and reporting this
- Removed `grace` timeout from `hyprlock*.conf` files
  - It's now only supported on the command line
  - Also updated out the `#image` and `#label`
    - They require a space after the `#`
- Fixed: Setting wallpaper per monitor on restore both has same wallpaper
  - `WallpaperDaemon` only tracked one wallpaper
  - Added per monitor current wallpaper
- Added: Support for transistion effects with `awww`
- Added: `rofi-ssh-menu` `SUPER + S`
  - Reads hosts from `$HOME/.ssh/config`
  - You can also add in SSH keys to that file
  - Including for just local hosts and another for your repositories for example
- Removed: Some leftover `Jakoolit` references
- Added: WindowRule and icon for `shelly` unified app installer for arch
- Added: WindowRule for `hyprwcenter` Audio control app
- Updated: Waybar CSS files to use `font-size 14px`
  - Waybar, v15.x doesn't support `font-size 99%`
- Added: Script to disable Intel CPU Turbo feature
  - `$HOME/.config/hypr/scripts/disable.cpu.turbo.sh`
  - CPU turbo will often spin up the fan to max, then slowly drop back down
  - Very noisy, happens randomly. 11th/12th gen notorious for this issue
  - Should be added to User Startup as needed
- Fixed: Duplicate keybinds
- Fixed: `rofi beats` keybind not working

v2.3.22

- Fixed: Kitty font issue
  - Thank you `@JasonNero` for the fix
- Enabled `touch on tablet` in `hypr/configs/SystemSettings.conf`
- Updated `copy.sh` to support `ghostty`
- The ghostty config directory is now backed up
- Restore ghostty config added to restore options
- [S3cBar0n](https://github.com/S3cBar0n) updated `WallpaperSelect.sh`
  - It shows filename for the random image, and current wallpaper
  - Thanks for support Kooldots!
- `SWWW` project is archived moving to `AWWW`
  - It's feature, syntax compatible
  - Already has some fixes added
  - Created a startup script to check for `awww-daemon` or fallback to `swww-daemon`
  - Suggest everyone remove `swww` and replace with `awww`
    - This has been done in `NixOS-Hyprland` but you have to update to current build in main branch
- Fixed: Long delay updating colors after wallpaper change
- Added more app icons for `WaybarWorkspaces`
  - Emacs
  - Nautilus
  - Set new default icon to terminal with red X if no icon is available
- Fixed delay is `ScreenShot.sh` script
  - Removed existing `sleep` commands
  - Moved audio `Sound.sh` to background
  - This relates to `pipewire` [issue](https://gitlab.freedesktop.org/pipewire/pipewire/-/issues/5155)
- Fixed delay in `Sounds.sh`
- Now uses `paplay` for sounds
- Rewrote core logic of `DropDownterminal.sh`
  - Doesn't use `specialworkspace` anymore
  - Updates to Hyprland seem to break old logic
  - The Dropdown would flash on hide
- Fixed `all float` toggle
  - Old command depreciated
  - Replaced with a script `Float-All-Windows.sh` in `Keybinds.conf` file
- Fixed Package name for `waybar-weather`
- Added `scrolling` layout
- Added `monocle` layout
- Experimenting with some additional layerrules
- Improving wallpaper based theming
  - More consistent results
  - Reducing the time to make change effective
- Fixed several waybar style files with inconsitent colors
- Updated `ChangeLayout` script for scrolling
  - Requires Hyprland v0.54+
- Added two keybinds for scrolling layout as a start
  - `SUPERSHIFT + comma` -- Swap columns
  - `SUPERSHIFT + period` -- Move to next column
  - `SUPERALT + H` -- Horizonal Scrolling
  - `SUPERALT + V` -- Vertical Scrolling
- Updated `togglesplit` to `layoutmsg,togglesplit`
  - The old format Has been depreciated, w/0.54 it's not supported
    - No errors just doesn't work
- Fixed many of the WALLUST based waybars color issues
  - Foreground/background colors were same light color
- Kitty now has a "No color/no theme" option
- Updated the Headers in the scripts to:
  - KoolDots
  - Added Project name and URL
  - Added License info GPLv3 to each file also
- Added new Rofi themes:
  - dwm Horizontal (old classic dmenu style)
  - dwm Vertical (dmenu with small dropdown list)
  - TokyoNight
- Changed `fastfetch` dotfiles name to `KoolDots`
- ENVvariables file had both QT5CT and QT6CT variables
  ````#Added style ENV for kvantum
   env = QT_QPA_PLATFORMTHEME,qt6ct
   env = QT_STYLE_OVERRIDE,kvantum```
  ````

## v2.3.21

- Added script from `@ivy` and `@sl1ng` to Toggle audio on active Wundow
  - `$HOME/.config/hypr/scripts/Toggle-Active-Window-Audio.sh`
  - Keybind is `SUPER + SHIFT + H` (hush)
  - Added check for `pactl` otherwise keybind fails silently
- Added check for ubunutu v26.04 in startup
  - For as of yet unknown reason waybar won't startup without this
  ```
  exec-once = /usr/libexec/xdg-desktop-portal-hyprland &
  exec-once = /usr/libexec/xdg-desktop-portal &
  exec-once = waybar
  ```
- Updated `waybar-weather`
  - Created default files in `.config/waybar-weather`
    - You can manually override settings or providers
    - The defaults should work for most users
  - Added question during install to set `metric` or `imperial` Temp units
  - Added Menu item is Quick Settings to toggle units
    - Note: After changing units click on the weather widget to update units
- Updated look of `fastfetch` compact config file
- Fixed no tooltips when `waybar cava` running
  - Thank you Max Gangel for the fix!
- Added check for `rsync` in `copy.sh`
- Fixed two more style sheets with hardcoded colors that broke with global theme
- Fixed Window Rules for `zapzap`
- Added French Translations
  - Moved docs to proper i18n locations
  - Thank you @Loris383v
- Fixed `waybar-cava` starting many new processes
  - When you switched waybarconfigs, old processes remained
  - This is especially bad with mulitple monitors
  - New code kills the `waybar-cava` processes on refresh
- Fixed setting SDDM/Wallpaper/Waybar defaults on update/installs
- Added WindowRule for proton-laucher games
- Added WindowRule for CachyOS Kernel Manager
- Added WindowRule for CachyOS Hello app
- Added WindowRule for CachyOS Package Installer app
- Added `Hyprshot` screenshot tool set to region capture
  - `ALT + S` Saves to clipboard and `~/Pictures/Screenshots/`
  - Not all keyboards have `PrtScr` button
  - `hyprshot.sh` is fast, simple, no system bell sound
- Fixed start CLI apps from rofi like `htop`, `btop` being started with `xterm`
  - This made the apps run in light mode with tiny fonts
  - Now they are started with `kitty`
- Added alternative `RainbowBorders-low-cpu.sh`
  - Based on code from `DemiGoD`
  - I added variables for finer control
  - Some tweaks to lower CPU further
  - Added `-h/--help`
  - Added `--run-once` to set RainbowBorders but no animation
- Added 'TOP-ddubs-simple-bar'
- Fixed CSS formatting in `ML4W-Glass.css`
- Added keybind for "Static Rainbow border"
  - Run `RainbowBorders-low-cpu --exec-once` to set the rainbow border w/o animation
  - Updated `Picture-in-Picture` rule
    - Works properly with `Brave` and other chromium browsers
      - Thanks to `Goodborn` for the fix

## v2.3.20

- Bugfix release
- Fixed issue with express-update
  - It bypassed the code to remove duplicates in system vs. user
  - Now checks for dups in version <= 2.3.19
  - Improved the checking code for better matching system vs. User
  - Merged `tak0dan` update to `Tak0-Autodispatch.sh` script
  - Removed stale `nvim` config. It was never copied but not needed

## v2.3.19

- 2026-01-20
- Fixed CSS to format the `custom/nightlight` module
- Fixed padding on some CSS files

- 2026-01-19
- Removed "Set wallpaper SDDM prompt"
- When changing wallpaper there is no longer a prompt to set it on SDDM
- It's now a menu option under Quick Settings menu `SUPER SHIFT + E`
- Fixed `Glass` style sheets

- 2026-01-16
- Added `Rainbow Borders sub memu`
  - Code provided by [brunoorsolon](https://github.com/brunoorsolon)
  - There are now mulitple modes for the Rainbow Borders feature
  - `Disabled`, `Wallust Color`, `Rainbow`, `Gradient flow`
  - Thank you for the submission
- Disabled `RainbowBorders.sh` by default
- Use the quick setings menu `SUPERSHIFT + E` to enable, select mode

- 2026-01-15
- Created waybar configs for ML4W Glass style
- `TOP & Bottom Summit - glass`
- `Default Laptop - Glass`
- `Everforest - Glass`
- Fixed menu for express-update
- Fixed `Toggle Rainbow` checked for wrong file

- 2026-01-13
- Added `Toggle Rainbow borders` option to settings menu
- `SUPERSHIFT+E` search for `Rainbow`
- It will toggle the current state and run `Refresh.sh` to start or stop
  - Thanks to @Arkboi for suggesting it.
  - Later if there are more settings like this I will create a new menu

- 2026-01-11
  - Improved `ML4W Glass` theme
    - Now has proper 3d gradient look
    - Theme based nightlight color
  - `copy.sh` is now more modular
    - Helper scripts in `scripts` dir per function
    - Making `copy.sh` smaller (1200 lines to 800 so far)
    - Easier to maintain going forward

- 2026-01-09
  - Fixed: Keybind parser latency
    - Changed the parsing login to python instead of bash
    - Also fixed duplicates when you unmap, then remap keybinds
      - Ex. Change keybind for `file manger`
        - Both the old and new keybind were show in keybind menu
  - Added: `--express-update` to `copy.sh`
    - `./copy.sh --express-update`
    - This will bypass some of the questions
      - Updating SDDM wallpaper
      - Downloading wallpaper from repo
        - Mostly like that was done at install time or previous upgrade
      - Restoring User configs :
        - `Weather.sh` and `Weather.sh`
        - `Rofibeats.sh`
        - etc.
      - Automatically trims the backed up directories leaving just latest backup
      - This dramatically reduces the time/effort to update dotfiles
        - Most users don't restore these custom files on upgrades

- 2026-01-08
- Fixed: MPRIS artwork in Sway notification center only 10 pixels
  - Adjusted to 96 pixels
  - Thank you @godlyfas for fixing this
- Fixing scripts
  - `TouchPad.sh` never expands `$TOUCHPAD_ENABLED` (and doesn’t source the file that defines it)
  - `Volume.sh` has multiple microphone-control bugs (bad `pamixer` arguments, typoed function name, invalid notification payloads) that break mic toggling and volume feedback.
  - `DarkLight.sh` wipes the Qt theme paths each run because the `qt5ct/qt6ct` palette variables are commented out.
  - `KooLsDotsUpdate.sh` contains a malformed `notify-send` string that crashes the script when no local version is detected.
  - `Distro_update.sh` runs `sudo apt upgrade` outside the kitty window, so the Debian/Ubuntu flow never finishes inside the terminal.
  - `Hypridle.sh` now launches `hypridle` in the background (`& disown`) when enabling the daemon, preventing the toggle command from hanging Waybar.
  - `RofiSearch.sh` verifies that `jq` is available, captures the user’s query explicitly, URL-encodes it via `jq` `@uri`,
    - opens the configured search engine with the encoded query instead of dropping the term.
  - `Sounds.sh` now tries `pw-play`, then `paplay`, then `aplay`, emitting a clear error if none are installed, so the script no longer calls the non-existent pa-play.
  - `Tak0-Per-Window-Switch.sh` now records the listener PID in `~/.cache/kb_layout_per_window.listener.pid` and reuses it if still running, preventing multiple background listeners, and reports missing Hyprland sockets without exiting the main script.
  - `WaybarScripts.sh` adds a `launch_files()` helper that checks `$files` before execution; if unset, it shows a notification instead of running an empty command.
  - `sddm_wallpaper.sh` validates `~/.config/rofi/wallust/colors-rofi.rasi` before use, extracts colors via a helper, and aborts with a notification if any required colors are missing.
  - `WallustSwww.sh` now reads the focused monitor’s cache file (or parses swww query per-monitor) to pick the correct wallpaper path
    - Eliminating the previous “last line wins” bug on multi-monitor setups.
    - Wallpaper and global theme changes are now dramatically faster
  - `PortalHyprland.sh` suppresses harmless killall errors and launches only the first available portal binary in each category (hyprland + general)
    - Avoiding duplicate processes when both `/usr/lib` and `/usr/libexec` variants exist.
  - `KillActiveProcess.sh` checks that Hyprland returned a numeric PID before calling kill
    - Notifies the user when no active window is available instead of throwing kill usage errors.

- 2026-01-06
  - Added Global Theme Changer.
    - There are many themes to choose from
    - `SUPER + T`
  - Added "Glass Style" taken from `ML4W` dotfiles
    - Thank you [TheAhumMaitra](https://github.com/TheAhumMaitra)
  - Fixed more WindowRules
  - Fixed rofi themes to work with Theme changer
  - Added `ghostty` terminal config file integrated with Themes
    - `ghostty` is not installed by default
    - The `COPR` is already there for Fedora
      - `sudo dnf install ghostty`
  - The `COPR` repo for `wezterm` is also available
    - `sudo dnf install wezterm`
    - A config file is already available when you install it
    - Most other distros have these terminals in their repo

- 2026-01-04
- Fullscreen or maximized would exit using `ALT-TAB` (cycle next/bring-to-front)
  - User `GoodBorn` found this fix

  ```
  misc {
   on_focus_under_fullscreen = 1
   # 0 - Default, no change
   # 1 - New focused window takes over fullscreen (Windows-like Alt-Tab)
   # 2 - New focused window stays behind the fullscreen one
   }
  ```

  > Note: The above change only works on Hyprland v0.53+.
  > Users with lower will have to comment that line out.
  > `~/.config/hypr/UserSettings/SystemSettings.conf`

- Added: modal rule so popup diaglog, like `Save as` or `Open File` center and float by default
  - `windowrule = float on, center on, match:modal:1`

- 2026-01-01
- Added more blur and enabled xray
  - Thank you [TheAhumMaitra](https://github.com/TheAhumMaitra)

- 2025-12-31
  - Fixed rule for `Gnome Calculator`
    - Thanks Warlord for finding/fixing that
  - Fixed rule for `yad`
    - Size was being overridden by `settings` tag
  - `~/Pictures` now follows `XDG dir` vs. hard coded
    - Thanks for Jaël Champagne Gareau for the code
  - Fixed `opache toggle`
  - `Weather.py` and `Weather.sh` updated and improved
    - Thank you Lumethra
  - Added network check to `WeatherWrap` script
    - Thank you Maximilian Zhu
  - Added sample workspace rules to start apps on specific workspaces
    - They are commented out but serve as references

- 2025-12-29
  - Fixed pathing in Wallust script
    - Thank you [Lumethra](https://github.com/Lumethra)

— 2025-12-22

- Added:
  - Optional keybinding to increment/decrement audio in 1% steps vs. 5%
    - Thanks [rgarofono](https://github.com/rgarofano) for the code
- Fixed:
  - Switch Layout was looking in wrong location
  - SUPER - J/K not working in both `master` and `dwindle` layouts
    - You also get notification message on layout change
    - Thanks [@suresh466](https://github.com/suresh466) for fixing it

## v2.3.18 — 2025-12-10

## FIXES:

- Updated: Made the WindowRules file for 0.53+ the default
  - There are more distros now running 0.53.1 vs. earlier versions
  - The older file is still there for those users not yet up to date
- Fixed: Opacity for `vscode` configured multiple times
- Fixed: Quickshell `overview` not working, error "Quickshell or AGS not installed"
  - If `shell.qml` exists in `~/.config/quickshell` that blocks overview
  - That file isn't configured for overview
  - Without that file, it will look in the `overview` directory and load the QML code
- Fixed: Waybar Modules, locale not included in clock format
  - Always showed US-EN
  - Thanks to albersonmiranda for finding and fixing it
- Fixed: Not all waybars had `custom/nightlight`
- Fixed: `Weather.py` cache wasn't updating when UNITS changed from C to F
- Fixed: Wallpapers with periods in names truncated
  - https://github.com/LinuxBeginnings/Hyprland-Dots/pull/873
  - Thanks to @godlyfast for the fix.
- Fixed: Overview Toggle keyind SUPER + A now properly detects QuickShell
  - If QS `overview` fails, or is not installed, AGS `overview` will be started instead
- Fixed: `Super J/K` cycle next/prev weren't working in both master / dwindle
- Fixed: `Weather.py` one-off run
- Removed: `Hyprsunset` from status group.
  - Credit: Alberson Miranda
- Added: more application icons for waybars
- `Weather.py` basically rewritten to improve look and functionality
  - Credit: Prabin Panta
  - The Jak team also heavily contributed to the rewrite
- Fixed: Waybar
  - Changing the waybar config `SUPERALT + B` would sometimes need to be done twice
  - Cause: options were incorrect annotated with "👉 ${name}"
- Fixed: `GameMode.sh` to function consistently
- Updated: `WalllustSwww.sh` wallpaper path
- Corrected: Typo in Show Open Apps
- GameMode.sh / Refresh.sh
  - Enabling / Disabling repeatedly would result in multiple waybars
  - Added additional `sleep` commands in `GameMode.sh` and `Refresh.sh`
  - Resolves [Issue 870](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/870)

## CHANGES:

- ChangeLayout.sh continues to rebind dynamically when layouts are toggled.
  - Credits: [Suresh Thagunna](https://github.com/suresh466)
  - For identifying the mismatch and proposing an auto-alignment approach.

- Startup config order:
  - load System Defaults Startup_Apps and WindowRules first
  - Then user overlays, restoring baseline autostarts while keeping user additions.
- Lock screen:
  - Clock now horizontal and smaller
  - Adjust spacing margines of the various fields
  - Small changes to color variables Trying to balance colors
  - Fixed both 1080 and 2K+ configurations
- `UserConfigs/Startup_App.conf` is now sourced in `hyprland.conf`
  - It was being sourced twice
- Some scripts weren't executable
  - `scripts/Battery.sh`
  - `scripts/ComposeHyprConfigs.sh`
  - `scripts/OverviewToggle.sh`
  - `scripts/sddm_wallpaper.sh`
- Updated: SWWW to v0.11.2
  - Fixes numerous issues
  - Portrait monitors especially
  - SWWW isn't being maintained In future will switch to AWWWW
- Added: A message before installing wallpapers that some are AI generated or enhanced
- Changed: `/usr/bin/bash` to `/usr/bin/evn bash` for better portability
- Adjusted: Small change to `DropDownterminal.sh`
  - Increased top margin % to center it more
  - Widened it.
  - These options are settable in the script.

## FEATURES:

- Hyprsunset retains last state on/off
  - Credit: Alberson Miranda
- Fastfetch now displays the version of the Jak Dotfiles
- `ChangeLayout.sh`
  - Dynamically binds SUPER J/K based on current layout
  - Previously only worked in Master Layout
  - Credit: Suresh Thagunna
  - Along with that `KeybindsLayoutInit` script reads current default layout
  - Then it adjusts the SUPER J/K keybindings appropriately
- RofiBeats dynamic music system added
- Binds now include descriptions.
  - Switched from `bind` to `bindd`
  - Improves usability of keybind search
- Add new laptop gesture for zoom system.

Thanks to everyone that contributed, or reported issues.

Contributors:

Alberson Miranda
TheAhumMaitra
Prabin Panta
Suresh Thagunna
@goldlyfast

## October 2025

### ⌨️ Keybinds

- Convert Hyprland keybinds to description form (`bindd`, `bindld`, `binded`,
  `bindmd`, `bindlnd`) in `config/hypr/...`.
- Add concise descriptions for each keybind; keep the name "powermenu".
- Update `config/hypr/scripts/KeyBinds.sh` to parse and display descriptions as:
  MODS+KEY — DESCRIPTION — DISPATCHER [PARAMS].

### 🐛 Fixes

- Updated `/bin/bash` to `/usr/bin/env bash`
- Correct `windowrule` syntax error.
- Ensure wallpaper selector applies wallpaper to SDDM.
- Update theme colors when a new wallpaper is selected.

### 🖥️ Jak dotfiles version now in `fastfetch` output.

### 🌦️ Weather.py

Key Changes:

- 2nd Weather.py Update by prabinpanta0
- ♻️ Substantial rewrite.
- ✨ New unified weather entrypoint (weatherWrap.sh)
  - With Python-first execution
- 🔒 Automatic weather updates before screen lock
- 🚀 Weather cache initialization at session startup
- 🛡️ Enhanced error handling and fallback mechanisms
- 📍 Automatic location detection via IP geolocation
- 🎨 Improved weather condition mapping and JSON output

### 🖥️ Support for debian and ubuntu installs

- Providing they are using Hyprland 0.51.1 or greater

### 🖥️ Drop-down terminal

- 🔧 Start on login via `TerminalDropDown.sh` so first invocation works.
- 🐱 Use Kitty explicitly instead of `$TERM` for consistent behavior.

### 🌇 HyprSunset

- 🔧 Available from waybar or`SUPER + N`

### 🖱️ Gestures

- 🔧 Updated to accommodate Hyprland 0.5x changes.

### 👥 Contributors

- [prabinpanta0](https://github.com/prabinpanta0)
- [CharlyMH](https://github.com/CharlyMH)
- [ndeekshith](https://github.com/ndeekshith)
- [SherLock707](https://github.com/SherLock707)
- [SVIGHNESH](https://github.com/SVIGHNESH)

If you have any questions, feel free to contact via
[GitHub Discussions](https://github.com/LinuxBeginnings/Hyprland-Dots/discussions) or
[Through Discord Server](https://discord.gg/kool-tech-world)
