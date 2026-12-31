// Quick Settings switchboard view covering system toggles

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../components"

Item {
    id: togglesView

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
            theme: togglesView.theme
            helpData: togglesView.helpService ? togglesView.helpService.getHelp("toggles") : null
        }

        // Toggles Grid
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: togglesGrid.implicitHeight
            clip: true

            GridLayout {
                id: togglesGrid
                width: parent.width
                columns: 2
                rowSpacing: 12
                columnSpacing: 12

            // Toggle 1: Weather Units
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
                        text: "󰖐"
                        font.family: theme ? theme.iconFont : "sans-serif"
                        font.pixelSize: 28
                        color: theme ? theme.accent : "#cba6f7"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "Weather Units"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Text {
                            text: "Current: " + (backend && backend.toggles.weather_units === "imperial" ? "Imperial (°F)" : "Metric (°C)")
                            font.pixelSize: 11
                            color: theme ? theme.muted : "#888888"
                        }
                    }

                    Rectangle {
                        implicitWidth: 80
                        implicitHeight: 30
                        radius: 6
                        color: t1Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Switch 󰑐"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t1Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend) backend.setToggle("weather");
                            }
                        }
                    }
                }
            }

            // Toggle 2: Waybar Clock Format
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
                        text: "󰥔"
                        font.family: theme ? theme.iconFont : "sans-serif"
                        font.pixelSize: 28
                        color: theme ? theme.accent : "#cba6f7"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "Clock Format"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Text {
                            text: "Current: " + (backend && backend.toggles.clock_format === "12h" ? "12-hour (AM/PM)" : "24-hour")
                            font.pixelSize: 11
                            color: theme ? theme.muted : "#888888"
                        }
                    }

                    Rectangle {
                        implicitWidth: 80
                        implicitHeight: 30
                        radius: 6
                        color: t2Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Toggle 󰥔"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t2Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend) backend.setToggle("clock");
                            }
                        }
                    }
                }
            }

            // Toggle 3: Game Mode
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
                        text: "󰊴"
                        font.family: theme ? theme.iconFont : "sans-serif"
                        font.pixelSize: 28
                        color: theme ? theme.accent : "#cba6f7"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "Game Mode (High FPS)"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Text {
                            text: (backend && backend.toggles.game_mode ? "Active" : "Inactive") + " — disables blur, animations and shadows"
                            font.pixelSize: 11
                            color: backend && backend.toggles.game_mode ? (theme ? theme.good : "#a6e3a1") : (theme ? theme.muted : "#888888")
                        }
                    }

                    Rectangle {
                        implicitWidth: 80
                        implicitHeight: 30
                        radius: 6
                        color: t3Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Toggle 󰊴"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t3Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend) backend.setToggle("game_mode");
                            }
                        }
                    }
                }
            }

            // Toggle 4: Window Wobble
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
                        text: "󰖲"
                        font.family: theme ? theme.iconFont : "sans-serif"
                        font.pixelSize: 28
                        color: theme ? theme.accent : "#cba6f7"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "Window Wobble (0.57+)"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Text {
                            text: "Status: " + (backend && backend.toggles.wobble_enabled ? "Enabled" : "Disabled")
                            font.pixelSize: 11
                            color: theme ? theme.muted : "#888888"
                        }
                    }

                    Rectangle {
                        implicitWidth: 80
                        implicitHeight: 30
                        radius: 6
                        color: t4Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Toggle 󰖲"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t4Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend) backend.setToggle("wobble");
                            }
                        }
                    }
                }
            }

            // Toggle 5: Screen auto-rotation (convertibles; hidden until installed)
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
                        text: "⟳"
                        font.pixelSize: 28
                        color: theme ? theme.accent : "#cba6f7"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "Screen Auto-Rotation"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Text {
                            text: !(backend && backend.toggles.autorotate_installed)
                                ? "Not enabled — run copy.sh --autorotate"
                                : (backend.toggles.autorotate_enabled ? "On — follows the device" : "Off — frozen")
                            font.pixelSize: 11
                            color: backend && backend.toggles.autorotate_enabled ? (theme ? theme.good : "#a6e3a1") : (theme ? theme.muted : "#888888")
                        }
                    }

                    Rectangle {
                        implicitWidth: 80
                        implicitHeight: 30
                        radius: 6
                        opacity: backend && backend.toggles.autorotate_installed ? 1.0 : 0.5
                        color: t6Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Toggle ⟳"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t6Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            enabled: backend && backend.toggles.autorotate_installed
                            onClicked: {
                                if (backend) backend.setToggle("autorotate");
                            }
                        }
                    }
                }
            }

            // Toggle 6: Rainbow Borders mode menu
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
                        text: "󰸌"
                        font.family: theme ? theme.iconFont : "sans-serif"
                        font.pixelSize: 28
                        color: theme ? theme.accent : "#cba6f7"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "Rainbow Borders"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Text { text: "Pick Off, Original, Wallust or Gradient Flow"; font.pixelSize: 11; color: theme ? theme.muted : "#888888" }
                    }

                    Rectangle {
                        implicitWidth: 80
                        implicitHeight: 30
                        radius: 6
                        color: t5Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Open 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t5Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend) {
                                    launchRainbowProcess.command = [backend.configHome + "/hypr/scripts/Kool_Quick_Settings.sh", "--rainbow-borders"];
                                    launchRainbowProcess.running = true;
                                }
                            }
                        }
                    }
                }
            }

            // Toggle 7: Hyprland update banner (ecosystem.no_update_news)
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
                        text: "󰋼"
                        font.family: theme ? theme.iconFont : "sans-serif"
                        font.pixelSize: 28
                        color: theme ? theme.accent : "#cba6f7"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "Hyprland Update Banner"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Text {
                            text: "Status: " + (backend && backend.toggles.update_news_enabled ? "Enabled" : "Disabled")
                            font.pixelSize: 11
                            color: theme ? theme.muted : "#888888"
                        }
                    }

                    Rectangle {
                        implicitWidth: 80
                        implicitHeight: 30
                        radius: 6
                        color: t7Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Toggle"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t7Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend) backend.setToggle("update_news");
                            }
                        }
                    }
                }
            }

            // Toggle 8: Hyprland support request (ecosystem.no_donation_nag)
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
                        text: "󰋑"
                        font.family: theme ? theme.iconFont : "sans-serif"
                        font.pixelSize: 28
                        color: theme ? theme.accent : "#cba6f7"
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "Hyprland Support Request"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Text {
                            text: "Status: " + (backend && backend.toggles.donation_nag_enabled ? "Enabled" : "Disabled")
                            font.pixelSize: 11
                            color: theme ? theme.muted : "#888888"
                        }
                    }

                    Rectangle {
                        implicitWidth: 80
                        implicitHeight: 30
                        radius: 6
                        color: t8Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Toggle"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t8Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend) backend.setToggle("donation_nag");
                            }
                        }
                    }
                }
            }

            // Toggle 9: SDDM Login Wallpaper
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
                        Text { text: "Update login screen background (or in Carousel: Ctrl+S)"; font.pixelSize: 11; color: theme ? theme.muted : "#888888" }
                    }

                    Rectangle {
                        implicitWidth: 80
                        implicitHeight: 30
                        radius: 6
                        color: t9Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Set 󰍂"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t9Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend) backend.launchSddmWallpaper();
                            }
                        }
                    }
                }
            }

            // Toggle 10: Hyprlock Background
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
                        Text { text: "Update lockscreen background (or in Carousel: Ctrl+H)"; font.pixelSize: 11; color: theme ? theme.muted : "#888888" }
                    }

                    Rectangle {
                        implicitWidth: 80
                        implicitHeight: 30
                        radius: 6
                        color: t10Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Set 󰌾"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t10Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend) backend.launchHyprlockWallpaper();
                            }
                        }
                    }
                }
            }

            // Toggle 11: Wlogout Theme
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
                        color: t11Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Theme 󰐥"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t11Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend) backend.launchWlogoutTheme();
                            }
                        }
                    }
                }
            }

            // Toggle 12: Wallpaper Carousel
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
                        Text { text: "Wallpaper Carousel"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Text { text: "Deck preview (Ctrl+S for SDDM, Ctrl+H for lock)"; font.pixelSize: 11; color: theme ? theme.muted : "#888888" }
                    }

                    Rectangle {
                        implicitWidth: 80
                        implicitHeight: 30
                        radius: 6
                        color: t12Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Open 󰸉"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t12Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend) backend.launchWallpaperCarousel();
                            }
                        }
                    }
                }
            }

            // Toggle 13: Kitty Terminal Theme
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
                        color: t13Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Change 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t13Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                themeModal.open("kitty", "Kitty", backend && backend.toggles ? backend.toggles.kitty_theme : "");
                            }
                        }
                    }
                }
            }

            // Toggle 14: Ghostty Terminal Theme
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
                        color: t14Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Change 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t14Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                themeModal.open("ghostty", "Ghostty", backend && backend.toggles ? backend.toggles.ghostty_theme : "");
                            }
                        }
                    }
                }
            }

            // Toggle 15: Witty Terminal Theme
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
                        color: t15Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Change 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t15Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                themeModal.open("witty", "Witty", backend && backend.toggles ? backend.toggles.witty_theme : "");
                            }
                        }
                    }
                }
            }

            // Toggle 16: Oh-My-Zsh Theme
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
                        color: t16Mouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Change 󰑕"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accent : "#cba6f7" }
                        MouseArea {
                            id: t16Mouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                themeModal.open("zsh", "Oh-My-Zsh", backend && backend.toggles ? backend.toggles.zsh_theme : "");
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
        theme: togglesView.theme
        backend: togglesView.backend
    }

    Process {
        id: launchRainbowProcess
    }
}
