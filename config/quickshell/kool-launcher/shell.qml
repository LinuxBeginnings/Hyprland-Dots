// KoolDots Quickshell App Launcher (kool-launcher) root.
//
// Start:   quickshell -p ~/.config/quickshell/kool-launcher
// Toggle:  ~/.config/hypr/scripts/QsLauncher.sh toggle
//
// IPC (used by QsLauncher.sh and available for keybinds):
//   quickshell ipc -p ~/.config/quickshell/kool-launcher \
//       call kool-launcher toggle|open|openMode|openWith|close|isOpen|ready|setTheme|toggleTheme|refresh
//
// State (theme mode "wallust" or "catppuccin", plus MRU apps and commands) is
// persisted in ~/.config/quickshell/kool-launcher-state.json.

import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: shell

    Theme {
        id: theme

        onModeChanged2: backend.persistState()
    }

    Backend {
        id: backend
        theme: theme
    }

    // Wallust output: Waybar CSS palette has full colors; qml_color.json is fallback.
    // Watching paletteColors also refreshes the wallpaper preview when a new
    // wallpaper is applied.
    FileView {
        id: paletteColors
        path: theme.paletteFile
        watchChanges: true
        onTextChanged: {
            theme.applyPaletteCss(paletteColors.text());
            backend.refreshWallpaper();
        }
    }

    FileView {
        id: roleColors
        path: theme.jsonFile
        watchChanges: true
        onTextChanged: theme.applyJson(roleColors.text())
    }

    Panel {
        id: panel
        theme: theme
        backend: backend
        shown: Quickshell.env("KOOL_LAUNCHER_OPEN") === "1"
    }

    IpcHandler {
        target: "kool-launcher"

        function toggle(): void {
            if (panel.shown) {
                panel.shown = false;
            } else {
                panel.openWithMode("apps", "");
            }
        }

        function open(): void {
            panel.openWithMode("apps", "");
        }

        function openMode(mode: string): void {
            panel.openWithMode(mode, "");
        }

        function openWith(mode: string, query: string): void {
            panel.openWithMode(mode, query);
        }

        function close(): void {
            panel.shown = false;
        }

        function isOpen(): string {
            return panel.shown ? "1" : "0";
        }

        function ready(): string {
            return "1";
        }

        function setTheme(mode: string): void {
            theme.setMode(mode);
        }

        function toggleTheme(): void {
            theme.toggleMode();
        }

        function refresh(): void {
            backend.refreshAll();
        }
    }
}
