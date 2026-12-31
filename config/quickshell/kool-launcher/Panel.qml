// Main popup panel for KoolDots Quickshell App Launcher (kool-launcher).
// Modeled after KooL_style-6 with 3D bevels, multi-layered drop shadows,
// live wallpaper preview banner, search bar, mode buttons (apps, files, term,
// window), directory navigation bar, and Catppuccin theme override button.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets

PanelWindow {
    id: panel

    property Theme theme: null
    property Backend backend: null
    property bool shown: false

    property var targetScreen: null
    screen: targetScreen

    property int selectedIndex: 0

    readonly property int screenWidth: screen ? screen.width : 1920
    readonly property int screenHeight: screen ? screen.height : 1080
    readonly property int cardWidth: Math.min(920, screenWidth - 64)
    readonly property int cardHeight: Math.min(640, screenHeight - 64)

    readonly property var modes: [
        { key: "apps",   icon: "",  label: "apps"   },
        { key: "files",  icon: "",  label: "files"  },
        { key: "term",   icon: ">_", label: "term"   },
        { key: "window", icon: "",  label: "window" }
    ]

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
    WlrLayershell.namespace: "quickshell:kool-launcher"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function screenForFocusedMonitor() {
        var focused = Hyprland.focusedMonitor;
        if (!focused) return null;
        for (var i = 0; i < Quickshell.screens.length; i++) {
            if (Quickshell.screens[i].name === focused.name) {
                return Quickshell.screens[i];
            }
        }
        return null;
    }

    function openWithMode(targetMode, initialQuery) {
        var match = screenForFocusedMonitor();
        if (match) panel.targetScreen = match;
        if (backend) {
            backend.mode = targetMode || "apps";
            backend.query = typeof initialQuery === "string" ? initialQuery : "";
            searchInput.text = backend.query;
            backend.refreshAll();
            if (backend.mode === "files") backend.refreshDirectory();
            if (backend.mode === "window") backend.refreshWindows();
        }
        selectedIndex = 0;
        shown = true;
        searchInput.forceActiveFocus();
    }

    function switchMode(newMode) {
        if (!backend) return;
        backend.mode = newMode;
        backend.query = "";
        searchInput.text = "";
        selectedIndex = 0;
        gridView.positionViewAtBeginning();
        searchInput.forceActiveFocus();
    }

    function cycleMode(delta) {
        if (!backend) return;
        var idx = 0;
        for (var i = 0; i < modes.length; i++) {
            if (modes[i].key === backend.mode) {
                idx = i;
                break;
            }
        }
        var nextIdx = (idx + delta + modes.length) % modes.length;
        switchMode(modes[nextIdx].key);
    }

    function moveSelection(delta) {
        var count = backend ? backend.activeItems.length : 0;
        if (count <= 0) {
            selectedIndex = 0;
            return;
        }
        var next = selectedIndex + delta;
        if (next < 0) next = 0;
        if (next >= count) next = count - 1;
        selectedIndex = next;
        gridView.currentIndex = selectedIndex;
        gridView.positionViewAtIndex(selectedIndex, GridView.Contain);
    }

    function triggerSelected(forceTerminal) {
        if (!backend) return;
        var list = backend.activeItems;
        if (selectedIndex >= 0 && selectedIndex < list.length) {
            var shouldClose = backend.activateItem(list[selectedIndex], Boolean(forceTerminal));
            if (shouldClose) {
                panel.shown = false;
            } else {
                selectedIndex = 0;
                searchInput.text = backend.query;
                gridView.positionViewAtBeginning();
                searchInput.forceActiveFocus();
            }
            return;
        }
        // In term mode with custom command typed
        if (backend.mode === "term" && searchInput.text.trim() !== "") {
            var cmd = searchInput.text.trim();
            backend.recordCommandUse(cmd);
            backend.executeCommandString(cmd, Boolean(forceTerminal || backend.runInTerminal));
            panel.shown = false;
        }
    }

    function formatDisplayDir(dirPath) {
        if (!dirPath || !backend) return "~";
        var h = backend.homeDir;
        if (dirPath === h) return "~";
        if (h && dirPath.indexOf(h + "/") === 0) {
            return "~" + dirPath.substring(h.length);
        }
        return dirPath;
    }

    onShownChanged: {
        if (shown) {
            var match = screenForFocusedMonitor();
            if (match) panel.targetScreen = match;
            if (backend) {
                backend.refreshWallpaper();
                backend.refreshWindows();
                if (backend.mode === "files") backend.refreshDirectory();
            }
            selectedIndex = 0;
            gridView.currentIndex = 0;
            gridView.positionViewAtBeginning();
            searchInput.forceActiveFocus();
        } else {
            if (backend) {
                backend.query = "";
            }
            searchInput.text = "";
        }
    }

    Connections {
        target: panel.backend
        function onActiveItemsChanged() {
            var count = panel.backend ? panel.backend.activeItems.length : 0;
            if (count === 0) {
                panel.selectedIndex = 0;
            } else if (panel.selectedIndex >= count) {
                panel.selectedIndex = 0;
            }
            gridView.currentIndex = panel.selectedIndex;
        }
    }

    // Click outside the launcher card closes it
    MouseArea {
        anchors.fill: parent
        visible: panel.shown
        onClicked: panel.shown = false
    }

    // ------------------------------------------------------------- CARD HOST --
    Item {
        id: cardHost
        anchors.centerIn: parent
        width: panel.cardWidth
        height: panel.cardHeight
        visible: panel.shown

        scale: panel.shown ? 1.0 : 0.96
        opacity: panel.shown ? 1.0 : 0.0

        Behavior on scale {
            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
        }
        Behavior on opacity {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }

        // Deep 3D Ambient Shadow Layer 1
        Rectangle {
            anchors.fill: card
            anchors.topMargin: 16
            anchors.bottomMargin: -14
            anchors.leftMargin: -10
            anchors.rightMargin: -10
            radius: 36
            color: "#000000"
            opacity: 0.34
        }

        // Mid 3D Drop Shadow Layer 2
        Rectangle {
            anchors.fill: card
            anchors.topMargin: 10
            anchors.bottomMargin: -8
            anchors.leftMargin: -4
            anchors.rightMargin: -4
            radius: 32
            color: "#000000"
            opacity: 0.48
        }

        // Contact 3D Shadow Layer 3
        Rectangle {
            anchors.fill: card
            anchors.topMargin: 4
            anchors.bottomMargin: -3
            anchors.leftMargin: 1
            anchors.rightMargin: 1
            radius: 29
            color: "#000000"
            opacity: 0.65
        }

        // Main 3D Card Body
        Rectangle {
            id: card
            anchors.fill: parent
            radius: 28

            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: panel.theme ? Qt.lighter(panel.theme.bg, 1.22) : "#1d1d24"
                }
                GradientStop {
                    position: 0.38
                    color: panel.theme ? panel.theme.bg : "#141418"
                }
                GradientStop {
                    position: 1.0
                    color: panel.theme ? Qt.darker(panel.theme.bg, 1.32) : "#0c0c10"
                }
            }

            border.width: 2
            border.color: panel.theme ? Qt.lighter(panel.theme.border, 1.35) : "#6d5772"

            // Swallow clicks inside the card so they don't dismiss the panel
            MouseArea {
                anchors.fill: parent
                onClicked: searchInput.forceActiveFocus()
            }

            // Outer Card Top Specular Highlight Bevel
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 2
                anchors.leftMargin: 26
                anchors.rightMargin: 26
                height: 1
                radius: 0.5
                color: "#ffffff"
                opacity: 0.16
            }

            // Outer Card Bottom Shadow Bevel
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottomMargin: 2
                anchors.leftMargin: 26
                anchors.rightMargin: 26
                height: 2
                radius: 1
                color: "#000000"
                opacity: 0.45
            }

            // ---------------------------------------------- WALLPAPER BANNER --
            Item {
                id: bannerContainer
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 12
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                height: 206

                // 3D Drop Shadow under the Wallpaper Banner
                Rectangle {
                    anchors.fill: bannerClip
                    anchors.topMargin: 6
                    anchors.bottomMargin: -4
                    anchors.leftMargin: 2
                    anchors.rightMargin: 2
                    radius: 23
                    color: "#000000"
                    opacity: 0.50
                }

                ClippingRectangle {
                    id: bannerClip
                    anchors.fill: parent
                    radius: 22
                    color: panel.theme ? panel.theme.surface : "#1f1f26"

                    // Fallback decorative gradient when no wallpaper image is loaded
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: panel.theme ? Qt.darker(panel.theme.accent, 2.2) : "#2d2538" }
                            GradientStop { position: 0.5; color: panel.theme ? panel.theme.surface : "#1f1f26" }
                            GradientStop { position: 1.0; color: panel.theme ? panel.theme.bg : "#141418" }
                        }
                    }

                    // Current Wallpaper Preview
                    Image {
                        id: wallpaperImage
                        anchors.fill: parent
                        source: panel.backend ? panel.backend.wallpaperSource : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        cache: false
                        sourceSize.width: Math.max(320, panel.cardWidth - 24)
                        sourceSize.height: 206
                        opacity: status === Image.Ready ? 1.0 : 0.0

                        Behavior on opacity {
                            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                        }
                    }

                    // Subtle top & bottom scrim for contrast behind controls
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "#55000000" }
                            GradientStop { position: 0.35; color: "#12000000" }
                            GradientStop { position: 0.68; color: "#18000000" }
                            GradientStop { position: 1.0; color: "#68000000" }
                        }
                    }

                    // Top Bar inside Banner: Search Box (left) + 4 Mode Buttons (right)
                    RowLayout {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 12
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 10

                        // 3D Search Box (modeled on attached screenshot)
                        Item {
                            id: searchBoxHost
                            Layout.preferredWidth: 290
                            Layout.preferredHeight: 42

                            // Search Box Drop Shadow
                            Rectangle {
                                anchors.fill: searchBoxRect
                                anchors.topMargin: 4
                                anchors.leftMargin: 1
                                anchors.rightMargin: 1
                                radius: 12
                                color: "#000000"
                                opacity: 0.50
                            }

                            Rectangle {
                                id: searchBoxRect
                                anchors.fill: parent
                                radius: 12
                                opacity: 0.94

                                gradient: Gradient {
                                    GradientStop {
                                        position: 0.0
                                        color: panel.theme ? Qt.darker(panel.theme.bg, 1.15) : "#0f0f13"
                                    }
                                    GradientStop {
                                        position: 1.0
                                        color: panel.theme ? Qt.lighter(panel.theme.bg, 1.12) : "#1a1a20"
                                    }
                                }

                                border.width: searchInput.activeFocus ? 1.5 : 1
                                border.color: searchInput.activeFocus
                                    ? (panel.theme ? panel.theme.accent : "#b794b8")
                                    : (panel.theme ? Qt.lighter(panel.theme.border, 1.15) : "#3a3a44")

                                // Top inner shadow bevel (inset look for input field)
                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.topMargin: 1
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    height: 1
                                    color: "#000000"
                                    opacity: 0.35
                                }

                                // Bottom inner highlight bevel
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottomMargin: 1
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    height: 1
                                    color: "#ffffff"
                                    opacity: 0.10
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    Text {
                                        text: ""
                                        font.family: panel.theme ? panel.theme.iconFont : "JetBrainsMono Nerd Font"
                                        font.pixelSize: 15
                                        color: panel.theme ? panel.theme.accent : "#b794b8"
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        TextInput {
                                            id: searchInput
                                            anchors.fill: parent
                                            verticalAlignment: TextInput.AlignVCenter
                                            clip: true
                                            selectByMouse: true
                                            focus: panel.shown
                                            color: panel.theme ? panel.theme.text : "#e6e1e8"
                                            selectionColor: panel.theme ? panel.theme.accent : "#b794b8"
                                            selectedTextColor: panel.theme ? panel.theme.accentInk : "#141418"
                                            font.family: panel.theme ? panel.theme.fontFamily : "JetBrainsMono Nerd Font"
                                            font.pixelSize: 14

                                            cursorDelegate: Rectangle {
                                                width: 1.5
                                                color: panel.theme ? panel.theme.accent : "#b794b8"
                                            }

                                            onTextChanged: {
                                                if (panel.backend && panel.backend.query !== text) {
                                                    panel.backend.query = text;
                                                    panel.selectedIndex = 0;
                                                    gridView.currentIndex = 0;
                                                    gridView.positionViewAtBeginning();
                                                }
                                            }

                                            onAccepted: panel.triggerSelected(false)

                                            Keys.onPressed: function(event) {
                                                if (event.key === Qt.Key_Escape) {
                                                    if (searchInput.text !== "") {
                                                        searchInput.text = "";
                                                    } else {
                                                        panel.shown = false;
                                                    }
                                                    event.accepted = true;
                                                    return;
                                                }
                                                if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                                        && (event.modifiers & Qt.ShiftModifier)) {
                                                    panel.triggerSelected(true);
                                                    event.accepted = true;
                                                    return;
                                                }
                                                if (event.key === Qt.Key_Down) {
                                                    panel.moveSelection(2);
                                                    event.accepted = true;
                                                    return;
                                                }
                                                if (event.key === Qt.Key_Up) {
                                                    if ( (event.modifiers & Qt.AltModifier) && panel.backend && panel.backend.mode === "files") {
                                                        panel.backend.navigateUp();
                                                    } else {
                                                        panel.moveSelection(-2);
                                                    }
                                                    event.accepted = true;
                                                    return;
                                                }
                                                if (event.key === Qt.Key_Right && (searchInput.cursorPosition === searchInput.text.length || searchInput.text === "")) {
                                                    panel.moveSelection(1);
                                                    event.accepted = true;
                                                    return;
                                                }
                                                if (event.key === Qt.Key_Left && (searchInput.cursorPosition === 0 || searchInput.text === "")) {
                                                    panel.moveSelection(-1);
                                                    event.accepted = true;
                                                    return;
                                                }
                                                if (event.key === Qt.Key_PageDown) {
                                                    panel.moveSelection(12);
                                                    event.accepted = true;
                                                    return;
                                                }
                                                if (event.key === Qt.Key_PageUp) {
                                                    panel.moveSelection(-12);
                                                    event.accepted = true;
                                                    return;
                                                }
                                                if (event.key === Qt.Key_Tab) {
                                                    panel.cycleMode(1);
                                                    event.accepted = true;
                                                    return;
                                                }
                                                if (event.key === Qt.Key_Backtab) {
                                                    panel.cycleMode(-1);
                                                    event.accepted = true;
                                                    return;
                                                }
                                                if (event.key === Qt.Key_Backspace && searchInput.text === ""
                                                        && panel.backend && panel.backend.mode === "files") {
                                                    panel.backend.navigateUp();
                                                    event.accepted = true;
                                                    return;
                                                }
                                                if (event.modifiers & Qt.ControlModifier) {
                                                    if (event.key === Qt.Key_1) { panel.switchMode("apps"); event.accepted = true; return; }
                                                    if (event.key === Qt.Key_2) { panel.switchMode("files"); event.accepted = true; return; }
                                                    if (event.key === Qt.Key_3) { panel.switchMode("term"); event.accepted = true; return; }
                                                    if (event.key === Qt.Key_4) { panel.switchMode("window"); event.accepted = true; return; }
                                                    if (event.key === Qt.Key_T) {
                                                        if (panel.theme) panel.theme.toggleMode();
                                                        event.accepted = true;
                                                        return;
                                                    }
                                                    if (event.key === Qt.Key_H && panel.backend && panel.backend.mode === "files") {
                                                        panel.backend.toggleHiddenFiles();
                                                        event.accepted = true;
                                                        return;
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            anchors.fill: parent
                                            verticalAlignment: Text.AlignVCenter
                                            visible: searchInput.text === ""
                                            text: {
                                                if (!panel.backend) return "Search";
                                                switch (panel.backend.mode) {
                                                case "files": return "Search files…";
                                                case "term": return "Run command or binary…";
                                                case "window": return "Search open windows…";
                                                default: return "Search";
                                                }
                                            }
                                            color: panel.theme ? panel.theme.muted : "#a6a0ab"
                                            font: searchInput.font
                                        }
                                    }

                                    // Clear search text button
                                    Text {
                                        visible: searchInput.text !== ""
                                        text: "✕"
                                        font.family: panel.theme ? panel.theme.fontFamily : "sans-serif"
                                        font.pixelSize: 12
                                        color: panel.theme ? panel.theme.muted : "#a6a0ab"

                                        MouseArea {
                                            anchors.fill: parent
                                            anchors.margins: -4
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                searchInput.text = "";
                                                searchInput.forceActiveFocus();
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // 4 Mode Switcher Buttons (apps, files, term, window)
                        RowLayout {
                            spacing: 8

                            Repeater {
                                model: panel.modes

                                delegate: LauncherButton {
                                    required property var modelData
                                    theme: panel.theme
                                    iconText: modelData.icon
                                    label: modelData.label
                                    active: panel.backend ? panel.backend.mode === modelData.key : (modelData.key === "apps")
                                    implicitHeight: 42
                                    horizontalPadding: 15
                                    onClicked: panel.switchMode(modelData.key)
                                }
                            }
                        }
                    }

                    // Bottom Overlay Row inside Wallpaper Banner:
                    // Left = File Manager Navigation / Mode Controls
                    // Right = Theme Override Button (System Wallust vs Catppuccin)
                    RowLayout {
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottomMargin: 12
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 8

                        // FILE MANAGER CONTROLS (visible in "files" mode)
                        RowLayout {
                            visible: panel.backend && panel.backend.mode === "files"
                            spacing: 6

                            LauncherButton {
                                theme: panel.theme
                                iconText: "⬆"
                                label: "Up"
                                implicitHeight: 34
                                horizontalPadding: 11
                                fontSize: 12
                                disabled: !(panel.backend && panel.backend.canGoUp)
                                onClicked: {
                                    if (panel.backend) panel.backend.navigateUp();
                                    searchInput.forceActiveFocus();
                                }
                            }

                            LauncherButton {
                                theme: panel.theme
                                iconText: ""
                                label: "Home"
                                implicitHeight: 34
                                horizontalPadding: 11
                                fontSize: 12
                                active: panel.backend && panel.backend.currentDir === panel.backend.homeDir
                                onClicked: {
                                    if (panel.backend) panel.backend.navigateHome();
                                    searchInput.forceActiveFocus();
                                }
                            }

                            LauncherButton {
                                theme: panel.theme
                                iconText: "󰈉"
                                label: panel.backend && panel.backend.showHiddenFiles ? "Hidden: ON" : "Hidden"
                                implicitHeight: 34
                                horizontalPadding: 11
                                fontSize: 12
                                active: Boolean(panel.backend && panel.backend.showHiddenFiles)
                                onClicked: {
                                    if (panel.backend) panel.backend.toggleHiddenFiles();
                                    searchInput.forceActiveFocus();
                                }
                            }

                            LauncherButton {
                                theme: panel.theme
                                iconText: ""
                                label: "Open Dir"
                                implicitHeight: 34
                                horizontalPadding: 11
                                fontSize: 12
                                onClicked: {
                                    if (panel.backend) {
                                        panel.backend.openExternalFileManager(panel.backend.currentDir);
                                        panel.shown = false;
                                    }
                                }
                            }

                            // Current directory path badge
                            Rectangle {
                                implicitHeight: 34
                                implicitWidth: Math.min(280, dirPathText.implicitWidth + 20)
                                radius: 10
                                color: panel.theme ? panel.theme.bg : "#141418"
                                opacity: 0.90
                                border.width: 1
                                border.color: panel.theme ? panel.theme.border : "#3a3a44"

                                Text {
                                    id: dirPathText
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    verticalAlignment: Text.AlignVCenter
                                    text: panel.formatDisplayDir(panel.backend ? panel.backend.currentDir : "~")
                                    font.family: panel.theme ? panel.theme.fontFamily : "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                    color: panel.theme ? panel.theme.accent : "#b794b8"
                                    elide: Text.ElideLeft
                                }
                            }
                        }

                        // TERM MODE CONTROLS (visible in "term" mode)
                        RowLayout {
                            visible: panel.backend && panel.backend.mode === "term"
                            spacing: 6

                            LauncherButton {
                                theme: panel.theme
                                iconText: ""
                                label: panel.backend && panel.backend.runInTerminal
                                    ? "Run in Terminal: ON"
                                    : "Run in Terminal: OFF"
                                implicitHeight: 34
                                horizontalPadding: 12
                                fontSize: 12
                                active: Boolean(panel.backend && panel.backend.runInTerminal)
                                onClicked: {
                                    if (panel.backend) {
                                        panel.backend.runInTerminal = !panel.backend.runInTerminal;
                                    }
                                    searchInput.forceActiveFocus();
                                }
                            }
                        }

                        // APPS / WINDOW STATUS PILL (visible in "apps" or "window" mode)
                        Rectangle {
                            visible: !panel.backend || panel.backend.mode === "apps" || panel.backend.mode === "window"
                            implicitHeight: 32
                            implicitWidth: statusBadgeText.implicitWidth + 22
                            radius: 10
                            color: panel.theme ? panel.theme.bg : "#141418"
                            opacity: 0.88
                            border.width: 1
                            border.color: panel.theme ? panel.theme.border : "#3a3a44"

                            Text {
                                id: statusBadgeText
                                anchors.centerIn: parent
                                text: {
                                    if (!panel.backend) return "  Apps";
                                    if (panel.backend.mode === "window") {
                                        return "  " + panel.backend.filteredWindows.length + " open windows";
                                    }
                                    return "󰋚  Recent on top · " + panel.backend.filteredApps.length + " apps";
                                }
                                font.family: panel.theme ? panel.theme.fontFamily : "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                color: panel.theme ? panel.theme.muted : "#a6a0ab"
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // THEME OVERRIDE BUTTON (System Wallust vs Catppuccin Mocha)
                        LauncherButton {
                            id: catppuccinToggleBtn
                            theme: panel.theme
                            iconText: panel.theme && panel.theme.mode === "catppuccin" ? "󰄛" : "󰏘"
                            label: panel.theme && panel.theme.mode === "catppuccin"
                                ? "Catppuccin"
                                : "Theme: System"
                            active: Boolean(panel.theme && panel.theme.mode === "catppuccin")
                            implicitHeight: 34
                            horizontalPadding: 13
                            fontSize: 12
                            onClicked: {
                                if (panel.theme) {
                                    panel.theme.toggleMode();
                                }
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }

                // Inner 3D Rim around Wallpaper Banner
                Rectangle {
                    anchors.fill: bannerClip
                    radius: bannerClip.radius
                    color: "transparent"
                    border.width: 1
                    border.color: panel.theme ? Qt.lighter(panel.theme.border, 1.2) : "#524656"
                    opacity: 0.75
                }
            }

            // -------------------------------------------- 2-COLUMN ITEM GRID --
            Item {
                id: listContainer
                anchors.top: bannerContainer.bottom
                anchors.bottom: footerHints.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 12
                anchors.bottomMargin: 6
                anchors.leftMargin: 16
                anchors.rightMargin: 16

                // Empty state message
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 6
                    visible: !panel.backend || panel.backend.activeItems.length === 0

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: {
                            if (!panel.backend) return "No items";
                            switch (panel.backend.mode) {
                            case "files": return "  No matching files in this folder";
                            case "term": return "  Type a command and press Enter";
                            case "window": return "  No open windows found";
                            default: return "  No matching applications";
                            }
                        }
                        font.family: panel.theme ? panel.theme.fontFamily : "JetBrainsMono Nerd Font"
                        font.pixelSize: 15
                        font.bold: true
                        color: panel.theme ? panel.theme.text : "#e6e1e8"
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        visible: Boolean(panel.backend && panel.backend.mode === "files" && panel.backend.canGoUp)
                        text: "Press Backspace or click ⬆ Up to go to parent directory"
                        font.family: panel.theme ? panel.theme.fontFamily : "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        color: panel.theme ? panel.theme.muted : "#a6a0ab"
                    }
                }

                GridView {
                    id: gridView
                    anchors.fill: parent
                    clip: true
                    cellWidth: Math.floor(width / 2)
                    cellHeight: 58
                    currentIndex: panel.selectedIndex
                    boundsBehavior: Flickable.StopAtBounds
                    model: panel.backend ? panel.backend.activeItems : []

                    delegate: Item {
                        id: cellRoot
                        required property int index
                        required property var modelData

                        width: gridView.cellWidth
                        height: gridView.cellHeight

                        readonly property bool isSelected: panel.selectedIndex === cellRoot.index
                        readonly property bool isHovered: itemMouse.containsMouse

                        // 3D Drop Shadow under Selected / Hovered Pill
                        Rectangle {
                            visible: cellRoot.isSelected || cellRoot.isHovered
                            anchors.fill: pillRect
                            anchors.topMargin: itemMouse.pressed ? 2 : 5
                            anchors.leftMargin: 2
                            anchors.rightMargin: 2
                            radius: 12
                            color: "#000000"
                            opacity: cellRoot.isSelected ? 0.50 : 0.32
                        }

                        // Item Pill (matches the screenshot's rounded selection bar with 3D depth)
                        Rectangle {
                            id: pillRect
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            anchors.topMargin: 4
                            anchors.bottomMargin: 4
                            radius: 12

                            gradient: Gradient {
                                GradientStop {
                                    position: 0.0
                                    color: {
                                        if (cellRoot.isSelected) {
                                            return panel.theme ? Qt.lighter(panel.theme.accent, 1.15) : "#c8a9c9";
                                        }
                                        if (cellRoot.isHovered) {
                                            return panel.theme ? Qt.lighter(panel.theme.surfaceAlt, 1.12) : "#2c2c35";
                                        }
                                        return "transparent";
                                    }
                                }
                                GradientStop {
                                    position: 0.52
                                    color: {
                                        if (cellRoot.isSelected) {
                                            return panel.theme ? panel.theme.accent : "#b794b8";
                                        }
                                        if (cellRoot.isHovered) {
                                            return panel.theme ? panel.theme.hover : "#24242c";
                                        }
                                        return "transparent";
                                    }
                                }
                                GradientStop {
                                    position: 1.0
                                    color: {
                                        if (cellRoot.isSelected) {
                                            return panel.theme ? Qt.darker(panel.theme.accent, 1.18) : "#9b7a9c";
                                        }
                                        if (cellRoot.isHovered) {
                                            return panel.theme ? Qt.darker(panel.theme.hover, 1.15) : "#1b1b22";
                                        }
                                        return "transparent";
                                    }
                                }
                            }

                            border.width: (cellRoot.isSelected || cellRoot.isHovered) ? 1 : 0
                            border.color: cellRoot.isSelected
                                ? (panel.theme ? Qt.lighter(panel.theme.accent, 1.28) : "#dec4df")
                                : (panel.theme ? panel.theme.border : "#3a3a44")

                            transform: Translate {
                                y: itemMouse.pressed ? 1.5 : 0
                                Behavior on y { NumberAnimation { duration: 50 } }
                            }

                            // Top 3D Specular Highlight Bevel on Selected/Hovered Pill
                            Rectangle {
                                visible: cellRoot.isSelected || cellRoot.isHovered
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.topMargin: 1
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                height: 1
                                radius: 0.5
                                color: "#ffffff"
                                opacity: cellRoot.isSelected ? 0.36 : 0.14
                            }

                            // Bottom 3D Dark Edge Bevel on Selected/Hovered Pill
                            Rectangle {
                                visible: cellRoot.isSelected || cellRoot.isHovered
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottomMargin: 1
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                height: 2
                                radius: 1
                                color: "#000000"
                                opacity: cellRoot.isSelected ? 0.32 : 0.22
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                spacing: 12

                                // Icon with subtle 3D drop backing
                                Item {
                                    Layout.preferredWidth: 34
                                    Layout.preferredHeight: 34
                                    Layout.alignment: Qt.AlignVCenter

                                    Rectangle {
                                        anchors.centerIn: parent
                                        anchors.verticalCenterOffset: 2
                                        width: 30
                                        height: 30
                                        radius: 8
                                        color: "#000000"
                                        opacity: 0.28
                                    }

                                    Image {
                                        anchors.centerIn: parent
                                        width: 32
                                        height: 32
                                        sourceSize.width: 64
                                        sourceSize.height: 64
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        asynchronous: true
                                        source: panel.backend
                                            ? panel.backend.resolveIconPath(
                                                cellRoot.modelData.icon,
                                                cellRoot.modelData.kind === "file"
                                                    ? (cellRoot.modelData.isDir ? "folder" : "text-x-generic")
                                                    : (cellRoot.modelData.kind === "term" ? "utilities-terminal" : "application-x-executable")
                                            )
                                            : ""
                                    }
                                }

                                // Item Label & Optional Subtitle
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: cellRoot.modelData.name || ""
                                        font.family: panel.theme ? panel.theme.fontFamily : "JetBrainsMono Nerd Font"
                                        font.pixelSize: 15
                                        font.bold: cellRoot.isSelected
                                        color: cellRoot.isSelected
                                            ? (panel.theme ? panel.theme.accentInk : "#141418")
                                            : (panel.theme ? panel.theme.text : "#e6e1e8")
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        visible: Boolean(
                                            cellRoot.modelData.subtitle
                                            && cellRoot.modelData.subtitle !== ""
                                            && (cellRoot.modelData.kind === "window"
                                                || (cellRoot.modelData.kind === "file" && cellRoot.modelData.subtitle !== "Folder" && cellRoot.modelData.subtitle !== "File"))
                                        )
                                        text: cellRoot.modelData.subtitle || ""
                                        font.family: panel.theme ? panel.theme.fontFamily : "JetBrainsMono Nerd Font"
                                        font.pixelSize: 11
                                        color: cellRoot.isSelected
                                            ? (panel.theme ? Qt.rgba(panel.theme.accentInk.r, panel.theme.accentInk.g, panel.theme.accentInk.b, 0.78) : "#2a2a32")
                                            : (panel.theme ? panel.theme.muted : "#a6a0ab")
                                        elide: Text.ElideRight
                                    }
                                }

                                // Right-side indicator badge for folders, recent apps, or windows
                                Rectangle {
                                    id: badgeRect
                                    visible: Boolean(
                                        (cellRoot.modelData.kind === "file" && cellRoot.modelData.isDir)
                                        || (cellRoot.modelData.kind === "app" && cellRoot.modelData.isRecent)
                                    )
                                    implicitWidth: badgeLabel.implicitWidth + 12
                                    implicitHeight: 20
                                    radius: 6
                                    color: cellRoot.isSelected
                                        ? Qt.rgba(0, 0, 0, 0.18)
                                        : (panel.theme ? panel.theme.surfaceAlt : "#26262f")

                                    Text {
                                        id: badgeLabel
                                        anchors.centerIn: parent
                                        text: {
                                            if (cellRoot.modelData.kind === "file") {
                                                return cellRoot.modelData.isParent ? "⬆ Up" : "Folder ▸";
                                            }
                                            return "󰋚";
                                        }
                                        font.family: panel.theme ? panel.theme.fontFamily : "JetBrainsMono Nerd Font"
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: cellRoot.isSelected
                                            ? (panel.theme ? panel.theme.accentInk : "#141418")
                                            : (panel.theme ? panel.theme.muted : "#a6a0ab")
                                    }
                                }
                            }

                            MouseArea {
                                id: itemMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: {
                                    if (badgeRect.visible) {
                                        var pt = mapToItem(badgeRect, mouseX, mouseY);
                                        if (pt.x >= 0 && pt.x <= badgeRect.width && pt.y >= 0 && pt.y <= badgeRect.height) {
                                            return Qt.ArrowCursor;
                                        }
                                    }
                                    return Qt.PointingHandCursor;
                                }
                                onEntered: {
                                    panel.selectedIndex = cellRoot.index;
                                }
                                onClicked: function(mouse) {
                                    if (badgeRect.visible) {
                                        var pt = mapToItem(badgeRect, mouse.x, mouse.y);
                                        if (pt.x >= 0 && pt.x <= badgeRect.width && pt.y >= 0 && pt.y <= badgeRect.height) {
                                            return;
                                        }
                                    }
                                    panel.selectedIndex = cellRoot.index;
                                    panel.triggerSelected(false);
                                }
                            }
                        }
                    }
                }
            }

            // ------------------------------------------------- FOOTER HINTS --
            Text {
                id: footerHints
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottomMargin: 10
                font.family: panel.theme ? panel.theme.fontFamily : "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                color: panel.theme ? panel.theme.muted : "#a6a0ab"
                opacity: 0.78
                text: {
                    if (panel.backend && panel.backend.mode === "files") {
                        return "Enter open/enter dir  ·  Backspace up dir  ·  Ctrl+H hidden  ·  Tab mode  ·  Ctrl+T Catppuccin  ·  Esc close";
                    }
                    if (panel.backend && panel.backend.mode === "term") {
                        return "Enter run  ·  Shift+Enter run in terminal  ·  Tab switch mode  ·  Ctrl+T Catppuccin  ·  Esc close";
                    }
                    return "Arrows navigate  ·  Enter launch  ·  Tab switch mode  ·  Ctrl+T Catppuccin  ·  Esc close";
                }
            }
        }
    }
}
