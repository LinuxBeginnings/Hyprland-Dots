// Themes & Wallpaper switchboard view covering global, Rofi, terminal, shell, and screen themes

import QtQuick
import QtQuick.Layouts
import "../components"

Item {
    id: themesView

    property var theme: null
    property var backend: null
    property var helpService: null

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 14

        // Contextual Help Drawer
        HelpDrawer {
            Layout.fillWidth: true
            theme: themesView.theme
            helpData: themesView.helpService ? themesView.helpService.getHelp("themes") : null
        }

        // Themes Grid
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: themesGrid.implicitHeight
            clip: true

            GridLayout {
                id: themesGrid
                width: parent.width
                columns: 2
                rowSpacing: 12
                columnSpacing: 12

                // 1: Global Theme (ThemeChanger.sh)
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 68
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 14

                        Text {
                            text: "󰏘"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 28
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "Global Theme"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            Text {
                                text: "Current: " + (backend && backend.toggles && backend.toggles.global_theme ? backend.toggles.global_theme : "Theme set by wallpaper")
                                font.pixelSize: 11
                                color: theme ? theme.muted : "#888888"
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            implicitWidth: 80
                            implicitHeight: 30
                            radius: 6
                            color: th1Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.accent : "#cba6f7"
                            Text { anchors.centerIn: parent; text: "Change 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                            MouseArea {
                                id: th1Mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    themeModal.open("global", "Global", backend && backend.toggles ? backend.toggles.global_theme : "");
                                }
                            }
                        }
                    }
                }

                // 2: Rofi Theme (RofiThemeSelector.sh)
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 68
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 14

                        Text {
                            text: "󰀻"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 28
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "Rofi Theme"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            Text {
                                text: "Current: " + (backend && backend.toggles && backend.toggles.rofi_theme ? backend.toggles.rofi_theme : "Default")
                                font.pixelSize: 11
                                color: theme ? theme.muted : "#888888"
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            implicitWidth: 80
                            implicitHeight: 30
                            radius: 6
                            color: th2Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.accent : "#cba6f7"
                            Text { anchors.centerIn: parent; text: "Change 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                            MouseArea {
                                id: th2Mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    themeModal.open("rofi", "Rofi", backend && backend.toggles ? backend.toggles.rofi_theme : "");
                                }
                            }
                        }
                    }
                }

                // 3: Kitty Terminal Theme
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 68
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 10

                        Text {
                            text: "󰄛"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 28
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "Kitty Theme"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            Text {
                                text: "Current: " + (backend && backend.toggles && backend.toggles.kitty_theme ? backend.toggles.kitty_theme : "Default no color")
                                font.pixelSize: 11
                                color: theme ? theme.muted : "#888888"
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            implicitWidth: 68
                            implicitHeight: 30
                            radius: 6
                            color: th3EditMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.border : "#35353d"
                            Text { anchors.centerIn: parent; text: "Edit "; font.pixelSize: 11; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            MouseArea {
                                id: th3EditMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (backend) backend.editFile(backend.configHome + "/hypr/UserConfigs/kitty.conf");
                                }
                            }
                        }

                        Rectangle {
                            implicitWidth: 80
                            implicitHeight: 30
                            radius: 6
                            color: th3Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.accent : "#cba6f7"
                            Text { anchors.centerIn: parent; text: "Change 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                            MouseArea {
                                id: th3Mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    themeModal.open("kitty", "Kitty", backend && backend.toggles ? backend.toggles.kitty_theme : "");
                                }
                            }
                        }
                    }
                }

                // 4: Ghostty Terminal Theme
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 68
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 10

                        Text {
                            text: "󰊠"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 28
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "Ghostty Theme"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            Text {
                                text: "Current: " + (backend && backend.toggles && backend.toggles.ghostty_theme ? backend.toggles.ghostty_theme : "Default - no color")
                                font.pixelSize: 11
                                color: theme ? theme.muted : "#888888"
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            implicitWidth: 68
                            implicitHeight: 30
                            radius: 6
                            color: th4EditMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.border : "#35353d"
                            Text { anchors.centerIn: parent; text: "Edit "; font.pixelSize: 11; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            MouseArea {
                                id: th4EditMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (backend) backend.editFile(backend.configHome + "/hypr/UserConfigs/ghostty.conf");
                                }
                            }
                        }

                        Rectangle {
                            implicitWidth: 80
                            implicitHeight: 30
                            radius: 6
                            color: th4Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.accent : "#cba6f7"
                            Text { anchors.centerIn: parent; text: "Change 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                            MouseArea {
                                id: th4Mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    themeModal.open("ghostty", "Ghostty", backend && backend.toggles ? backend.toggles.ghostty_theme : "");
                                }
                            }
                        }
                    }
                }

                // 5: Witty Terminal Theme
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 68
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 10

                        Text {
                            text: "󰞷"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 28
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "Witty Theme"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            Text {
                                text: "Current: " + (backend && backend.toggles && backend.toggles.witty_theme ? backend.toggles.witty_theme : "Default - no color")
                                font.pixelSize: 11
                                color: theme ? theme.muted : "#888888"
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            implicitWidth: 68
                            implicitHeight: 30
                            radius: 6
                            color: th5EditMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.border : "#35353d"
                            Text { anchors.centerIn: parent; text: "Edit "; font.pixelSize: 11; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            MouseArea {
                                id: th5EditMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (backend) backend.editFile(backend.configHome + "/hypr/UserConfigs/witty.conf");
                                }
                            }
                        }

                        Rectangle {
                            implicitWidth: 80
                            implicitHeight: 30
                            radius: 6
                            color: th5Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.accent : "#cba6f7"
                            Text { anchors.centerIn: parent; text: "Change 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                            MouseArea {
                                id: th5Mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    themeModal.open("witty", "Witty", backend && backend.toggles ? backend.toggles.witty_theme : "");
                                }
                            }
                        }
                    }
                }

                // 6: Oh-My-Zsh Theme
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 68
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 14

                        Text {
                            text: ""
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 28
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "Oh-My-Zsh Theme"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            Text {
                                text: "Current: " + (backend && backend.toggles && backend.toggles.zsh_theme ? backend.toggles.zsh_theme : "Default")
                                font.pixelSize: 11
                                color: theme ? theme.muted : "#888888"
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            implicitWidth: 80
                            implicitHeight: 30
                            radius: 6
                            color: th6Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.accent : "#cba6f7"
                            Text { anchors.centerIn: parent; text: "Change 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                            MouseArea {
                                id: th6Mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    themeModal.open("zsh", "Oh-My-Zsh", backend && backend.toggles ? backend.toggles.zsh_theme : "");
                                }
                            }
                        }
                    }
                }

                // 7: Desktop Wallpaper
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 68
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 14

                        Text {
                            text: "󰸉"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 28
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "Desktop Wallpaper"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            Text { text: "Browse and apply desktop background wallpaper"; font.pixelSize: 11; color: theme ? theme.muted : "#888888" }
                        }

                        Rectangle {
                            implicitWidth: 80
                            implicitHeight: 30
                            radius: 6
                            color: th7Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.accent : "#cba6f7"
                            Text { anchors.centerIn: parent; text: "Set 󰸉"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                            MouseArea {
                                id: th7Mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (backend) backend.launchWallpaperCarousel();
                                }
                            }
                        }
                    }
                }

                // 8: SDDM Login Wallpaper
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 68
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 14

                        Text {
                            text: "󰍂"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 28
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "SDDM Login Wallpaper"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            Text { text: "Update login screen background"; font.pixelSize: 11; color: theme ? theme.muted : "#888888" }
                        }

                        Rectangle {
                            implicitWidth: 80
                            implicitHeight: 30
                            radius: 6
                            color: th8Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.accent : "#cba6f7"
                            Text { anchors.centerIn: parent; text: "Set 󰍂"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                            MouseArea {
                                id: th8Mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (backend) backend.launchSddmWallpaper();
                                }
                            }
                        }
                    }
                }

                // 9: Hyprlock Background
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 68
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 14

                        Text {
                            text: "󰌾"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 28
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "Hyprlock Background"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            Text { text: "Update lockscreen background"; font.pixelSize: 11; color: theme ? theme.muted : "#888888" }
                        }

                        Rectangle {
                            implicitWidth: 80
                            implicitHeight: 30
                            radius: 6
                            color: th9Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.accent : "#cba6f7"
                            Text { anchors.centerIn: parent; text: "Set 󰌾"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                            MouseArea {
                                id: th9Mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (backend) backend.launchHyprlockWallpaper();
                                }
                            }
                        }
                    }
                }

                // 10: Wlogout Theme
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 68
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 14

                        Text {
                            text: "󰐥"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 28
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "Wlogout Theme Preset"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            Text { text: "Choose power menu layout and icon theme preset"; font.pixelSize: 11; color: theme ? theme.muted : "#888888" }
                        }

                        Rectangle {
                            implicitWidth: 80
                            implicitHeight: 30
                            radius: 6
                            color: th10Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.accent : "#cba6f7"
                            Text { anchors.centerIn: parent; text: "Theme 󰐥"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                            MouseArea {
                                id: th10Mouse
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

                // 11: Foot Terminal Theme & Server Controls
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 140
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Text {
                                text: "󰽒"
                                font.family: theme ? theme.iconFont : "sans-serif"
                                font.pixelSize: 28
                                color: theme ? theme.accent : "#cba6f7"
                            }

                            ColumnLayout {
                                spacing: 2
                                Text { text: "Foot Theme"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                                Text {
                                    text: "Current: " + (backend && backend.toggles && backend.toggles.foot_theme ? backend.toggles.foot_theme : "Default - no color")
                                    font.pixelSize: 11
                                    color: theme ? theme.muted : "#888888"
                                    elide: Text.ElideRight
                                }
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                implicitWidth: 68
                                implicitHeight: 30
                                radius: 6
                                color: thFootEditMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                                border.width: 1
                                border.color: theme ? theme.border : "#35353d"
                                Text { anchors.centerIn: parent; text: "Edit "; font.pixelSize: 11; font.bold: true; color: theme ? theme.text : "#ffffff" }
                                MouseArea {
                                    id: thFootEditMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (backend) backend.editFile(backend.configHome + "/hypr/UserConfigs/foot.ini");
                                    }
                                }
                            }

                            Rectangle {
                                implicitWidth: 80
                                implicitHeight: 30
                                radius: 6
                                color: thFootMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                                border.width: 1
                                border.color: theme ? theme.accent : "#cba6f7"
                                Text { anchors.centerIn: parent; text: "Change 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                                MouseArea {
                                    id: thFootMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        themeModal.open("foot", "Foot", backend && backend.toggles ? backend.toggles.foot_theme : "");
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: theme ? theme.border : "#303036"
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                width: 8
                                height: 8
                                radius: 4
                                color: (backend && backend.toggles && backend.toggles.foot_server_running)
                                    ? (theme ? theme.good : "#a6e3a1")
                                    : (theme ? theme.muted : "#666666")
                            }

                            Text {
                                text: "Foot Server: " + (backend && backend.toggles && backend.toggles.foot_server_running ? "Running" : "Stopped")
                                font.pixelSize: 11
                                font.bold: true
                                color: (backend && backend.toggles && backend.toggles.foot_server_running)
                                    ? (theme ? theme.good : "#a6e3a1")
                                    : (theme ? theme.muted : "#888888")
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                implicitWidth: 58
                                implicitHeight: 26
                                radius: 5
                                opacity: !(backend && backend.toggles && backend.toggles.foot_server_running) ? 1.0 : 0.45
                                color: footStartMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                                border.width: 1
                                border.color: theme ? theme.good : "#a6e3a1"
                                Text { anchors.centerIn: parent; text: "Start"; font.pixelSize: 10; font.bold: true; color: theme ? theme.good : "#a6e3a1" }
                                MouseArea {
                                    id: footStartMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !(backend && backend.toggles && backend.toggles.foot_server_running)
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (backend) backend.footServerAction("start");
                                    }
                                }
                            }

                            Rectangle {
                                implicitWidth: 58
                                implicitHeight: 26
                                radius: 5
                                opacity: (backend && backend.toggles && backend.toggles.foot_server_running) ? 1.0 : 0.45
                                color: footStopMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                                border.width: 1
                                border.color: theme ? theme.bad : "#f38ba8"
                                Text { anchors.centerIn: parent; text: "Stop"; font.pixelSize: 10; font.bold: true; color: theme ? theme.bad : "#f38ba8" }
                                MouseArea {
                                    id: footStopMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !!(backend && backend.toggles && backend.toggles.foot_server_running)
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (backend) backend.footServerAction("stop");
                                    }
                                }
                            }

                            Rectangle {
                                implicitWidth: 64
                                implicitHeight: 26
                                radius: 5
                                color: footRestartMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                                border.width: 1
                                border.color: theme ? theme.accent : "#cba6f7"
                                Text { anchors.centerIn: parent; text: "Restart"; font.pixelSize: 10; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                                MouseArea {
                                    id: footRestartMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (backend) backend.footServerAction("restart");
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                text: "Start on Login: " + (backend && backend.toggles && backend.toggles.foot_server_enabled ? "Enabled" : "Disabled")
                                font.pixelSize: 11
                                color: (backend && backend.toggles && backend.toggles.foot_server_enabled)
                                    ? (theme ? theme.good : "#a6e3a1")
                                    : (theme ? theme.muted : "#888888")
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                implicitWidth: 118
                                implicitHeight: 26
                                radius: 5
                                color: footStartupMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                                border.width: 1
                                border.color: (backend && backend.toggles && backend.toggles.foot_server_enabled)
                                    ? (theme ? theme.good : "#a6e3a1")
                                    : (theme ? theme.accent : "#cba6f7")
                                Text {
                                    anchors.centerIn: parent
                                    text: (backend && backend.toggles && backend.toggles.foot_server_enabled)
                                        ? "Disable Startup"
                                        : "Enable on Startup"
                                    font.pixelSize: 10
                                    font.bold: true
                                    color: (backend && backend.toggles && backend.toggles.foot_server_enabled)
                                        ? (theme ? theme.good : "#a6e3a1")
                                        : (theme ? theme.accent : "#cba6f7")
                                }
                                MouseArea {
                                    id: footStartupMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (backend) {
                                            backend.footServerAction(
                                                (backend.toggles && backend.toggles.foot_server_enabled) ? "disable" : "enable"
                                            );
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                // 12: Superfile (spf) Theme
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 68
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 10

                        Text {
                            text: "󰝰"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 28
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: "Superfile Theme"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            Text {
                                text: "Current: " + (backend && backend.toggles && backend.toggles.superfile_theme ? backend.toggles.superfile_theme : "Set by wallpaper")
                                font.pixelSize: 11
                                color: theme ? theme.muted : "#888888"
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            implicitWidth: 68
                            implicitHeight: 30
                            radius: 6
                            color: thSpfEditMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.border : "#35353d"
                            Text { anchors.centerIn: parent; text: "Edit "; font.pixelSize: 11; font.bold: true; color: theme ? theme.text : "#ffffff" }
                            MouseArea {
                                id: thSpfEditMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (backend) backend.editFile(backend.configHome + "/superfile/config.toml");
                                }
                            }
                        }

                        Rectangle {
                            implicitWidth: 80
                            implicitHeight: 30
                            radius: 6
                            color: thSpfMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.accent : "#cba6f7"
                            Text { anchors.centerIn: parent; text: "Change 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                            MouseArea {
                                id: thSpfMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    themeModal.open("superfile", "Superfile", backend && backend.toggles ? backend.toggles.superfile_theme : "");
                                }
                            }
                        }
                    }
                }
            }
        }

        // Status Feedback Bar
        Rectangle {
            visible: backend && backend.statusMessage && backend.statusMessage.length > 0
            Layout.fillWidth: true
            implicitHeight: 34
            radius: 6
            color: theme ? theme.surface : "#1c1c20"
            border.width: 1
            border.color: theme ? theme.border : "#303036"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 6

                Text {
                    text: backend && backend.statusType === "error" ? "⚠" : (backend && backend.statusType === "success" ? "✓" : "ℹ")
                    font.pixelSize: 12
                    color: backend && backend.statusType === "error"
                        ? (theme ? theme.bad : "#f38ba8")
                        : (backend && backend.statusType === "success" ? (theme ? theme.good : "#a6e3a1") : (theme ? theme.info : "#89b4fa"))
                }

                Text {
                    Layout.fillWidth: true
                    text: backend ? backend.statusMessage : ""
                    font.family: theme ? theme.fontFamily : "sans-serif"
                    font.pixelSize: 11
                    color: backend && backend.statusType === "error"
                        ? (theme ? theme.bad : "#f38ba8")
                        : (backend && backend.statusType === "success" ? (theme ? theme.good : "#a6e3a1") : (theme ? theme.muted : "#aaaaaa"))
                    elide: Text.ElideRight
                }
            }
        }
    }

    ThemeSelectionModal {
        id: themeModal
        anchors.fill: parent
        theme: themesView.theme
        backend: themesView.backend
    }
}
