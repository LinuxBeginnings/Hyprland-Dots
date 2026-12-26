// Calculator applet root.
//
// Start:   quickshell -p ~/.config/quickshell/calculator
// Toggle:  ~/.config/hypr/scripts/QsCalculator.sh toggle
//
// IPC (used by QsCalculator.sh and available for keybinds):
//   quickshell ipc -p ~/.config/quickshell/calculator \
//       call calculator toggle|open|close|isOpen|ready|setTheme
//
// The theme mode ("wallust" or "catppuccin") is saved to
// ~/.config/quickshell/calculator-state.json so it survives restarts.
// Default is "wallust" (system theme).

import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: shell

    Theme {
        id: theme

        onModeChanged2: shell.persistTheme()
    }

    // Wallust output: the Waybar palette has the full theme, the quickshell
    // roles file is the fallback. Both are watched so a theme change repaints
    // the panel in place.
    // FileView exposes the contents through text(), not a text property.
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

    // Saved theme choice.
    FileView {
        id: stateFile
        path: theme.stateFile
        watchChanges: false
        onTextChanged: shell.loadState(stateFile.text())
    }

    Process {
        id: stateWriter
    }

    function loadState(text) {
        if (!text) return;
        var state = null;
        try {
            state = JSON.parse(text);
        } catch (error) {
            return;
        }
        if (!state) return;
        if (state.theme === "catppuccin" || state.theme === "wallust") {
            // Set the mode without re-saving what was just read.
            theme.mode = state.theme;
            theme.rebuild();
        }
    }

    function persistTheme() {
        stateWriter.command = [
            "bash", "-c",
            "mkdir -p \"$(dirname \"$2\")\" && printf '%s\\n' \"$1\" > \"$2\"",
            "_", JSON.stringify({ theme: theme.mode }), theme.stateFile
        ];
        stateWriter.running = true;
    }

    Panel {
        id: panel
        theme: theme
    }

    IpcHandler {
        target: "calculator"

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

        function setTheme(mode: string): void {
            theme.setMode(mode);
        }
    }
}
