// Centralized Help Service for KoolDots Control Center
// Provides page-level overviews, section details, syntax guides, and examples.

import QtQuick

Item {
    id: helpService

    property string activeTopic: "home"
    property string activeSubtopic: "overview"

    readonly property var topics: ({
        "home": {
            "title": "KoolDots Control Center",
            "file": "Control Center Dashboard",
            "summary": "Unified graphical management suite for your KoolDots Hyprland configuration.",
            "description": "Welcome to KoolDots Control Center! This application manages all your personal customizations in ~/.config/hypr/UserConfigs/ and provides quick access to system toggles, display profiles, SDDM wallpaper, Hyprlock background, and Wlogout theme styling. All modifications are validated before saving, with automated backups and instant revert options."
        },
        "keybinds": {
            "title": "Keybindings Manager",
            "file": "~/.config/hypr/UserConfigs/user_keybinds.lua",
            "summary": "Inspect, remap, customize, and clone keyboard shortcuts.",
            "description": "KoolDots separates keyboard shortcuts into System binds (~/.config/hypr/configs/system_keybinds.lua) and User Defined binds (~/.config/hypr/UserConfigs/user_keybinds.lua).\n\n• Rebinding rule: To replace an existing shortcut, unbind() it first, then bind() the replacement.\n• Pre-flight validation: Every edit is verified for correct Lua syntax and chord collision (duplicate bindings) before applying.\n• In-process closures: Compositor actions (killactive, togglefloating) run inside Hyprland's Lua VM for maximum performance."
        },
        "window_rules": {
            "title": "Window & Layer Rules",
            "file": "~/.config/hypr/UserConfigs/user_window_rules.lua",
            "summary": "Configure window floating, dimensions, opacity, positioning, and tags.",
            "description": "Window rules let you control how applications behave when launched. Rules match windows using regex on class, title, or tags.\n\n• Common actions: float = true, center = true, size = '800 600', opacity = 0.95.\n• Class discovery: Run 'hyprctl activewindow' in a terminal to inspect the class and title of any running window.\n• Validation: Syntax and regex validity are tested before applying to prevent compositor startup hangs."
        },
        "startup": {
            "title": "Startup Applications",
            "file": "~/.config/hypr/UserConfigs/user_startup.lua",
            "summary": "Manage background applets, daemons, and autostart scripts.",
            "description": "Commands defined here run once when starting your Hyprland session via the exec_once() helper.\n\n• Session locks: Uses marker files in /tmp so reloading Hyprland configuration does not spawn duplicate app instances.\n• Diagnostics: Logs for each startup process are saved to /tmp/hypr-lua-user-startup-<cmd>.log."
        },
        "settings": {
            "title": "Settings & Appearance",
            "file": "~/.config/hypr/lua/ (defaults) → ~/.config/hypr/UserConfigs/ (overrides)",
            "summary": "Every option KoolDots ships, merged with your overrides.",
            "description": "This page lists the complete set of options, not just the ones you have changed.\n\n• Defaults are read from ~/.config/hypr/lua/settings.lua, decorations.lua and animations.lua.\n• Your overrides are read from the matching file in UserConfigs/.\n• A value that differs from the shipped default is tagged 'modified' and can be reset with the ↺ button.\n• Apply writes only the changed values into a managed block at the end of the target file, validates it with luac, backs up the file and reloads Hyprland.\n• Deleting the managed block by hand returns every value in that file to the shipped defaults."
        },
        "toggles": {
            "title": "Quick Toggles Switchboard",
            "file": "Kool Quick Settings & Environmental Toggles",
            "summary": "Fast toggles for desktop utilities and visual modes.",
            "description": "Switch between configuration presets without opening text files:\n\n• Waybar Weather Units: Toggle Celsius (°C) and Fahrenheit (°F).\n• Waybar Clock: Switch between 12-hour and 24-hour time.\n• Game Mode: Instantly disable blur, rounding, and animations to maximize FPS.\n• Window Wobble: Toggle live window transformation physics.\n• Screen Auto-Rotation: Freeze or resume rotation on convertibles (Yoga); hidden until it is enabled.\n• Rainbow Borders: Cycle border styles (Off, Original, Wallust, Gradient Flow).\n• Hyprland Update Banner: Hide or show the new-version banner.\n• Hyprland Support Request: Hide or show the request for support."
        },
        "themes": {
            "title": "Themes & Wallpaper",
            "file": "Wallust Global Themes, Rofi, Terminal, Shell & Screen Styling",
            "summary": "Manage global Wallust palettes, Rofi, terminals, Oh-My-Zsh, and wallpapers.",
            "description": "Customize your desktop appearance and application themes from one place:\n\n• Global Theme: Apply a Wallust global color scheme across Waybar, Rofi, Hyprland, and terminals, or follow the current wallpaper.\n• Rofi Theme: Switch Rofi launcher layout and styling presets.\n• Terminal & Shell Themes: Switch Kitty, Ghostty, Witty, Foot, and Oh-My-Zsh themes, edit terminal configs in your default editor ($VISUAL / $EDITOR / nano), and manage the Foot server.\n• Desktop Wallpaper: Browse and apply a new desktop background wallpaper.\n• SDDM Wallpaper: Update the login screen background.\n• Hyprlock Screen: Update the lock screen background.\n• Wlogout Theme: Choose power menu layout and icon style preset."
        },
        "monitors": {
            "title": "Monitors & Display Profiles",
            "file": "~/.config/hypr/UserConfigs/monitors.lua",
            "summary": "Manage multi-monitor arrangements, resolutions, refresh rates, and profiles.",
            "description": "KoolDots identifies monitors by hardware device and vendor rather than port order, ensuring layouts survive reboots and docking stations.\n\n• DisplayProfile: Save current screen arrangement into named profiles (e.g. Work, Mobile, Home).\n• Clamshell mode: Automatically switches off internal laptop screen when external displays are active."
        },
        "waybar": {
            "title": "Waybar Visual Layout Editor",
            "file": "~/.config/hypr/waybar/configs/ (Active Config)",
            "summary": "Visual 3-column arranger for Waybar modules with live layout preview and syntax checks.",
            "description": "Customize your Waybar status bar visually across Start (Left), Center, and End (Right) positions:\n\n• Protected System Presets: Default system configurations are protected from unintended overwrites. Editing a system preset automatically clones it.\n• Clone Numbering: Cloned configurations are named '[Custom-#]-<source_name>'. The '[Custom-#]' prefix ensures all your customized layouts are sorted together at the top of the menu. Re-cloning automatically increments the clone counter.\n• Module Reordering: Move modules within a column (▲/▼) or shift them across columns (←/→) to balance your bar.\n• Direct Editing in Default Editor: Click the edit icon () on any module row to open its definition in your default editor ($EDITOR), or click 'Open File in Editor' to open the entire layout file.\n• Pre-flight Syntax Check: Every layout modification is validated before applying to ensure Waybar restarts cleanly without compositor glitches."
        }
    })

    // Per-subcategory Settings help. Every entry lists the file the section
    // writes to, which is the UserConfigs file the managed block lands in.
    readonly property var settingsSections: ({
        "input": {
            "title": "Input & Keyboard",
            "file": "~/.config/hypr/UserConfigs/user_settings.lua",
            "summary": "Keyboard layout, variants, repeat behaviour and pointer basics.",
            "description": "Defaults ship in ~/.config/hypr/lua/settings.lua. Edits here are written to user_settings.lua as overrides, so a reset returns the shipped value.\n\n• kb_layout accepts one layout or a comma list (e.g. \"us,fr\").\n• kb_options holds xkb options such as grp:alt_shift_toggle for layout switching.\n• follow_mouse: 0 = focus follows window, 1 = on mouse move, 2 = always under cursor."
        },
        "touchpad": {
            "title": "Touchpad & Mouse",
            "file": "~/.config/hypr/UserConfigs/user_settings.lua",
            "summary": "Touchpad gestures, tap-to-click, natural scrolling and tablet options.",
            "description": "Defaults ship in ~/.config/hypr/lua/settings.lua.\n\n• disable_while_typing is palm rejection.\n• clickfinger_behavior makes a two-finger click a right click.\n• Tablet settings only apply when a tablet is attached."
        },
        "gestures": {
            "title": "Gestures",
            "file": "~/.config/hypr/UserConfigs/user_settings.lua",
            "summary": "Workspace swipe distance, direction and thresholds.",
            "description": "Defaults ship in ~/.config/hypr/lua/settings.lua. The three- and four-finger actions themselves are registered in lua/settings.lua and are not editable here."
        },
        "decorations": {
            "title": "Decorations & Blur",
            "file": "~/.config/hypr/UserConfigs/user_decorations.lua",
            "summary": "Borders, gaps, opacity, shadows, rounding and the blur engine.",
            "description": "Defaults ship in ~/.config/hypr/lua/decorations.lua. Edits are written to user_decorations.lua, which is loaded after the defaults.\n\n• Blur variant is a Hyprland 0.57 option; on older builds it is ignored.\n• Border and shadow colours follow the Wallust palette and are shown read-only."
        },
        "wobble": {
            "title": "Wobble Physics",
            "file": "~/.config/hypr/UserConfigs/user_decorations.lua",
            "summary": "Window wobble toggle and its spring physics.",
            "description": "Hyprland 0.57 added decoration:wobble and ships it disabled. Raise stiffness to settle faster, lower damping to let it swing longer."
        },
        "animations": {
            "title": "Animations",
            "file": "~/.config/hypr/UserConfigs/user_animations.lua",
            "summary": "Select and apply animation presets from ~/.config/hypr/animations/.",
            "description": "Defaults ship in ~/.config/hypr/lua/animations.lua, which steps aside when user_animations.lua contains an active preset.\n\n• Select any preset from ~/.config/hypr/animations/ and click Apply (or double-click) to copy it into user_animations.lua and reload Hyprland.\n• You can also switch presets from the Rofi Animations menu (SUPER + SHIFT + A) or edit user_animations.lua directly."
        },
        "layout": {
            "title": "Layouts",
            "file": "~/.config/hypr/UserConfigs/user_settings.lua",
            "summary": "Active layout plus the dwindle, master and scrolling tunables.",
            "description": "Defaults ship in ~/.config/hypr/lua/settings.lua. Only the active layout's options have an effect; the others are kept so switching layout does not lose your tuning."
        },
        "misc": {
            "title": "Misc & Advanced",
            "file": "~/.config/hypr/UserConfigs/user_settings.lua",
            "summary": "Miscellaneous, bind behaviour, XWayland, render and cursor options.",
            "description": "Defaults ship in ~/.config/hypr/lua/settings.lua.\n\n• vrr: 0 off, 1 always, 2 on at fullscreen.\n• Cursor options cover Hyprcursor, warping and zoom.\n• Options a build does not have are ignored by Hyprland."
        },
        "defaults": {
            "title": "Default Applications",
            "file": "~/.config/hypr/UserConfigs/user_defaults.lua",
            "summary": "Default terminal, editors and file manager used by $term, $edit, $visual and $files.",
            "description": "These values are read by keybinds, rofi menus and Quick Settings. Edits are written to user_defaults.lua, which is sourced by lua/user_defaults.lua after its own defaults."
        },
        "env": {
            "title": "Environment",
            "file": "~/.config/hypr/UserConfigs/user_env.lua",
            "summary": "Session environment variables, shipped values merged with your own.",
            "description": "Every variable in effect is listed, not just the ones you changed.\n\n• Shipped values come from ~/.config/hypr/lua/env.lua and are tagged 'system'. The shipped file sets them on every start, so they have no switch: edit a value to take it over, and it is written to your file.\n• A line in user_env.lua is tagged 'user'. Its switch comments the line out, so the shipped value applies again; ↺ does the same and drops the entry.\n• Add Variable writes a new hl.env(\"NAME\", \"value\") line, and 🗑 removes one.\n• Apply writes your entries into a managed block at the end of user_env.lua, validates it, backs the file up and reloads Hyprland. The rest of the file, examples included, is left as it is.\n• Deleting the managed block by hand returns every variable to its shipped value.\n• DOTS_VERSION is read-only, and a value built from an expression such as KITTY_CONFIG_DIRECTORY is shown as it is written.\n• Most applications read these at launch, so log out and back in for a change to reach everything already running."
        }
    })

    function getHelp(topicKey, subtopicKey) {
        if (topicKey === "settings") {
            if (subtopicKey && helpService.settingsSections.hasOwnProperty(subtopicKey)) {
                var section = helpService.settingsSections[subtopicKey];
                return {
                    "title": section.title,
                    "file": section.file,
                    "summary": section.summary,
                    "description": section.description
                };
            }
            return helpService.topics["settings"];
        }
        if (helpService.topics.hasOwnProperty(topicKey)) {
            return helpService.topics[topicKey];
        }
        return helpService.topics["home"];
    }
}
