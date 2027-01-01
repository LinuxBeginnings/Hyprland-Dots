# Changelog — KoolDots

Short log of user-facing changes. Full detail: [docs/Detailed.Changelog.md](docs/Detailed.Changelog.md).

## v3.1.0

## Fixed:

- `nwg-displays` Lua output imports and desktop monitors do not overlap — `lib_display_store.sh`, `user_laptops.lua`
- Control Center dialogs and editors no longer retain stale typed input — `WaybarView.qml`, `KeybindsView.qml`
- Waybar separators match `space` in Add Module and add spacing — `KoolSettingsEngine.sh`, `WaybarView.qml`
- Layout switch is inactive when only one layout is configured — `KeyboardLayout.sh`, `Tak0-Per-Window-Switch.sh`
- Keybinds panel no longer draws a semi-transparent backdrop box — `keybinds/modules/Panel.qml`

## Added:

- `superfile` Rofi and Control Center theme selector (`SUPER CTRL ALT S`) — `Superfile_themes.sh`, `ThemesView.qml`
- `superfile` Wallust theme (`spf` restart required after wallpaper change) — `colors-superfile.toml`, `copy.sh`
  - PR: [#185](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/185)
  - Thanks [@Treinator](https://github.com/Treinator)
- Animation preset selector grid in Control Center — `AnimationsEditor.qml`, `KoolSettingsEngine.py`
- Foot terminal themes, server controls and config edit buttons — `Foot_themes.sh`, `FootServer.sh`, `ThemesView.qml`
- Foot server live theme reload and `footclient` theme sync — `Foot_themes.sh`, `FootServer.sh`
- Foot and footclient workspace icon and red diamond fallback in Waybar — `ModulesWorkspaces`
- Quickshell app launcher with Control Center swap toggle — `kool-launcher/`, `TogglesView.qml`
- Dedicated Themes page with Global and Rofi theme selectors — `ThemesView.qml`, `ThemeChanger.sh`
- Oh-My-Zsh theme selection in Control Center — `ThemesView.qml`, `ZshChangeTheme.sh`
- Kitty, Ghostty and Witty theme selection in Control Center — `ThemesView.qml`, `ThemeSelectionModal.qml`
- Witty Terminal Wallust integration and theme menu — `colors-witty.conf`, `Witty_themes.sh`
  - PR: [#184](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/184)
  - Thanks [@ulises-jeremias](https://github.com/ulises-jeremias)
- Witty Terminal workspace icon in Waybar rewrite module — `ModulesWorkspaces`

## v3.0.0-2

## Fixed:

- Wallpaper transition effects work when changing wallpaper — `QsWallpaper.sh`, `WallpaperSelect.sh`

## v3.0.0.1

## Fixed:

- Initial installation no longer fails with syntax error — `copy.sh`

## v3.0.0

## Fixed:

- copy.sh applies machine tweaks outside repo; repository files stay clean — `copy.sh`, `lib_detect.sh`

- Qt apps use Kvantum via qt6ct; QML apps like kdenlive no longer crash — `env.lua`, `lib_detect.sh`

- `copy.sh` keeps the current wallpaper and per-monitor links after an update — `copy.sh`
- Default Applications dedupes Search Engine and widens string fields — `KoolSettingsEngine.py`, `SettingRow.qml`
- Default Applications shows the active editor, not `nano` — `KoolSettingsEngine.py`, `user_defaults.lua`
- Default Applications reads editor values from env files — `KoolSettingsEngine.py`, `user_defaults.lua`
- Installer saves the chosen editor into `user_defaults.lua` — `lib_apps.sh`
- Default Applications reads editor env values and saves typed edits — `KoolSettingsEngine.py`, `SettingRow.qml`
- Default Applications in Control Center shows saved app values — `KoolSettingsEngine.py`
- The sensor-proxy fallback reports a missing `stdbuf` instead of crashing — `AutoRotate.py`

- Test suites no longer hardcode `/bin/true` or `/usr/bin` — `test-monitor-watcher.sh`, `test-qs-network.sh`
- Butterpal extraction failures now notify and log details before fallback — `WallustSwww.sh`, `WallustConfig.sh`

- The clipmanager test suite no longer hangs on inherited terminal stdin — tests/test-clipmanager-keybinds.sh
- The laptop panel follows the lid while the screen is locked — `UserConfigs/user_laptops.lua`
  - PR: [#176](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/176)
  - Thanks @Gesti2

- The Waybar preview no longer truncates the end of the bar

- The Control Center engine suite no longer leaves editors running

- The fastfetch image logo now matches the installed distribution — `copy.sh`

- The Waybar editor moves modules between columns again — `WaybarView.qml`

- Control Center Home shows the installed distribution's logo — `KoolSettingsEngine.py`

- Control Center Settings shows every option and actually saves changes — `KoolSettingsEngine.py`

- Waybar styles no longer carry unsupported percentage font sizes

- `copy.sh` preserves custom Waybar configurations and styles on updates

- The keybinds panel no longer takes over the screen

- The blueman-applet and nm-applet tray icons are no longer started — `patches/93-network-applets-off.sh`

- AGS overview transitions name their properties instead of `all` — `style.css`

- Waybar workspace buttons animate only paint, never size
  - PR: [#175](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/175)

- The clipboard manager says so when the history is empty — `ClipManager.sh`

- `ALT + DEL` wipes history again on rofi `libxkbcommon` 1.8 builds — `tests/test-clipmanager-keybinds.sh`

- `hyprshot.sh` finishes the clipboard copy before it exits

- `hyprshot.sh` reports a failed `wl-copy` instead of swallowing it

- Clipboard history stores images and screenshots again — `ClipboardWatcher.sh`
  - Issue: [#174](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/174)

- Screenshots are copied as `image/png` explicitly — `ScreenShot.sh`

- `ToggleOpacity.sh` starts at 100% opacity and steps down to minimum

- `nwg-displays` arrangement import no longer fails on v0.5.0+
  - Issue: [#170](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/170)

- Dotfiles upgrade detects unrecognized distros correctly on Arch hosts

- `SUPER + ALT + C` opens the Qalculate! window instead of a rofi prompt — `lua/window_rules.lua`

- A `Text Editor` choice in Quick Settings is no longer overridden

- Per-window keyboard layout no longer resets unpredictably — `Tak0-Per-Window-Switch.sh`
  - Issue: [#168](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/168)

- `quirks:skip_non_kms_dmabuf_formats` no longer errors on Hyprland 0.56 — `lua/settings.lua`

- The network panel closes when you click outside it

- The network panel no longer opens itself — `Panel.qml`, `QsNetworkPanel.sh`

- The Waybar network module stops probing containers and Tailscale every second

- Waybar no longer disappears after `copy.sh`

- `movetoworkspace +1` no longer moves the window to workspace 1 — `system_keybinds.lua`
  - PR: [#165](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/165)
  - Thanks to @andreineustroev for the report and the original fix

- `user_startup.lua` is no longer broken by an installer autostart entry

- The 24H answer at install now reaches every Waybar clock — `ToggleWaybarTime.sh`
  - Issue: [#163](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/163)

- Workspace to display bindings from `nwg-displays` are applied again — `MonitorWatcher.sh`
  - Issue: [#162](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/162)

- `custom/qs-network` now matches each Waybar style's module treatment

- Quickshell applets no longer render pure white in dark themes — `templates/qml_color.json`

- Network widget paths no longer fail on non-standard XDG environments — `Backend.qml`

- A saved config file applies again after a dots upgrade — `LuaConfigWatch.sh`

- The `custom/dot_update` Waybar tooltip is no longer blank

- Clients that need an alpha buffer can start again, e.g. `kitty` on a VM — `lua/settings.lua`

- The dots upgrade no longer stops at the first clone — `KooLsDotsUpgrade.sh`

- Gentoo is detected again, so the dots upgrade runs there

- Rainbow Borders applies the border again on Hyprland 0.57 — `RainbowBorders-low-cpu.sh`

- The Rainbow Borders mode survives a config reload — `RainbowBordersReloadWatch.sh`

- The config is no longer reloaded every ~2 seconds — `LuaConfigWatch.sh`

- `Wallust Color` and `Gradient Flow` use the wallpaper palette again — `RainbowBorders.bak.sh`

- `Original Rainbow`, `Wallust Color` and `Gradient Flow` read as a gradient — `RainbowBorders.bak.sh`

- Quickshell's generated palette holds valid colours again — `templates/qml_color.json`

- A wallpaper change no longer kills Ghostty's own theme list — `TerminalSignal.sh`

- `Refresh.sh` brings Waybar back on NixOS

- The Ghostty theme menu lists the installed themes again — `GhosttyThemeGuard.sh`

- The network widget lists every wired interface with all of its addresses — `QsNetworkPanel.sh`

- The network panel drops down under the Waybar module again

- The Ethernet tab lists a NIC that NetworkManager leaves unmanaged — `QsNetworkPanel.sh`

- The network widget keeps working without `nmcli`

- The Docker tab's switch showed off while the daemon was running

- The panel footer showed a Bluetooth note with another tab open

- The container log viewer opened behind the network panel

- Deleting the active Waybar layout no longer reports a missing file — `KoolSettingsEngine.sh`, `Backend.qml`

## Added:

- Bluetooth un-pair and remove buttons in network widget — `BluetoothTab.qml`, `QsNetworkPanel.sh`

- Hyprlock wallpaper selection uses Quickshell Wallpaper Carousel — `HyprlockWallpaperSelect.sh`, `Carousel.qml`

- Quickshell Wlogout theme preset selection menu — `QsWlogoutTheme.sh`, `wlogout-theme/`

- SDDM and Wlogout wallpaper selection uses Quickshell Wallpaper Carousel — `sddm_wallpaper.sh`, `RofiWlogoutWallust.sh`

- Options for SDDM wallpaper, Hyprlock screen, and Wlogout theme in Control Center — `HomeView.qml`, `TogglesView.qml`
- SDDM (`Ctrl+S`) and Hyprlock (`Ctrl+H`) wallpaper shortcuts in Wallpaper Carousel — `Carousel.qml`, `QsWallpaper.sh`

- ``docs/HOWTO-Update-Hyprland-Installers.md``  Provide details on updating depdenecies and pkgs 
- Quickshell calculator applet with four modes and two themes — `quickshell/calculator/`, `QsCalculator.sh`
- Calculator theme slide switch selects system Wallust or Catppuccin dark — `Theme.qml`, `Panel.qml`
- Control Center Window Rules supports layer rules — `KoolSettingsEngine.sh`, `WindowRulesView.qml`
- Control Center Settings lists and edits environment variables — `KoolSettingsEngine.py`, `EnvEditor.qml`
- Waybar workspace icons show Luciole as a file manager — `ModulesWorkspaces`
- Luciole opens as a centered floating window at 80% size — `lua/window_rules.lua`
- Luciole file manager follows the Wallust palette live — `colors-luciole.toml`, `copy.sh`
- Hyprlauncher menu follows Wallust with rounded corners, icons and terminal commands — `HyprLauncher.sh`
- Hyprlauncher uses a larger font, sorts by most used and opens on `SUPER SHIFT D` — `hyprlauncher.conf`
- Control Center toggles hide the Hyprland update and support banners — `KoolSettingsEngine.py`, `TogglesView.qml`
- Optional screen auto-rotation for convertibles and tablets — `AutoRotate.py`, `autorotate.service`, `copy.sh`
- Auto-rotation toggles from Waybar and `SUPER ALT T` — `AutoRotateToggle.sh`
- Control Center toggles screen auto-rotation — `KoolSettingsEngine.sh`, `TogglesView.qml`
- Auto-rotation diagnostics gather hardware, state and logs into one file — `AutoRotate-diags.sh`
- Diagnostics can record a sensor sample per orientation — `AutoRotate-diags.sh`
- Both user guides gain a "When something goes wrong" table — `KoolDots-UserGuide.md`, `KoolDots-UserGuide.es.md`
- Opt-in fix for the fullscreen video delay — `Toggle-FullScreen-delay.sh`, `HOWTO-fix-fullscreen-delay.md`
- `patches/95-fullscreen-delay-block.sh` gives old installs the delay block
- `CTRL SHIFT W` opens the legacy wallpaper menu — `system_keybinds.lua`
- Wallust generates btop colors matching the active wallpaper palette — `templates/colors-btop.theme`, `wallust.toml`
  - PR: [#177](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/177)
  - Thanks @tak0dan
- Waybar modules can be dragged to reorder them — `ModuleRow.qml`, `tests/test-waybar-drag-reorder.sh`
- The Waybar editor can rename and delete layouts — `WaybarView.qml`, `KoolSettingsEngine.sh`
- Phase 2 Waybar visual layout arranger and module editor in Control Center
- Option to edit focused UserConfigs file in default editor from Control Center — `LaunchTerminal.sh`
- KoolDots Control Center native Quickshell GUI settings application — `KoolControlCenter.sh`
- Global Waybar font family and font size modifier with Quickshell applet — `WaybarFont.sh`
- The layout tracker can run as a user service, enabled from `copy.sh`
  - Adapted from [tak0-layout](https://github.com/tak0dan/QoL-Script-For-Hyprland-By-Tak00/tree/main/layout-tracker)
  - PR: [#172](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/172)
- Per-window keyboard layout learns which layout each app uses — `Tak0-Layout-Tracker.py`
  - Adapted from [tak0-layout](https://github.com/tak0dan/QoL-Script-For-Hyprland-By-Tak00/tree/main/layout-tracker)
  - PR: [#171](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/171)
- Network widget Docker and Podman tabs list each container's state and actions
- Tailscale host SSH management, testing and config sync in network widget — `UserConfigs/tailscale-hosts.json`
- `ttt` recognized as a TUI editor in Quick Settings and User Defaults — `Kool_Quick_Settings.sh`, `RofiUserDefaults.sh`
  - Issue: [#169](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/169)
- Quickshell weather applet and Waybar `custom/qs-weather` module — `scripts/QsWeather.sh`
- `SUPER ALT SHIFT + O` cycles the Hyprland 0.57 blur variants — `ChangeBlur.sh`
- `patches/92-blur-variant-block.sh` gives old installs the 0.57 blocks
- Blur variants can be chosen from `UserConfigs/user_decorations.lua`
- A search bar floats under the wallpaper carousel's deck — `QsWallpaper.sh`, `test-qs-wallpaper.sh`
- A Quickshell wallpaper carousel on `SUPER W` — `QsWallpaper.sh`
- Tailscale, Docker and Podman tabs in the Quickshell network widget — `quickshell/network-widget/VirtualNetTab.qml`
- `docs/KoolDots-UserGuide.md` and spanish translation `docs/KoolDots-UserGuide.es.md`
- Quickshell keybind panel: a searchable frame of key caps — `quickshell/keybinds/`
- Quickshell network / Bluetooth widget for waybar
- Waybar's dots update check can now download and run the upgrade — `KooLsDotsUpgrade.sh`
- `WaybarStartup.sh` records why it started, or why it did not
- Window wobble can be toggled from `SUPER SHIFT X` or quick settings — `scripts/ToggleWobble.sh`
- The wallpaper palette can come from `butterpal` instead of `wallust` — `WallustConfig.sh`
- `butterpal` is installed from a bundled asset — `copy.sh`, `assets/butterpal.gz`
- Quickshell network & bluetooth panel for Waybar — `quickshell/network-widget/`, `QsNetworkPanel.sh`
- `config/hypr/scripts/KeybindProbe.sh` and `docs/HOWTO-Keyboard-Mappings.md`
- `docs/Plan-Adding-SilentSDDM.md`, a design doc for a SilentSDDM integration
- The user guide documents the network / Bluetooth panel — `docs/KoolDots-UserGuide.es.md`

## Updated:

- `SUPER + ALT + C` opens the Quickshell calculator — `system_keybinds.lua`, `QsCalculator.sh`
- Calculator has larger text and 3D frame and buttons — `quickshell/calculator/`
- Trimmed `fastfetch` logos to one per distro with just distro name
- Quickshell wallpaper app - increased hight and width
- The minimum supported Hyprland is now 0.56 — `copy.sh`
- The wallpaper carousel previews are 15% larger — `Carousel.qml`
- `custom/qs-network` follows a link change in about a second — `QsNetworkPanel.sh`
- Quickshell applets unified on dynamic Wallust theme resolution
- `SUPER SHIFT B` opens the Rainbow Borders mode menu — `RainbowBorders-low-cpu.sh`, `Kool_Quick_Settings.sh`
- `Wallust Color` and `Gradient Flow` animate, like `Low CPU Rainbow` — `RainbowBorders.bak.sh`
- `hl.meta.lua` refreshed to the stub Hyprland 0.57.0 ships
- `colors-ghostty.conf` no longer claims it is always included
- The wallpaper accent is the palette's `color12`, for both sources — `WallustConfig.sh`
- Ghostty's wallpaper colours need a Ghostty reload, not a signal — `WallustSwww.sh`
- The Ghostty palette lives under `UserConfigs` now — `UserConfigs/ghostty-themes/01-Wallust.conf`
- The two shipped Ghostty configs no longer disagree — `config/ghostty/config`, `UserConfigs/ghostty.conf`
- The additional wallpaper download reports progress instead of looking hung — `copy.sh`

## Removed:

- `SUPER + CTRL + SHIFT + R` modified Rofi theme selector bind — `system_keybinds.lua`

- ROG and ASUS software integration is removed — `system_keybinds.lua`, `window_rules.lua`
- AGS shell config, installer option and overview fallback removed — `config/ags/`, `copy.sh`, `OverviewToggle.sh`
- `SUPER + CTRL + A` AGS overview keybind removed — `system_keybinds.lua`
- `hyprmod` integration, sync script and window rule removed — `HyprModSync.sh`
- Hard coded keybard `pc105` from `config/hypr/lua/settings.lua`
- Deprecated `dwindle.special_scale_factor` setting — `lua/workspaces.lua`, `UserConfigs/workspaces.lua`
- The gaps and border example in `user_settings.lua`
- The `dots-tui` installer binaries
- `docs/LuaScriptsMigrationPlan.md`

---

## v2.3.28.3

## Fixed:

- Per-window keyboard layout no longer resets unpredictably — `Tak0-Per-Window-Switch.sh`
  - Issue: [#168](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/168)

---

## v2.3.28.2

## Fixed:

- Clients that need an alpha buffer can start again, e.g. `kitty` on a VM — `lua/settings.lua`

## Updated:

- `hl.meta.lua` refreshed to the stub Hyprland 0.57.0 ships

## Removed:

- Deprecated `dwindle.special_scale_factor` setting — `lua/workspaces.lua`, `UserConfigs/workspaces.lua`

---

## v2.3.28.1

## Fixed:

- `unbind(...)` works on installs older than v2.3.26.2 — `patches/90-user-keybinds-helper-locals.sh`
  - Issue: [#164](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/164)

---

## v2.3.28

## Fixed:

- A `monitors.lua` refresh-rate edit survives `hyprctl reload` — `MonitorWatcher.sh`
- `HDMI-A-1-HighRefreshRate` no longer drops to 1024x768 — `patches/85-monitor-profile-refresh-rate.sh`
- Disabled monitor broke `nwg-displays` parser
- Moved waybar `network#speed` network mgr `nmtui` to Modules
  - Thanks Leonardo Araujo @leolca
- Legacy `hyprctl dispatch` calls no longer silently do nothing — `system_keybinds.lua`, `user_keybinds_helper.lua`
- Editing `UserConfigs/*.lua` applies on save, with no `hyprctl reload` — `scripts/LuaConfigWatch.sh`
- Waybar no longer fails to start on boot or after screen lock — `startup.lua`
- Duplicate waybars when opening laptop lid
- Opening the lid turns the laptop panel back on — `user_laptops.lua`
- The only screen stays on at the origin with nothing else connected — `patches/84-user-laptops-single-monitor.sh`
- The animation chosen from the menu no longer resets to the defaults — `migrate-hypr-to-lua.sh`
- Rofi and wlogout selections no longer reset on an upgrade — `RofiWlogoutTheme.sh`
- The restore helpers no longer look in the wrong backup directory
- Monitors no longer default to the largest mode a panel advertises
- A boot no longer overwrites `UserConfigs/monitors.lua` — `DisplayProfile.sh`
- The shipped wildcard monitor default is `preferred`, not `highres` — `lua/monitors.lua`
- Layout-aware focus binds no longer fork a script per keypress — `lua/window_actions.lua`
- `ALT + Tab` and user `cyclenext` binds now cycle in-process — `lua/window_actions.lua`
- Waybar no longer polls `hyprctl` on a timer — `HyprEventWatch.sh`
- Gesture zoom no longer freezes the compositor
- Laptop monitor layout no longer shells out from the compositor — `user_laptops.lua`
- Layout label refresh now goes through the Hyprland socket — `ChangeLayout.sh`
- `HyprLayoutModule.sh` had lost its `change_layout` path
- Night light icon updates on change instead of a 3s poll — `Hyprsunset.sh`
- Existing installs never received the layout-refresh throttle — `patches/70-user-laptops-refresh-throttle.sh`
- Two Waybar bars no longer kill each other's status listeners
- A shut laptop lid no longer switches off its only screen — `user_laptops.lua`
- A killed `MonitorWatcher.sh` no longer strands its own lock
- Existing installs kept the old `Monitor_Profiles/README` — `patches/81-monitor-profiles-readme.sh`
- Waybar no longer goes missing after a restart — `LidSwitch.sh`
  - Issue: [#158](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/158)
  - Thanks Angel Spano @jasueh
- The keybind search menu was missing binds that were active — `KeyBinds.sh`
- Waybar's `network#speed` module no longer ignores right-click — `WaybarScripts.sh`
  - Issue: [#161](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/161)

## Added:

- `END4-smooth.lua` animation preset
  - Adapted from [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland)
- `PR43` animation preset
  - Adapted from [43PR/dotfiles](https://github.com/43PR/dotfiles)
- Indicator to mark current animation
- Indicator to mark the current Rainbow Borders mode — `Kool_Quick_Settings.sh`
- Indicator to mark the current selection in the other pickers — `Kitty_themes.sh`, `Ghostty_themes.sh`
- `config/hypr/scripts/tests/test-migrate-animations.sh`
- `config/hypr/scripts/tests/test-installer-selections.sh`
- `config/hypr/scripts/tests/test-rainbow-borders-menu.sh`
- Marker tests for the four theme pickers — `tests/test-kitty-theme-menu.sh`, `tests/test-ghostty-theme-menu.sh`
- `patches/82-monitors-lua-reset.sh` recovers an upgraded install
- Lua syntax validation in Quick Settings (`Kool_Quick_Settings.sh`)
- `scripts/HyprIPC.sh` and `scripts/HyprEventWatch.sh`
- `patches/60-user-laptops-nonblocking.sh`
- `patches/70-user-laptops-refresh-throttle.sh`
- `waybar/configs/Matt-Legacy-config` and `waybar/style/Matt-bright-style.css`
- Multi-monitor display layouts — `UserConfigs/monitors.lua`
- `Monitor Profiles` uses the same layout store
- `patches/80-display-layouts.sh` activates the feature on existing installs
- `config/hypr/scripts/tests/test-lua-syntax.sh`
- `Monitor_Profiles/Work.lua`, a shipped profile to copy or edit
- `waybar/configs/TOP-Garuda`, `waybar/style/Garuda.css`, `waybar/launcher.png`

## Updated:

- `docs/HOWTO-Upgrade-Dotfiles.md` says what an upgrade keeps
- Do not add `require("monitors")` to your Hyprland config
- The display-layout docs no longer say a direct `nwg-displays` run is lost — `README-display-layouts.md`
- Removed KB default "pc105" from `user_settings.lua`
- `docs/HOWTO-Change-Keybindgs.md` now covers `dispatch(...)` resolution

## Removed:

- The dead lid close/open paths in `scripts/LidSwitch.sh`
- `scripts/LayoutKeybindDispatch.sh` and `scripts/LuaCycleWindow.sh`
- `scripts/keybinds_parser.py`

---

## v2.3.27.7

## Fixed:

- Hyprview layout menu was almost twice as wide as needed — `select-hyprview-layout.sh`
- `configs/system_keybinds.lua` was out of sync with the `lua/` template
- `cursor:no_hardware_cursors` now defaults to 2 (auto) in `lua/settings.lua`
- Keybinds that used legacy dispatcher names silently did nothing — `system_keybinds.lua`
- Hold-to-repeat keybinds never repeated
- Quick Settings could open a keybind file that Hyprland never loads — `Kool_Quick_Settings.sh`

## Added:

- `AGENTS.md` project rules for AI agents
- `lua/window_actions.lua` replaces two helper scripts in-process
- `docs/LuaScriptsMigrationPlan.md` documents the bash-to-Lua migration

## Removed:

- Dead keybind helper scripts and the orphaned keybind template

## Update:

- Updated descriptions to make them easier to find

---

## v2.3.27.6

## Fixed:

- `cursor:no_hardware_cursors` was never enabled, even on NVIDIA-only systems — `scripts/lib_detect.sh`
- Virtual machines lost the `no_hardware_cursors = 1` tweak

---

## v2.3.27.5

## Fixed:

- The Rainbow Borders mode was lost on logout — `config/hypr/scripts/RainbowBordersStartup.sh`
- Startup commands could run before the session was usable — `lua/user_startup_helper.lua`
- A terminal autostarted from `UserConfigs/user_startup.lua` could be hidden on the special workspace at login

## Updated:

- `docs/HOWTO-Add-Apps-To-user_startup.lua` (English and Spanish) updated

---

## v2.3.27.4

## Fixed:

- `copy.sh` aborted an express/upgrade run when it was started with a shell other than bash

## Added:

- Bluetooth icon for Blueman windows in the Waybar workspaces module — `config/hypr/waybar/ModulesWorkspaces`

## Removed:

- Dead Hyprlang compatibility code left over from the Lua migration — `lua/user_overrides.lua`

---

## v2.3.27.3

## Fixed:

- Pruned the leftover Hyprlang `.conf` plumbing that no longer had a file to act on
- Waybar's terminal / file-manager / btop / nvtop / nmtui clicks did nothing — `WaybarScripts.sh`

---

## v2.3.27.2

## Fixed:

- Suspend was delayed by ~30s on every suspend, caused by `hypridle` — `patches/25-hypridle-suspend-delay.sh`

---

## v2.3.27.1

## Fixed:

- swaync path wasn't corrected on updates — `copy.sh`
- Waybar kept the old wallpaper's colors after a wallpaper change — `WallustSwww.sh`
- Stale Wallust imports in installed Waybar styles could survive updates — `patches/40-waybar-wallust-import.sh`
- Explicit per-output monitor rules were overridden at login and on hotplug — `patches/50-monitor-layout-override.sh`

## Updated:

- Docs for the Waybar -> `~/.config/hypr/waybar` move and its fallout — `docs/HOWTO-Migrate-Waybar-To-Hypr.md`

---

## v2.3.27

## Fixed:

- `ghostty` config error at startup — `GhosttyThemeGuard.sh`
- Duplicate waybars at startup (still reproducible on Ubuntu and Gentoo) — `WaybarStartup.sh`
- `LidSwitch.sh` used the legacy `hyprctl dispatch dpms on` form
- Replaced `io.open` calls with LUA API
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
- Duplicate waybars at startup (still reproducible on Ubuntu and Gentoo) — `WaybarStartup.sh`
- `LidSwitch.sh` used the legacy `hyprctl dispatch dpms on` form
- `find` process in `copy.sh` would consume disk and cpu
- Animations weren't actually changing
- Terminal variable `$term` not properly quoted causing failed starts
- Moved `kitty` config fully to `.config/hypr/UserConfigs`
- Potential issue with `lockscreen.sh` not logging out
  - Thanks to `Jitendra dara @jitendradara12` for finding this and proposing fix
- New wlogout themes weren't logging out correctly
- Fixed wlogout theme sending notifications at login
- Fixed Hyprsunset staying enabled after reboot and failing to toggle off
- `ALT + SHIFT` not working to change keyboard layout
- Media Key `stop/pause/play` not working — `system_keybinds.lua`
- Fixed black wallpaper on resume or lid open — `user_laptops.lua`, `LidSwitch.sh`
- Fixed Waybar not displaying on external monitor on lid close/open ("space reserved but no bar")
- Fixed monitor scale fallback in `user_laptops.lua`
- Fixed `copy.sh` recreating deleted `Startup_Apps.conf`
- Fixed `awww` to actualy randomize transistions
- Huge delay and HL IPC stall when changing themes
- Huge delay and HL IPC stall when changing themes
  - Thank you Angel Spano @jasueh
- Custom scripts weren't preserved on updates
- WindowRules weren't being migrated
- Support for `nwg-look` to set theme / icons
- Global Theme now persistent
- Fixed default apps source order
- Wallust directory moved to `~/.config/hypr/wallust`
- `swaync` restarted with `SIG1`
  - Thanks to @hyperion-ak for finding and fixing this
- Hardcoded `eDP-1` caused restore from sleep to fail and lose custom settings
- Hardcoded entries in backlight scripts
- TouchPad, keypad, slidepad detection
  - Thanks to @goldyfruit for the fixes
- `copy.sh` tries to update `~/.zprofile`
- Shell script lint cleanup — all `*.sh` now pass `shellcheck --severity=error`
- `Polkit.sh` used `local` outside a function
- `Polkit-Diag.sh` never reported override write errors
- `RofiEmoji.sh` emoji list made the script unparseable
- `RofiThemeSelector-modified.sh` re-split theme paths containing spaces
- `KeyboardLayout.sh` exit message mixed `$@` inside a quoted string
- GIF previews in `HyprlockWallpaperSelect.sh` and `WallpaperSelect.sh`

## Updated:

- `copy.sh` properly syncs quickshell apps w/o overwritting user apps/widgets
- `copy.sh` express upgrade copies waybar files now
- Improved `Cliphistory.sh`
- Rofi Emoji menu shows most recently used first
  - Thank you `@BenedettiLucca` for the PR
- `kitty.conf` added `remember_window_size no`
  - Thanks to `@卄乇尺ㄩ'ㄩ尺` for posting it
- HOWTO doc on changing icons and themes
- Added check if `wallpaper-bank` already installed and current
  - Thanks to JoshuaRVLS for the fix
- Express upgrade removed redundant questions
- Full upgrade removed redundnat questions
- Removed hyprlang code from `hypr/scripts`
- Began removal of hyprlang based config files
- Kitty has a remote exploit current when `enable_remote_acces = yes`
- Moved `$HOME/.config/waybar` to `$HOME/.config/hypr/waybar`
- Keyboard brightness improved across different HW
- TouchPad auto detection of HW
- Waybar backlight detection improved
- Laptop lid switch detection improved with multi-monitor detection
- Made global theme persistent
- `WindowRules.conf` isn't used in LUA mode
- Moved `~/.config/wallust` to `~/.config/hypr/wallust`

## Added:

- A `UserConfig`, `UserScripts` patch system
- `submap` helper to make creating and managing submaps easier
  - Thank you `@Treinator` for the code
- `submap` active indicator in Waybar
- Script `Fix-Fedora-45-overview.sh`
- Wlogout theme - `hadi493` adapted from `hadi493/wlogout` repo
- Wlogout theme from `hadi493` but icons from `LordWorm1996`
- `Hyprland - OEM Default animation`
- `wlogout` themese
  - Thanks to `@Mr-Hasan-Hamid`
- Manage User Defaults Menu
- Docs: Bindings, Window Rules, Adding Apps at startup, HowTo Install and Upgrade KoolDots

---

## v2.3.26.5

- Fixed: Keyboard layout switcher ALT + SHIFT

---

## v2.3.26.4

- Fixed: Missing or incorrect Keybinds
- Fixed: Broken keybinds
- Added: Docs for overriding GTK and Icon themes

---

## v2.3.26.3

## Fixed:

- Global Theme now persistent
- Fixed default apps source order
- Wallust directory move to `~/.config/hypr`
- `swaync` restarted with `SIG1`
  - Thanks to @hyperion-ak for finding and fixing this
- Hardcoded `eDP-1` caused restore from sleep to fail and lose custom settings
- Hardcoded entries in backlight scripts
- TouchPad, keypad, slidepad detection
  - Thanks to @goldyfruit for the fixes
- `copy.sh` tries to update `~/.zprofile`

## Updated:

- Keyboard brightness improved across different HW
- TouchPad auto detection of HW
- Waybar backlight detection improved
- Laptop lid switch detection improved with multi-monitor detection
- Made global theme persistent
- `WindowRules.conf` isn't used in LUA mode
- Moved `~/.config/wallust` to `!/.config/hypr/wallust`

---

## v2.3.26.2

## Fixed:

- DropDownterminal warping you to another workspace
- Changes to `user_keybinds.lua` not loading
- `system_keybinds.lua` wasn't copied on updates
- `togglesplit` in LUA mode
- swaync: missing semicolons in style.css
  - Thanks @hyperion-ak for the fix
- Waybar `ModulesCustom` rofi menu called default rofi menu
- Some `.lua` files not copied on updates
- `SUPER+CTRL L/R/U/D` Updated to using existing API
- Added preservation code for `UserConfigs`
- Improved handling of RO symlinks in NixOS
- Hypridle updated for LUA commands
- Thanks to @goldyfruit
- KB layout settings not set in `user_settings.lua`

## Updated:

- Improved weather units control

## Added:

- More defensive code for migration to lua
- More examples in `.config/hypr/UserConfigs/user_keybinds.lua`

---

## v2.3.26.1

## Fixed:

- Added preservation code for `UserConfigs`
- `copy.sh` was overwritting `UserConfigs/monitor.lua`
- On upgrade waybar config/style got reset (fix 2)
- Thanks to: @hyperion-ak for the fixes
- Removed dead code from `initial-boot.sh`
  - Thanks to @silesai
- LCD keyboard brightness controls
- Gestures fix 2
- Race condition in `awww-daemon` caused it to crash
- Some users reported only light mode
- Improved handling of user started apps
- `startup.lua` wasn't calling `LuaAutoReload.sh`
- Fixed user defaults
- Couldn't exit specialworkspace
- Waybar config getting changed on each boot
- Gestures in LUA workflow
- Fixed Quick settings not opening system keybinds file

## Added:

- Added keybinds to increase/decrease brightness
- `.luarc.json` file to the LUA subdirs

## Updated:

- Re-added laptop keybinds for brightness

---

## v2.3.26

## Added:

- `docs/HOWTO-Upgrade-Dotfiles.md`
- Spanish translation: `docs/HOWTO-Upgrade-Dotfiles.es.md`
- `nwg-dock-hyprland` that themes with wallpaper
- LUA script `float.all.samesizze.lua`
- Documented `fastfetch` `config.json` on how to add graphical logo
- `ToggleOpactiy.sh`
- Selecting `zsh` now updates `.zprofile`
  - Thanks to `@jfabernathy` for finding it
- `docs/Keybinds.md` a layout of all the default keybinds
- Option for event drive disable of eDP-1 on lid close
- `kitty.conf` and `ghostty/config` are now saved to `UserConfigs` directory
- `qs-hyprview` an alternative to quickshell `overview`
- `select-hyprview-layout.sh`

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
- `OMZ`themes changed. `copy.sh` checks and downloads them
- `copy.sh` didn't replace LUA system files when already in LUA workflow
- Duplicate waybars on Debian Forky+
- `Float-all-windows.sh` in LUA mode no toggles float/tiled
- Typo in change starship prompt menu
- Extra `read` in `build-awww.sh`
- `Toggle-Active-Windown-Audio.sh`
- `Tak0-Per-Window-Switch.sh` for LUA workflow
- `ToggleOpactiy.sh` in LUA workflow
- `ChangeBlue.sh` in LUA workflow need `-r` flag
- Fixed 2nd issue in yazi
- ENV variables not set in LUA workflow
- Logout session not working in LUA workflow
- `togglesplit` in LUA workflow
- Waybar doesn't restart after Dark/Light theme in Debian
  - Thanks to @tomirgang for the fix
- Not all waybar clocks togggled from 12hr/24hr correctly
  - Thanks to @tomirgang for the fix
- `hyprpolkitagent` fails to start at login
- Fixed `ChangeBlur.sh` to be compatible with LUA workflow
- Waybar fix caused two waybars to start in Debian. Fixed the fix
- waybar startup delayed in Fedora when not using `hyprland-uwsm` session
- Updated startup sequence, wallpaper, theme scripts to remove waybar startup delays
- Default LUA startup file updated to match Hyprlang changes made for waybar
- LUA migration script properly edits `~/.config/hypr/UserConfigs/monitors.lua`
- LUA migration script failed to translate disabled monitors to LUA format
- Fixed `Spring-Curves.lua`
- Fixed `RainbowBorders` script to work with LUA config
- Fixed lua migrate script to force uppercase `SHIFT`
- Duplicate keybinds
- `copy.sh` was ovewritting sddm background and wallpaper
- Background image in rofi didn't get updated in LUA workflow
- Some animation bezier values out-of-range

## Updated:

- Added bottom margin to `nwg-dock-hyprland`
- `nwg-displays` removed add `Edit monitor config` in quick settings
- Yazi config to support new APIs in current version
- Layout menu has current bindings for each layout
- Shortened `waybar` startup time
- `copy.sh`
- Moved `qs-hyprview` to `alt - tab`
- `copy.sh` to not overwrite all configs on update
- Quick Settings menu into submenus and quick links
- Added script to toggle `qs-hyprview`
- Quickshell config files now compatible with all debian versions
- QuickShell config files were blocked on Trixie
- QuickShell overview to current version

## Changed:

## v2.3.25

## Fixed

- Pane selection bindings fail in lua configuration
- duplicate bindings for terminal
- Created wrapper script for `thunar`
- keybindings in scrolling layout
- `copy.sh` not copying all lua files
- `WallpaperEffects.sh` in lua config it changed theme not just wallpaper
- system keybinds in LUA config
- handling of SUPER-Q close active in LUA config
- keybinds handingling in LUA config
- wallpaper effects it would not restore original wallpaper
- wallpaper selector it was resetting waybar style sheet
- Layout code refactor
  - Thanks to `@aki` for finding and reporting this issue
- WIP: Fixing icon spacing issues in Waybar
- Waybar would start then be restarted at login
- LUA: `QT_STYLE_OVERRIDE` in LUA was hard coded to `kvantum`
- LUA: Fixed `LuaAutoReload.sh` wasn't activating changes on save
- LUA: `lua_user_overides.lua` wasn't loading `system_keybinds.lua`
- `xdg-desktop-portal-hyprland` shows failed after CachyOS update
- NVIDIA Hybrid laptops have issues with cursors and GDM
- Dynamic wallpaper is now also per monitor

## Fixed:

- Disabled LayerRule for swaync
- WindowRule for `qcalculate-gtk`
- Hybrid NVIDIA cursor handoff improvements

## Added:

- Check for existing `KoolDots` installations
- Rofi menu to select starship prompt
- `config/rofi/config-layout.rasi` menu for Change Layout menu
- `.config/hypr/scripts/kooldots-add-ssh-agent.sh`
- Sample `starship` config files
- Migrated animation files from hyprlang to lua
- Launch scripts for `$term` and `$files`
- Added the additional LUA UserConfig files
- Migration to LUA script will migrate UserConfigs to LUA format
- Keybind `SUPER + ALT + F` to maximize window in `scrolling` layout
- Keybind `SUPER+R` to toggle column widths in `scrolling` layout
- Sample LUA workspace rules for setting layout per monitor/workspace
- Sample `hyprlang` (.conf) versions also
- Menu item in Quick settings, (SUPERSHIFT + E) to set Hyprlock background
- Dark / Light theme toggle is now persistant — `config/hypr/scripts/DarkLight.sh`

## Updated:

- Moved `UserScripts/Wallpaper*.sh` and `ZshChangeTheme.sh` to `$scriptsdir`
- Archived `UserScripts/Tak0-Autodispatch`
- Reset binding for fullscreen and maximize
- Enabled 12 min timer on turning off monitor
- Changed `$HOME` to `${XDG_CONFIG_HOME:$HOME}`

---

- `Hyprlock.conf` and `Hyprlock-1080.conf` were removed, re-added

## v2.3.24

## Fixed:

- `awww` default didn't work for wide screen monitors
  - Thanks to **CateDesu** for finding issue & correct parameters
- After LUA migration
- `cava` colors reloaded dynamically with wallpaper change
- Updated `initial-boot.sh` to set `prefer-dark`
- Added script `scripts/DisableWaybarService.sh`
- `scripts/lib_copy.sh` wasn't preserving `UserConfigs` dir
- Bad import path in `.config/waybar/style/ML4W/glass.css` file
- Migration script didn't properly create the `system_settings.lua` file
- Logout is NixOS — `Logout.sh`
- Removed sleep statments from startup to trim login time
- Network icon on waybar invisible
- NixOS waybar issues — `install.sh`, `Refresh.sh`
- Parser for `UserConfigs` mistook border size 1 as as true/false value
- `UserConfigs/user_decorations.lua` was not being imported correctly
- My custom keybinds were included in defaults by mistake
- Theme by wallpaper and global theme — `Wallust-Chrome-Fustion.css`
- Migrate-hypr-to-lua to lua script
- Sourcing of `UserConfig/user_keybinds.lua`
- Duplicate import of keybinds — `Kool_Quick_Settings.sh`
- MonitorProfile for `eDP-1-disable.lua` incorrect
- `copy.sh`
- `scrpts/migrate-hypr-to-lua.sh`
- `DropDownterminal`
- logout keybinding and logout from menu not working in LUA config
- logic issue in migration script
- Updated description for logout/exit keybinding
- Improved migration process to properly backup and move the .lua files
- `JavaManger.sh` field width cut off JDK version
- `Tak0-Autodispatch.sh`
- `Tak0-Per-Window-Switch.sh`
- Incorrect XDGDATA dirs for flatpak
- `Gamemode.sh`
- `Float-all-windows.sh`
- `MonitorProfiles.sh` script to work with LUA or HYPRLANG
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
- `ExternalBrightness.sh`
  - Taken from code modified by `@RAH-iĐ905`

## Added:

- System menu item to toggle 12/24hr waybar clock
- `yazi` config to `copy.sh`
- Waybar widget for layouts
- Created helper lua modules for `UserConfigs` lua files
- `SUPERCTRL + G` for ghostty theme selector
- Kitty theme selector to `Kool_Quick_Settings` to match entry for ghostty
- `.luarc.jsonc` and `hl.meta.lua`
  - Thank you @Tony,btw for the latter
- This will get rid of `function not defined` errors in Editor LSP's that support LUA
- And provide fuction info as well with properly configured editors
- support for `$VISUAL` editor
- Setting the env variable to your GUI editor will override `$EDITOR`
- You can use `neovide`, `code/codium`. `geany`, `emacs` etc
- Providing a richer environment, and faster
- Created a `keybind_helpers.lua` file
- Edited `keybinds.lua` to make it easier to understand and edit
- `Javamanger.sh`
- helper script `logout.sh` to call `hyprshutdown`
- menu option for `LayerRules` in Quick settings menu

## Removed:

- "-config-v3.conf" files for `WindowRules.conf/lua`, `LayerRules.conf/lua`
- Hard-coded rofi terminal overrides in theme configs — `themes/KooL_dwm.rasi`
  - Thanks to [@TeaJhay](https://github.com/TeaJhay) for finding this

## Misc:

- Started planning changes to Wallust code to support v4.0
- `wallust v4.0.0` isn't backward compatible
- There seem to be more options but the color palletes are worse IMO
- Suggest current users ping wallust to v3.5.2

## Lua migration related:

- Improved move/resize and window swapping using native calls
  - Thanks to `TheAhumMaitra`
- Moved layer rules to own file `LayerRules.conf`
  - Thanks `TheAhumMaitra` for the additional rules
- Began Migration process to LUA — `scripts/migrate-hypr-to-lua.sh`
- Making `Kool_Quick_Settings.sh` script LUA/HYPRLANG aware
- Broke out the `hypr/configs` and `hypr/UserConfig` LUA files
- Added project header to all .LUA files
- Updated keybinds parser to support LUA
- Fixed resize by keybind, SUPERSHIFT= + Arrow keys
- Then modified that script to support mouse resize

## v2.3.23

- Changed `whiptail` GUI to dark colors
- Added more icons to `ModulesWorkpaces`
- Removed `vfr` and `psuedotile` from hyprland settings
- `OverviewToggle.sh` wasn't checking properly for quickshell service
  - Found by `@TeaJhay`
- Minimum Hyprland version is now v0.54.x
- Added check for `kde-polkit`
- Added `.config/hyprland/scripts/Polkit-Diag.sh`
- Fixed syntax errors in a few waybar CSS files
- Updated `Keyhints.sh`
- Fixed display order for layout change binding
- Added doc on how get `ventoy` GUI to run properly
- Fixed issue with long pause starting lockscreen
- Changed `ERROR` to `NOTE` when first installing dotfiles
  - Thank you `@moukhtar22` for finding and reporting this
- Removed `grace` timeout from `hyprlock*.conf` files
- Fixed: Setting wallpaper per monitor on restore both has same wallpaper
- Added: Support for transistion effects with `awww`
- Added: `rofi-ssh-menu` `SUPER + S`
- Removed: Some leftover `Jakoolit` references
- Added: WindowRule and icon for `shelly` unified app installer for arch
- Added: WindowRule for `hyprwcenter` Audio control app
- Updated: Waybar CSS files to use `font-size 14px`
- Added: Script to disable Intel CPU Turbo feature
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
  - Thanks for support Kooldots!
- `SWWW` project is archived moving to `AWWW`
- Fixed: Long delay updating colors after wallpaper change
- Added more app icons for `WaybarWorkspaces`
- Fixed delay is `ScreenShot.sh` script
- Fixed delay in `Sounds.sh`
- Now uses `paplay` for sounds
- Rewrote core logic of `DropDownterminal.sh`
- Fixed `all float` toggle
- Fixed Package name for `waybar-weather`
- Added `scrolling` layout
- Added `monocle` layout
- Experimenting with some additional layerrules
- Improving wallpaper based theming
- Fixed several waybar style files with inconsitent colors
- Updated `ChangeLayout` script for scrolling
- Added two keybinds for scrolling layout as a start
- Updated `togglesplit` to `layoutmsg,togglesplit`
- Fixed many of the WALLUST based waybars color issues
- Kitty now has a "No color/no theme" option
- Updated the Headers in the scripts to KoolDots
- Added new Rofi themes: dwm Horizontal, dwm Vertical, TokyoNight
- Changed `fastfetch` dotfiles name to `KoolDots`
- ENVvariables file had both QT5CT and QT6CT variables

## v2.3.21

- Added script from `@ivy` and `@sl1ng` to toggle audio on active window — `Toggle-Active-Window-Audio.sh`
- Added check for Ubuntu v26.04 in startup
- Updated `waybar-weather`
- Updated look of `fastfetch` compact config file
- Fixed no tooltips when `waybar cava` running
  - Thank you Max Gangel for the fix!
- Added check for `rsync` in `copy.sh`
- Fixed two more style sheets with hardcoded colors that broke with global theme
- Fixed Window Rules for `zapzap`
- Added French Translations
  - Thanks @Loris383v
- Fixed `waybar-cava` starting many new processes
- Fixed setting SDDM/Wallpaper/Waybar defaults on update/installs
- Added WindowRule for proton-launcher games
- Added WindowRule for CachyOS Kernel Manager
- Added WindowRule for CachyOS Hello app
- Added WindowRule for CachyOS Package Installer app
- Added `Hyprshot` screenshot tool set to region capture — `hyprshot.sh`
- Fixed start CLI apps from rofi like `htop`, `btop` being started with `xterm`
- Added alternative `RainbowBorders-low-cpu.sh`
  - Based on code from `DemiGoD`
- Added 'TOP-ddubs-simple-bar'
- Fixed CSS formatting in `ML4W-Glass.css`
- Added keybind for "Static Rainbow border"
  - Thanks to `Goodborn` for the fix

## v2.3.20

- Bugfix release
- Fixed issue with express-update — `Tak0-Autodispatch.sh`
  - Thanks tak0dan

## v2.3.19

- 2026-01-20
- Fixed CSS to format the `custom/nightlight` module
- Fixed padding on some CSS files

- 2026-01-19
- Removed "Set wallpaper SDDM prompt"
- Fixed `Glass` style sheets

- 2026-01-16
- Added `Rainbow Borders sub memu`
  - Code provided by [brunoorsolon](https://github.com/brunoorsolon)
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
  - Thanks to @Arkboi for suggesting it

- 2026-01-11
- Improved `ML4W Glass` theme
- `copy.sh` is now more modular

- 2026-01-09
- Fixed: Keybind parser latency
- Added: `--express-update` to `copy.sh`

- 2026-01-08
- Fixed: MPRIS artwork in Sway notification center only 10 pixels
  - Thanks @godlyfas for fixing this
- Fixing scripts, from `TouchPad.sh` to `KillActiveProcess.sh`

- 2026-01-06
- Added Global Theme Changer
- Added "Glass Style" taken from `ML4W` dotfiles
  - Thanks [TheAhumMaitra](https://github.com/TheAhumMaitra)
- Fixed more WindowRules
- Fixed rofi themes to work with Theme changer
- Added `ghostty` terminal config file integrated with Themes
- The `COPR` repo for `wezterm` is also available

- 2026-01-04
- Fullscreen or maximized would exit using `ALT-TAB` (cycle next/bring-to-front)
  - User `GoodBorn` found this fix
- Added: modal rule so popup dialog, like `Save as` or `Open File` center and float by default

- 2026-01-01
- Added more blur and enabled xray
  - Thanks [TheAhumMaitra](https://github.com/TheAhumMaitra)

- 2025-12-31
- Fixed rule for `Gnome Calculator`
  - Thanks Warlord for finding/fixing that
- Fixed rule for `yad`
- `~/Pictures` now follows `XDG dir` vs. hard coded
  - Thanks for Jaël Champagne Gareau for the code
- Fixed `opache toggle`
- `Weather.py` and `Weather.sh` updated and improved
  - Thanks Lumethra
- Added network check to `WeatherWrap` script
  - Thanks Maximilian Zhu
- Added sample workspace rules to start apps on specific workspaces

- 2025-12-29
- Fixed pathing in Wallust script
  - Thanks [Lumethra](https://github.com/Lumethra)

— 2025-12-22

- Added: Optional keybinding to increment/decrement audio in 1% steps vs. 5%
  - Thanks [rgarofono](https://github.com/rgarofano) for the code
- Fixed: Switch Layout was looking in wrong location
- Fixed: SUPER - J/K not working in both `master` and `dwindle` layouts
  - Thanks [@suresh466](https://github.com/suresh466) for fixing it

## v2.3.18 — 2025-12-10

## FIXES:

- Updated: Made the WindowRules file for 0.53+ the default
- Fixed: Opacity for `vscode` configured multiple times
- Fixed: Quickshell `overview` not working, error "Quickshell or AGS not installed"
- Fixed: Waybar Modules, locale not included in clock format
  - Thanks to albersonmiranda for finding and fixing it
- Fixed: Not all waybars had `custom/nightlight`
- Fixed: `Weather.py` cache wasn't updating when UNITS changed from C to F
- Fixed: Wallpapers with periods in names truncated
  - PR: [#873](https://github.com/LinuxBeginnings/Hyprland-Dots/pull/873)
  - Thanks to @godlyfast for the fix
- Fixed: Overview Toggle keyind SUPER + A now properly detects QuickShell
- Fixed: `Super J/K` cycle next/prev weren't working in both master / dwindle
- Fixed: `Weather.py` one-off run
- Removed: `Hyprsunset` from status group
  - Credit: Alberson Miranda
- Added: more application icons for waybars
- `Weather.py` basically rewritten to improve look and functionality
  - Credit: Prabin Panta
  - Thanks the Jak team for the rewrite
- Fixed: Waybar
- Fixed: `GameMode.sh` to function consistently
- Updated: `WalllustSwww.sh` wallpaper path
- Corrected: Typo in Show Open Apps
- GameMode.sh / Refresh.sh
  - Issue: [#870](https://github.com/LinuxBeginnings/Hyprland-Dots/issues/870)

## CHANGES:

- ChangeLayout.sh continues to rebind dynamically when layouts are toggled
  - Credits: [Suresh Thagunna](https://github.com/suresh466)
- Startup config order
- Lock screen
- `UserConfigs/Startup_App.conf` is now sourced in `hyprland.conf`
- Some scripts weren't executable — `scripts/Battery.sh`, `scripts/OverviewToggle.sh`
- Updated: SWWW to v0.11.2
- Added: A message before installing wallpapers that some are AI generated or enhanced
- Changed: `/usr/bin/bash` to `/usr/bin/evn bash` for better portability
- Adjusted: Small change to `DropDownterminal.sh`

## FEATURES:

- Hyprsunset retains last state on/off
  - Credit: Alberson Miranda
- Fastfetch now displays the version of the Jak Dotfiles
- `ChangeLayout.sh`
  - Credit: Suresh Thagunna
- RofiBeats dynamic music system added
- Binds now include descriptions
- Add new laptop gesture for zoom system

Contributors:

- Alberson Miranda
- TheAhumMaitra
- Prabin Panta
- Suresh Thagunna
- @goldlyfast

## October 2025

### ⌨️ Keybinds

- Convert Hyprland keybinds to description form (`bindd`, `bindld`, `binded`, `bindmd`, `bindlnd`) in `config/hypr/...`
- Add concise descriptions for each keybind; keep the name "powermenu"
- Update `KeyBinds.sh` to parse and display descriptions as MODS+KEY — DESCRIPTION — DISPATCHER [PARAMS]

### 🐛 Fixes

- Updated `/bin/bash` to `/usr/bin/env bash`
- Correct `windowrule` syntax error
- Ensure wallpaper selector applies wallpaper to SDDM
- Update theme colors when a new wallpaper is selected

### 🖥️ Jak dotfiles version now in `fastfetch` output.

### 🌦️ Weather.py

- 2nd Weather.py Update by prabinpanta0
- ♻️ Substantial rewrite
- ✨ New unified weather entrypoint (`weatherWrap.sh`)
- 🔒 Automatic weather updates before screen lock
- 🚀 Weather cache initialization at session startup
- 🛡️ Enhanced error handling and fallback mechanisms
- 📍 Automatic location detection via IP geolocation
- 🎨 Improved weather condition mapping and JSON output

### 🖥️ Support for debian and ubuntu installs

- Providing they are using Hyprland 0.51.1 or greater

### 🖥️ Drop-down terminal

- 🔧 Start on login via `TerminalDropDown.sh` so first invocation works
- 🐱 Use Kitty explicitly instead of `$TERM` for consistent behavior

### 🌇 HyprSunset

- 🔧 Available from waybar or`SUPER + N`

### 🖱️ Gestures

- 🔧 Updated to accommodate Hyprland 0.5x changes

### 👥 Contributors

- [prabinpanta0](https://github.com/prabinpanta0)
- [CharlyMH](https://github.com/CharlyMH)
- [ndeekshith](https://github.com/ndeekshith)
- [SherLock707](https://github.com/SherLock707)
- [SVIGHNESH](https://github.com/SVIGHNESH)

If you have any questions, feel free to contact via
[GitHub Discussions](https://github.com/LinuxBeginnings/Hyprland-Dots/discussions) or
[Through Discord Server](https://discord.gg/kool-tech-world)
