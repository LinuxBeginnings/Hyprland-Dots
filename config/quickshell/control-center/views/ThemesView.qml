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
                        spacing: 14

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
                        spacing: 14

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
                        spacing: 14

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
