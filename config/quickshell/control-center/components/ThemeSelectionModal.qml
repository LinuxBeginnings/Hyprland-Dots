// Modal dialog for selecting global, Rofi, terminal and shell themes (Global, Rofi, Kitty, Ghostty, Witty, Foot, Oh-My-Zsh) with apply / cancel

import QtQuick
import QtQuick.Layouts

Item {
    id: themeModal

    property var theme: null
    property var backend: null
    property bool visibleModal: backend && backend.themeDialogVisible
    property string selectedTheme: ""

    anchors.fill: parent
    visible: visibleModal

    function open(terminal, terminalName, currentTheme) {
        selectedTheme = currentTheme || "";
        searchInput.text = "";
        if (backend) {
            backend.openThemeDialog(terminal, terminalName, currentTheme);
        }
    }

    onVisibleChanged: {
        if (!visible) return;
        searchInput.text = "";
        searchInput.forceActiveFocus();
    }

    function close() {
        if (backend) {
            backend.closeThemeDialog();
        }
    }

    // Modal Background Backdrop
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.65

        MouseArea {
            anchors.fill: parent
            onClicked: themeModal.close()
        }
    }

    // Modal Card Window
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(520, parent.width - 40)
        height: Math.min(580, parent.height - 40)
        radius: 12
        color: theme ? theme.bg : "#161618"
        border.width: 1
        border.color: theme ? theme.border : "#35353d"
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 12

            // Header Row
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: backend ? (
                        backend.activeThemeTerminal === "global" ? "󰏘" :
                        backend.activeThemeTerminal === "rofi" ? "󰀻" :
                        backend.activeThemeTerminal === "kitty" ? "󰄛" :
                        backend.activeThemeTerminal === "ghostty" ? "󰊠" :
                        backend.activeThemeTerminal === "witty" ? "󰞷" :
                        backend.activeThemeTerminal === "foot" ? "󰽒" : ""
                    ) : "󰏘"
                    font.family: theme ? theme.iconFont : "sans-serif"
                    font.pixelSize: 22
                    color: theme ? theme.accent : "#cba6f7"
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: (backend ? backend.activeThemeTerminalName : "Terminal") + " Theme Selection"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 15
                        font.bold: true
                        color: theme ? theme.text : "#ffffff"
                    }

                    Text {
                        text: "Current: " + (backend && backend.activeThemeCurrent ? backend.activeThemeCurrent : "Default")
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 11
                        color: theme ? theme.muted : "#888888"
                    }
                }

                // Close (X) Button
                Rectangle {
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: 14
                    color: closeMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: theme ? theme.iconFont : "sans-serif"
                        font.pixelSize: 14
                        color: theme ? theme.muted : "#888888"
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: themeModal.close()
                    }
                }
            }

            // Divider
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: theme ? theme.border : "#35353d"
            }

            // Search Filter Input Box
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: 8
                color: theme ? theme.surfaceAlt : "#222228"
                border.width: 1
                border.color: searchInput.activeFocus ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.border : "#35353d")

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Text {
                        text: "󰍉"
                        font.family: theme ? theme.iconFont : "sans-serif"
                        font.pixelSize: 14
                        color: theme ? theme.muted : "#888888"
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        verticalAlignment: TextInput.AlignVCenter
                        color: theme ? theme.text : "#ffffff"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 12
                        selectionColor: theme ? theme.accent : "#cba6f7"
                        selectedTextColor: theme ? theme.accentInk : "#161618"
                        clip: true

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: searchInput.text === ""
                            text: "Search themes..."
                            color: theme ? theme.muted : "#666666"
                            font: searchInput.font
                        }
                    }

                    Rectangle {
                        visible: searchInput.text.length > 0
                        implicitWidth: 18
                        implicitHeight: 18
                        radius: 9
                        color: clearMouse.containsMouse ? (theme ? theme.hover : "#333338") : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 10
                            color: theme ? theme.muted : "#888888"
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: searchInput.text = ""
                        }
                    }
                }
            }

            // Theme List View in Box
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 8
                color: theme ? theme.surface : "#1c1c20"
                border.width: 1
                border.color: theme ? theme.border : "#303036"
                clip: true

                ListView {
                    id: themeListView
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4
                    clip: true

                    model: {
                        if (!backend || !backend.currentTerminalThemes) return [];
                        var all = backend.currentTerminalThemes;
                        var q = searchInput.text.trim().toLowerCase();
                        if (q.length === 0) return all;
                        var filtered = [];
                        for (var i = 0; i < all.length; i++) {
                            if (all[i].toLowerCase().indexOf(q) !== -1) {
                                filtered.push(all[i]);
                            }
                        }
                        return filtered;
                    }

                    delegate: Rectangle {
                        id: rowDelegate
                        width: themeListView.width
                        implicitHeight: 38
                        radius: 6

                        readonly property bool isSelected: themeModal.selectedTheme === modelData
                        readonly property bool isCurrentActive: backend && backend.activeThemeCurrent === modelData

                        color: isSelected
                            ? (theme ? theme.hover : "#2c2c36")
                            : (rowMouse.containsMouse ? (theme ? theme.surfaceAlt : "#222228") : "transparent")

                        border.width: isSelected ? 1 : 0
                        border.color: isSelected ? (theme ? theme.accent : "#cba6f7") : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 10

                            // Selection Indicator Circle
                            Rectangle {
                                width: 16
                                height: 16
                                radius: 8
                                color: rowDelegate.isSelected ? (theme ? theme.accent : "#cba6f7") : "transparent"
                                border.width: 1.5
                                border.color: rowDelegate.isSelected ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#666666")

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 6
                                    height: 6
                                    radius: 3
                                    color: theme ? theme.accentInk : "#141416"
                                    visible: rowDelegate.isSelected
                                }
                            }

                            // Theme Name
                            Text {
                                Layout.fillWidth: true
                                text: modelData
                                font.family: theme ? theme.fontFamily : "sans-serif"
                                font.pixelSize: 12
                                font.bold: rowDelegate.isSelected || rowDelegate.isCurrentActive
                                color: rowDelegate.isSelected
                                    ? (theme ? theme.accent : "#cba6f7")
                                    : (rowDelegate.isCurrentActive ? (theme ? theme.text : "#ffffff") : (theme ? theme.text : "#cccccc"))
                                elide: Text.ElideRight
                            }

                            // "Active" pill indicator
                            Rectangle {
                                visible: rowDelegate.isCurrentActive
                                implicitWidth: activeText.implicitWidth + 10
                                implicitHeight: 18
                                radius: 4
                                color: theme ? theme.surfaceAlt : "#26262e"
                                border.width: 1
                                border.color: theme ? theme.accent : "#cba6f7"

                                Text {
                                    id: activeText
                                    anchors.centerIn: parent
                                    text: "Current"
                                    font.family: theme ? theme.fontFamily : "sans-serif"
                                    font.pixelSize: 9
                                    font.bold: true
                                    color: theme ? theme.accent : "#cba6f7"
                                }
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                themeModal.selectedTheme = modelData;
                            }
                        }
                    }

                    // Empty / Loading state
                    Text {
                        anchors.centerIn: parent
                        visible: themeListView.count === 0
                        text: (backend && backend.busy) ? "Loading themes..." : "No themes found"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 12
                        color: theme ? theme.muted : "#888888"
                    }
                }
            }

            // Action Buttons Bar (Cancel / Apply)
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Item { Layout.fillWidth: true }

                // Cancel Button
                Rectangle {
                    implicitWidth: 90
                    implicitHeight: 34
                    radius: 6
                    color: cancelMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surface : "#202024")
                    border.width: 1
                    border.color: theme ? theme.border : "#35353d"

                    Text {
                        anchors.centerIn: parent
                        text: "Cancel"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 12
                        font.bold: true
                        color: theme ? theme.text : "#ffffff"
                    }

                    MouseArea {
                        id: cancelMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: themeModal.close()
                    }
                }

                // Apply Button
                Rectangle {
                    implicitWidth: 100
                    implicitHeight: 34
                    radius: 6
                    enabled: themeModal.selectedTheme.length > 0
                    opacity: enabled ? 1.0 : 0.5
                    color: applyMouse.containsMouse ? (theme ? theme.hover : "#cba6f7") : (theme ? theme.accent : "#cba6f7")
                    border.width: 1
                    border.color: theme ? theme.accent : "#cba6f7"

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: "󰄬"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 12
                            color: theme ? theme.accentInk : "#141416"
                        }

                        Text {
                            text: "Apply"
                            font.family: theme ? theme.fontFamily : "sans-serif"
                            font.pixelSize: 12
                            font.bold: true
                            color: theme ? theme.accentInk : "#141416"
                        }
                    }

                    MouseArea {
                        id: applyMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (backend && themeModal.selectedTheme.length > 0) {
                                backend.applyTerminalTheme(backend.activeThemeTerminal, themeModal.selectedTheme);
                            }
                            themeModal.close();
                        }
                    }
                }
            }
        }
    }
}
