// Wlogout Theme selection applet root.
//
// Start:   quickshell -p ~/.config/quickshell/wlogout-theme
// Toggle:  ~/.config/hypr/scripts/QsWlogoutTheme.sh toggle
//
// IPC (used by QsWlogoutTheme.sh and available for keybinds):
//   quickshell ipc -p ~/.config/quickshell/wlogout-theme \
//       call wlogout-theme toggle|open|close|isOpen|ready|refresh

import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: shell

    Theme {
        id: theme
    }

    // Dynamic Wallust palette watchers
    FileView {
        id: paletteColors
        path: theme.paletteFile
        watchChanges: true
        onTextChanged: theme.applyPaletteCss(paletteColors.text())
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
    }

    IpcHandler {
        target: "wlogout-theme"

        function toggle(): void {
            panel.shown = !panel.shown;
        }

        function open(): void {
            panel.shown = true;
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

        function refresh(): void {
            panel.refreshState();
        }
    }
}
