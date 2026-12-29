// Wlogout Theme Selection Popup Panel
// Provides visual preview cards for wlogout theme presets with Wallust theming.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

PanelWindow {
    id: panel

    property Theme theme: null
    property bool shown: false

    readonly property string configHome: {
        var xdg = Quickshell.env("XDG_CONFIG_HOME");
        if (xdg) return xdg;
        var home = Quickshell.env("HOME");
        return (home ? home : "") + "/.config";
    }

    readonly property string applyScript: configHome + "/hypr/scripts/RofiWlogoutTheme.sh"
    readonly property string previewScript: configHome + "/hypr/scripts/Wlogout.sh"
    readonly property string activeThemeFile: configHome + "/wlogout/.current_theme"

    property string activeTheme: "default"
    property int selectedIndex: 0

    property var basePresets: [
        { "id": "default", "title": "Default (KoolDots)", "subtitle": "Dynamic Wallust glass styling & responsive pill buttons", "icon": "💫" },
        { "id": "sekiro", "title": "Sekiro (Sumi-e Crimson)", "subtitle": "Japanese ink brush aesthetic with crimson accents", "icon": "⚔️" },
        { "id": "silvia", "title": "Silvia (Sakura Pink)", "subtitle": "Sakura pink connected horizontal dock & vector icons", "icon": "🌸" },
        { "id": "kurenai", "title": "Kurenai (Crimson Sakura)", "subtitle": "Deep crimson sakura blossom layout", "icon": "🍁" },
        { "id": "fuji", "title": "Fuji (Mount Fuji & Torii)", "subtitle": "Mount Fuji & Torii gate backdrop with grid overlay", "icon": "⛩️" },
        { "id": "hadi493", "title": "Hadi493 (Catppuccin Mocha)", "subtitle": "Clean Catppuccin Mocha palette with minimal icons", "icon": "✨" },
        { "id": "BlueBerries", "title": "BlueBerries (Wildberries)", "subtitle": "Modern berry blue gradient and circular button dock", "icon": "🫐" }
    ]

    property var customPresets: []

    readonly property var allPresets: {
        var list = [];
        for (var i = 0; i < basePresets.length; i++) {
            list.push(basePresets[i]);
        }
        for (var j = 0; j < customPresets.length; j++) {
            list.push(customPresets[j]);
        }
        return list;
    }

    visible: true
    color: "transparent"
    exclusiveZone: 0
    anchors.top: true
    anchors.left: true
    anchors.right: shown
    anchors.bottom: shown
    implicitWidth: shown ? 0 : 1
    implicitHeight: shown ? 0 : 1

    WlrLayershell.layer: shown ? WlrLayer.Overlay : WlrLayer.Background
    WlrLayershell.namespace: "quickshell:wlogout-theme"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onShownChanged: {
        if (shown) {
            refreshState();
            card.forceActiveFocus();
        }
    }

    function refreshState() {
        discoverProcess.running = true;
        readActiveThemeProcess.running = true;
    }

    function applyTheme(presetId) {
        if (!presetId) return;
        applyProcess.command = [panel.applyScript, "--silent", "--theme", presetId];
        applyProcess.running = true;
        panel.activeTheme = presetId;
        panel.shown = false;
    }

    function backupConfig() {
        backupProcess.command = [panel.applyScript, "--backup"];
        backupProcess.running = true;
    }

    function previewWlogout() {
        previewProcess.command = [panel.previewScript];
        previewProcess.running = true;
    }

    // Dismiss when clicking background overlay
    MouseArea {
        anchors.fill: parent
        visible: panel.shown
        onClicked: panel.shown = false
    }

    // Modal Card Window
    Item {
        id: cardHost
        anchors.centerIn: parent
        width: 620
        height: 620
        visible: panel.shown

        // Drop shadow
        Rectangle {
            anchors.fill: card
            anchors.topMargin: 8
            anchors.leftMargin: 2
            anchors.rightMargin: 2
            radius: 16
            color: "#000000"
            opacity: 0.45
        }

        Rectangle {
            id: card
            anchors.fill: parent
            radius: 14
            color: panel.theme ? panel.theme.bg : "#161618"
            border.width: 1
            border.color: panel.theme ? panel.theme.border : "#35353d"
            clip: true
            focus: panel.shown

            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    panel.shown = false;
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Up) {
                    if (panel.selectedIndex > 0) {
                        panel.selectedIndex--;
                        presetList.positionViewAtIndex(panel.selectedIndex, ListView.Contain);
                    }
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Down) {
                    if (panel.selectedIndex < panel.allPresets.length - 1) {
                        panel.selectedIndex++;
                        presetList.positionViewAtIndex(panel.selectedIndex, ListView.Contain);
                    }
                    event.accepted = true;
                    return;
                }
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (panel.selectedIndex >= 0 && panel.selectedIndex < panel.allPresets.length) {
                        panel.applyTheme(panel.allPresets[panel.selectedIndex].id);
                    }
                    event.accepted = true;
                    return;
                }
                if (event.modifiers & Qt.ControlModifier) {
                    if (event.key === Qt.Key_P) {
                        panel.previewWlogout();
                        event.accepted = true;
                        return;
                    }
                    if (event.key === Qt.Key_B) {
                        panel.backupConfig();
                        event.accepted = true;
                        return;
                    }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                // Header Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Rectangle {
                        width: 38
                        height: 38
                        radius: 19
                        color: panel.theme ? panel.theme.surfaceAlt : "#26262e"
                        border.width: 1
                        border.color: panel.theme ? panel.theme.accent : "#cba6f7"

                        Text {
                            anchors.centerIn: parent
                            text: "󰐥"
                            font.family: panel.theme ? panel.theme.iconFont : "sans-serif"
                            font.pixelSize: 18
                            color: panel.theme ? panel.theme.accent : "#cba6f7"
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        RowLayout {
                            spacing: 8
                            Text {
                                text: "Wlogout Theme Presets"
                                font.family: panel.theme ? panel.theme.fontFamily : "sans-serif"
                                font.pixelSize: 16
                                font.bold: true
                                color: panel.theme ? panel.theme.text : "#ffffff"
                            }
                            Rectangle {
                                implicitWidth: activeBadge.implicitWidth + 12
                                implicitHeight: 18
                                radius: 9
                                color: panel.theme ? panel.theme.surfaceAlt : "#222228"
                                border.width: 1
                                border.color: panel.theme ? panel.theme.border : "#35353d"

                                Text {
                                    id: activeBadge
                                    anchors.centerIn: parent
                                    text: "Active: " + panel.activeTheme
                                    font.pixelSize: 10
                                    font.bold: true
                                    color: panel.theme ? panel.theme.accent : "#cba6f7"
                                }
                            }
                        }

                        Text {
                            text: "Select a visual layout preset or power menu style to apply."
                            font.family: panel.theme ? panel.theme.fontFamily : "sans-serif"
                            font.pixelSize: 11
                            color: panel.theme ? panel.theme.muted : "#888888"
                        }
                    }

                    // Close Button
                    Rectangle {
                        width: 28
                        height: 28
                        radius: 14
                        color: closeMouse.containsMouse ? (panel.theme ? panel.theme.hover : "#2c2c34") : "transparent"
                        border.width: 1
                        border.color: panel.theme ? panel.theme.border : "#35353d"

                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            font.pixelSize: 11
                            color: panel.theme ? panel.theme.text : "#ffffff"
                        }

                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.shown = false
                        }
                    }
                }

                // Divider
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: panel.theme ? panel.theme.border : "#303036"
                }

                // Preset Cards List
                ListView {
                    id: presetList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: panel.allPresets

                    delegate: Rectangle {
                        id: itemCard
                        required property int index
                        required property var modelData

                        width: presetList.width
                        implicitHeight: 52
                        radius: 8
                        color: {
                            if (panel.selectedIndex === itemCard.index) {
                                return panel.theme ? panel.theme.surfaceAlt : "#2c2c34";
                            }
                            if (cardMouse.containsMouse) {
                                return panel.theme ? panel.theme.hover : "#26262a";
                            }
                            return panel.theme ? panel.theme.surface : "#1c1c20";
                        }
                        border.width: (panel.activeTheme === itemCard.modelData.id || panel.selectedIndex === itemCard.index) ? 1.5 : 1
                        border.color: {
                            if (panel.activeTheme === itemCard.modelData.id) {
                                return panel.theme ? panel.theme.accent : "#cba6f7";
                            }
                            if (panel.selectedIndex === itemCard.index) {
                                return panel.theme ? panel.theme.info : "#89b4fa";
                            }
                            return panel.theme ? panel.theme.border : "#303036";
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 12

                            Text {
                                text: itemCard.modelData.icon || "🎨"
                                font.pixelSize: 20
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                RowLayout {
                                    spacing: 8
                                    Text {
                                        text: itemCard.modelData.title
                                        font.family: panel.theme ? panel.theme.fontFamily : "sans-serif"
                                        font.pixelSize: 12
                                        font.bold: true
                                        color: panel.theme ? panel.theme.text : "#ffffff"
                                    }

                                    Rectangle {
                                        visible: panel.activeTheme === itemCard.modelData.id
                                        implicitWidth: curText.implicitWidth + 8
                                        implicitHeight: 16
                                        radius: 8
                                        color: panel.theme ? panel.theme.accent : "#cba6f7"

                                        Text {
                                            id: curText
                                            anchors.centerIn: parent
                                            text: "Current"
                                            font.pixelSize: 9
                                            font.bold: true
                                            color: panel.theme ? panel.theme.accentInk : "#111111"
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: itemCard.modelData.subtitle
                                    font.family: panel.theme ? panel.theme.fontFamily : "sans-serif"
                                    font.pixelSize: 10
                                    color: panel.theme ? panel.theme.muted : "#888888"
                                    elide: Text.ElideRight
                                }
                            }

                            Text {
                                text: panel.activeTheme === itemCard.modelData.id ? "✓" : "→"
                                font.pixelSize: 12
                                font.bold: true
                                color: panel.activeTheme === itemCard.modelData.id ? (panel.theme ? panel.theme.accent : "#cba6f7") : (panel.theme ? panel.theme.muted : "#666666")
                            }
                        }

                        MouseArea {
                            id: cardMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                panel.selectedIndex = itemCard.index;
                                panel.applyTheme(itemCard.modelData.id);
                            }
                        }
                    }
                }

                // Footer Bar & Action Buttons
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    // Button: Preview Active Wlogout
                    Rectangle {
                        implicitWidth: prevText.implicitWidth + 24
                        implicitHeight: 32
                        radius: 6
                        color: prevMouse.containsMouse ? (panel.theme ? panel.theme.hover : "#2c2c34") : (panel.theme ? panel.theme.surface : "#222228")
                        border.width: 1
                        border.color: panel.theme ? panel.theme.border : "#35353d"

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text { text: "👁️"; font.pixelSize: 11 }
                            Text {
                                id: prevText
                                text: "Preview Wlogout"
                                font.pixelSize: 11
                                font.bold: true
                                color: panel.theme ? panel.theme.text : "#ffffff"
                            }
                        }

                        MouseArea {
                            id: prevMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.previewWlogout()
                        }
                    }

                    // Button: Backup Config
                    Rectangle {
                        implicitWidth: backText.implicitWidth + 24
                        implicitHeight: 32
                        radius: 6
                        color: backMouse.containsMouse ? (panel.theme ? panel.theme.hover : "#2c2c34") : (panel.theme ? panel.theme.surface : "#222228")
                        border.width: 1
                        border.color: panel.theme ? panel.theme.border : "#35353d"

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text { text: "💾"; font.pixelSize: 11 }
                            Text {
                                id: backText
                                text: "Backup Config"
                                font.pixelSize: 11
                                font.bold: true
                                color: panel.theme ? panel.theme.text : "#ffffff"
                            }
                        }

                        MouseArea {
                            id: backMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.backupConfig()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Button: Close
                    Rectangle {
                        implicitWidth: closeBtnText.implicitWidth + 20
                        implicitHeight: 32
                        radius: 6
                        color: closeBtnMouse.containsMouse ? (panel.theme ? panel.theme.hover : "#2c2c34") : (panel.theme ? panel.theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: panel.theme ? panel.theme.border : "#35353d"

                        Text {
                            id: closeBtnText
                            anchors.centerIn: parent
                            text: "Close"
                            font.pixelSize: 11
                            color: panel.theme ? panel.theme.muted : "#aaaaaa"
                        }

                        MouseArea {
                            id: closeBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.shown = false
                        }
                    }
                }

                // Key Hints
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "↑/↓ select   ·   Enter apply   ·   Ctrl+P preview   ·   Ctrl+B backup   ·   Esc close"
                    font.family: panel.theme ? panel.theme.fontFamily : "sans-serif"
                    font.pixelSize: 10
                    color: panel.theme ? panel.theme.muted : "#777777"
                }
            }
        }
    }

    // Backend Execution Processes
    Process {
        id: readActiveThemeProcess
        command: ["bash", "-c", "cat \"$1\" 2>/dev/null || echo \"default\"", "_", panel.activeThemeFile]
        stdout: StdioCollector {
            onStreamFinished: {
                var t = text.trim();
                if (t.length > 0) {
                    panel.activeTheme = t;
                    for (var i = 0; i < panel.allPresets.length; i++) {
                        if (panel.allPresets[i].id === t) {
                            panel.selectedIndex = i;
                            break;
                        }
                    }
                }
            }
        }
    }

    Process {
        id: discoverProcess
        command: [
            "python3", "-c",
            "import os, json, sys\n"
            + "cfg_home = os.environ.get('XDG_CONFIG_HOME') or os.path.expanduser('~/.config')\n"
            + "themes_dir = os.path.join(cfg_home, 'wlogout', 'themes')\n"
            + "out = []\n"
            + "known = {'default', 'sekiro', 'silvia', 'kurenai', 'fuji', 'hadi493', 'BlueBerries', 'user_backup'}\n"
            + "if os.path.isdir(themes_dir):\n"
            + "    for entry in sorted(os.listdir(themes_dir)):\n"
            + "        p = os.path.join(themes_dir, entry)\n"
            + "        if os.path.isdir(p) and entry not in known:\n"
            + "            out.append({'id': entry, 'title': entry, 'subtitle': 'Custom user theme preset', 'icon': '🎨'})\n"
            + "backup_path = os.path.join(themes_dir, 'user_backup')\n"
            + "if os.path.isdir(backup_path):\n"
            + "    out.append({'id': 'user_backup', 'title': 'Restore User Backup', 'subtitle': 'Restores previous saved wlogout configuration', 'icon': '⏮️'})\n"
            + "print(json.dumps(out))\n"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    panel.customPresets = JSON.parse(text.trim());
                } catch (e) {}
            }
        }
    }

    Process {
        id: applyProcess
    }

    Process {
        id: backupProcess
    }

    Process {
        id: previewProcess
    }
}
