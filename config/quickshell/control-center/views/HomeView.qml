// Home / Dashboard view for KoolDots Control Center

import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: homeView

    property var theme: null
    property var backend: null
    property var helpService: null
    signal switchTab(string tabId)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 14

        // Contextual Help Drawer
        HelpDrawer {
            Layout.fillWidth: true
            theme: homeView.theme
            helpData: homeView.helpService ? homeView.helpService.getHelp("home") : null
        }

        // Hero System Status Card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 110
            radius: 10
            color: theme ? theme.surface : "#1c1c20"
            border.width: 1
            border.color: theme ? theme.border : "#303036"

            RowLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 20

                // Brand Emblem: the detected distribution's logo, with a
                // generic penguin when the distro is not recognised.
                Rectangle {
                    width: 64
                    height: 64
                    radius: 32
                    color: theme ? theme.surfaceAlt : "#26262e"
                    border.width: 2
                    border.color: theme ? theme.accent : "#cba6f7"

                    Text {
                        anchors.centerIn: parent
                        text: (backend && backend.systemInfo && backend.systemInfo.distro_icon
                               && backend.systemInfo.distro_icon.length > 0)
                              ? backend.systemInfo.distro_icon
                              : "\uf31a"
                        font.family: theme ? theme.iconFont : "sans-serif"
                        font.pixelSize: 32
                        color: theme ? theme.accent : "#cba6f7"
                    }
                }

                // Info Details
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        spacing: 8
                        Text {
                            text: "KoolDots Control Center"
                            font.family: theme ? theme.fontFamily : "sans-serif"
                            font.pixelSize: 18
                            font.bold: true
                            color: theme ? theme.text : "#ffffff"
                        }
                        Rectangle {
                            implicitWidth: dotsVer.implicitWidth + 12
                            implicitHeight: 20
                            radius: 10
                            color: theme ? theme.accent : "#cba6f7"
                            Text {
                                id: dotsVer
                                anchors.centerIn: parent
                                text: backend && backend.systemInfo ? backend.systemInfo.dots_version : "v3.0.0"
                                font.pixelSize: 10
                                font.bold: true
                                color: theme ? theme.accentInk : "#111111"
                            }
                        }
                    }

                    Text {
                        text: "Hyprland " + (backend && backend.systemInfo ? backend.systemInfo.hyprland_version : "v0.57.x") + " • " + (backend && backend.systemInfo ? backend.systemInfo.distro : "Linux") + " (Kernel " + (backend && backend.systemInfo ? backend.systemInfo.kernel : "") + ")"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 12
                        color: theme ? theme.muted : "#aaaaaa"
                    }

                    Text {
                        text: "Config Root: ~/.config/hypr/UserConfigs • Backups: ~/.local/state/hypr/backups"
                        font.family: theme ? theme.fontFamily : "monospace"
                        font.pixelSize: 11
                        color: theme ? theme.info : "#89b4fa"
                    }
                }

                // Status Refresh Button
                Rectangle {
                    width: 36
                    height: 36
                    radius: 18
                    color: refreshMouse.containsMouse ? (theme ? theme.hover : "#2e2e36") : (theme ? theme.surfaceAlt : "#222228")
                    border.width: 1
                    border.color: theme ? theme.border : "#35353d"

                    Text {
                        anchors.centerIn: parent
                        text: "󰑐"
                        font.family: theme ? theme.iconFont : "sans-serif"
                        font.pixelSize: 16
                        color: theme ? theme.text : "#ffffff"
                    }

                    MouseArea {
                        id: refreshMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (backend) backend.refreshAll();
                        }
                    }
                }
            }
        }

        // Section Title: Quick Launch Cards
        Text {
            text: "Fast Management Shortcuts"
            font.family: theme ? theme.fontFamily : "sans-serif"
            font.pixelSize: 13
            font.bold: true
            color: theme ? theme.text : "#ffffff"
        }

        // Grid of 6 Core Actions (3x2)
        GridLayout {
            Layout.fillWidth: true
            columns: 3
            rowSpacing: 8
            columnSpacing: 8

            // Card 1: Keybinds
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 78
                radius: 8
                color: c1Mouse.containsMouse ? (theme ? theme.hover : "#26262e") : (theme ? theme.surface : "#1c1c20")
                border.width: 1
                border.color: theme ? theme.border : "#303036"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 3

                    Text {
                        text: "󰌌 Keybindings"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 12
                        font.bold: true
                        color: theme ? theme.accent : "#cba6f7"
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Explore, customize, remap, and validate Hyprland shortcuts."
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 10
                        color: theme ? theme.muted : "#999999"
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    Item { Layout.fillHeight: true }
                    Text {
                        text: (backend ? backend.keybinds.length : 0) + " shortcuts registered →"
                        font.pixelSize: 10
                        font.bold: true
                        color: theme ? theme.info : "#89b4fa"
                    }
                }

                MouseArea {
                    id: c1Mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: homeView.switchTab("keybinds")
                }
            }

            // Card 2: Window Rules
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 78
                radius: 8
                color: c2Mouse.containsMouse ? (theme ? theme.hover : "#26262e") : (theme ? theme.surface : "#1c1c20")
                border.width: 1
                border.color: theme ? theme.border : "#303036"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 3

                    Text {
                        text: "󰖲 Window & Layer Rules"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 12
                        font.bold: true
                        color: theme ? theme.accent : "#cba6f7"
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Configure floating windows, dimensions, opacities, and layer rules."
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 10
                        color: theme ? theme.muted : "#999999"
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    Item { Layout.fillHeight: true }
                    Text {
                        text: (backend ? backend.windowRules.length : 0) + " rules active →"
                        font.pixelSize: 10
                        font.bold: true
                        color: theme ? theme.info : "#89b4fa"
                    }
                }

                MouseArea {
                    id: c2Mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: homeView.switchTab("rules")
                }
            }

            // Card 3: Settings
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 78
                radius: 8
                color: c3Mouse.containsMouse ? (theme ? theme.hover : "#26262e") : (theme ? theme.surface : "#1c1c20")
                border.width: 1
                border.color: theme ? theme.border : "#303036"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 3

                    Text {
                        text: "󰒓 System Settings"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 12
                        font.bold: true
                        color: theme ? theme.accent : "#cba6f7"
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Keyboard layouts, touchpad gestures, blur variants, and animations."
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 10
                        color: theme ? theme.muted : "#999999"
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    Item { Layout.fillHeight: true }
                    Text {
                        text: "Configure UserConfigs →"
                        font.pixelSize: 10
                        font.bold: true
                        color: theme ? theme.info : "#89b4fa"
                    }
                }

                MouseArea {
                    id: c3Mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: homeView.switchTab("settings")
                }
            }

            // Card 4: Quick Toggles
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 78
                radius: 8
                color: c4Mouse.containsMouse ? (theme ? theme.hover : "#26262e") : (theme ? theme.surface : "#1c1c20")
                border.width: 1
                border.color: theme ? theme.border : "#303036"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 3

                    Text {
                        text: "󰔡 Quick Toggles"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 12
                        font.bold: true
                        color: theme ? theme.accent : "#cba6f7"
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Switches for Weather units, Clock format, Game Mode, and Wobble."
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 10
                        color: theme ? theme.muted : "#999999"
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    Item { Layout.fillHeight: true }
                    Text {
                        text: "Open Switchboard →"
                        font.pixelSize: 10
                        font.bold: true
                        color: theme ? theme.info : "#89b4fa"
                    }
                }

                MouseArea {
                    id: c4Mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: homeView.switchTab("toggles")
                }
            }

            // Card 5: Startup Applications
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 78
                radius: 8
                color: c5Mouse.containsMouse ? (theme ? theme.hover : "#26262e") : (theme ? theme.surface : "#1c1c20")
                border.width: 1
                border.color: theme ? theme.border : "#303036"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 3

                    Text {
                        text: "󰐥 Startup Apps"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 12
                        font.bold: true
                        color: theme ? theme.accent : "#cba6f7"
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Inspect and manage autostart commands and background daemons."
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 10
                        color: theme ? theme.muted : "#999999"
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    Item { Layout.fillHeight: true }
                    Text {
                        text: (backend ? backend.startupApps.length : 0) + " autostart apps →"
                        font.pixelSize: 10
                        font.bold: true
                        color: theme ? theme.info : "#89b4fa"
                    }
                }

                MouseArea {
                    id: c5Mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: homeView.switchTab("startup")
                }
            }

            // Card 6: Monitors
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 78
                radius: 8
                color: c6Mouse.containsMouse ? (theme ? theme.hover : "#26262e") : (theme ? theme.surface : "#1c1c20")
                border.width: 1
                border.color: theme ? theme.border : "#303036"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 3

                    Text {
                        text: "󰍹 Monitors & Displays"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 12
                        font.bold: true
                        color: theme ? theme.accent : "#cba6f7"
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Multi-monitor display layouts, resolutions, and refresh rate profiles."
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 10
                        color: theme ? theme.muted : "#999999"
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    Item { Layout.fillHeight: true }
                    Text {
                        text: "Manage Monitors →"
                        font.pixelSize: 10
                        font.bold: true
                        color: theme ? theme.info : "#89b4fa"
                    }
                }

                MouseArea {
                    id: c6Mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: homeView.switchTab("monitors")
                }
            }
        }

        // Section Title: Screen Lock & Appearance
        Text {
            text: "Wallpaper & Screen Theming"
            font.family: theme ? theme.fontFamily : "sans-serif"
            font.pixelSize: 13
            font.bold: true
            color: theme ? theme.text : "#ffffff"
        }

        // One Card Managing All Three Features: SDDM, Hyprlock, Wlogout
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 72
            radius: 8
            color: theme ? theme.surface : "#1c1c20"
            border.width: 1
            border.color: theme ? theme.border : "#303036"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                spacing: 14

                Text {
                    text: "󰸉"
                    font.family: theme ? theme.iconFont : "sans-serif"
                    font.pixelSize: 26
                    color: theme ? theme.accent : "#cba6f7"
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: "Screen Theming & Appearance"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 13
                        font.bold: true
                        color: theme ? theme.text : "#ffffff"
                    }
                    Text {
                        text: "Configure login wallpaper, lock screen background, and power menu style."
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 10
                        color: theme ? theme.muted : "#888888"
                    }
                }

                // Action 1: SDDM Wallpaper
                Rectangle {
                    implicitWidth: sddmText.implicitWidth + 20
                    implicitHeight: 32
                    radius: 6
                    color: sddmMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                    border.width: 1
                    border.color: theme ? theme.accent : "#cba6f7"

                    Text {
                        id: sddmText
                        anchors.centerIn: parent
                        text: "󰍂 SDDM Wallpaper"
                        font.pixelSize: 11
                        font.bold: true
                        color: theme ? theme.accent : "#cba6f7"
                    }

                    MouseArea {
                        id: sddmMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (backend) backend.launchSddmWallpaper();
                        }
                    }
                }

                // Action 2: Hyprlock Screen
                Rectangle {
                    implicitWidth: lockText.implicitWidth + 20
                    implicitHeight: 32
                    radius: 6
                    color: lockMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                    border.width: 1
                    border.color: theme ? theme.accent : "#cba6f7"

                    Text {
                        id: lockText
                        anchors.centerIn: parent
                        text: "󰌾 Hyprlock Screen"
                        font.pixelSize: 11
                        font.bold: true
                        color: theme ? theme.accent : "#cba6f7"
                    }

                    MouseArea {
                        id: lockMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (backend) backend.launchHyprlockWallpaper();
                        }
                    }
                }

                // Action 3: Wlogout Theme
                Rectangle {
                    implicitWidth: wlogoutText.implicitWidth + 20
                    implicitHeight: 32
                    radius: 6
                    color: wlogoutMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                    border.width: 1
                    border.color: theme ? theme.accent : "#cba6f7"

                    Text {
                        id: wlogoutText
                        anchors.centerIn: parent
                        text: "󰐥 Wlogout Theme"
                        font.pixelSize: 11
                        font.bold: true
                        color: theme ? theme.accent : "#cba6f7"
                    }

                    MouseArea {
                        id: wlogoutMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (backend) backend.launchWlogoutTheme();
                        }
                    }
                }
            }
        }
    }
}
