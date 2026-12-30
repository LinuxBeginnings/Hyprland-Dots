// Calculator popup: a centred card that starts hidden. The launcher script
// (QsCalculator.sh) opens it through the IPC handler in shell.qml.
//
// Modes: Standard, Scientific, Programmer, Units. A slide switch in the header
// selects the system theme (wallust) or Catppuccin dark; wallust is default.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: panel

    property Theme theme: null
    property bool shown: false
    property string mode: "standard"

    readonly property int cardWidth: {
        switch (mode) {
        case "scientific": return 560;
        case "programmer": return 580;
        case "converter": return 560;
        }
        return 430;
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
    WlrLayershell.namespace: "quickshell:calculator"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var modes: [
        { key: "standard", label: "Standard" },
        { key: "scientific", label: "Scientific" },
        { key: "programmer", label: "Programmer" },
        { key: "converter", label: "Units" }
    ]

    function dispatchKey(key) {
        switch (mode) {
        case "standard": standardView.handleKey(key); break;
        case "scientific": scientificView.handleKey(key); break;
        case "programmer": programmerView.handleKey(key); break;
        case "converter": converterView.handleKey(key); break;
        }
    }

    // Click outside the card closes the panel.
    MouseArea {
        anchors.fill: parent
        visible: panel.shown
        onClicked: panel.shown = false
    }

    Item {
        id: cardHost
        anchors.centerIn: parent
        width: panel.cardWidth
        height: card.height + 10
        visible: panel.shown

        // Drop shadow under the card.
        Rectangle {
            anchors.fill: card
            anchors.topMargin: 7
            anchors.leftMargin: 2
            anchors.rightMargin: 2
            radius: 20
            color: "#000000"
            opacity: 0.45
        }

        Rectangle {
            id: card

            width: parent.width
            height: content.implicitHeight + 32
            radius: 16
            gradient: Gradient {
                GradientStop { position: 0.0; color: panel.theme ? Qt.lighter(panel.theme.bg, 1.30) : "#26262a" }
                GradientStop { position: 0.42; color: panel.theme ? panel.theme.bg : "#161618" }
                GradientStop { position: 1.0; color: panel.theme ? Qt.darker(panel.theme.bg, 1.35) : "#0c0c0e" }
            }
            border.width: 1
            border.color: panel.theme ? Qt.lighter(panel.theme.border, 1.25) : "#4c4c55"
            clip: false
            focus: panel.shown

            // Frame bevel: light top edge, dark bottom edge.
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 1
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 1
                radius: 0.5
                color: "#ffffff"
                opacity: 0.12
            }
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottomMargin: 1
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                height: 2
                radius: 1
                color: "#000000"
                opacity: 0.35
            }

            Behavior on width {
                NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
            }

        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Escape) {
                panel.shown = false;
                event.accepted = true;
                return;
            }
            var key = event.text;
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                key = "=";
            } else if (event.key === Qt.Key_Backspace) {
                key = "back";
            } else if (event.key === Qt.Key_Delete) {
                key = "clear";
            }
            if (!key || key.length === 0) return;
            panel.dispatchKey(key);
            event.accepted = true;
        }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: content
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 14
            spacing: 10

            // Header: title, theme slide switch, close.
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    width: 3
                    height: 16
                    radius: 1.5
                    color: panel.theme ? panel.theme.accent : "#cba6f7"
                }

                Text {
                    text: "Calculator"
                    font.family: panel.theme ? panel.theme.fontFamily : "sans-serif"
                    font.pixelSize: 18
                    font.bold: true
                    color: panel.theme ? panel.theme.text : "#e6e1e8"
                }

                Item { Layout.fillWidth: true }

                // Theme slide switch: left = System (wallust), right = Catppuccin.
                Rectangle {
                    id: themeSwitch
                    implicitWidth: 210
                    implicitHeight: 32
                    radius: 16
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: panel.theme ? Qt.darker(panel.theme.surface, 1.25) : "#1a1a1d" }
                        GradientStop { position: 1.0; color: panel.theme ? panel.theme.surface : "#232326" }
                    }
                    border.width: 1
                    border.color: panel.theme ? panel.theme.border : "#3a3a3f"

                    readonly property bool catppuccin: panel.theme && panel.theme.mode === "catppuccin"

                    Rectangle {
                        width: (parent.width - 4) / 2
                        height: parent.height - 4
                        y: 2
                        x: themeSwitch.catppuccin ? parent.width - width - 2 : 2
                        radius: 14
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: panel.theme ? Qt.lighter(panel.theme.accent, 1.16) : "#d4b5f9" }
                            GradientStop { position: 1.0; color: panel.theme ? Qt.darker(panel.theme.accent, 1.12) : "#b48fe0" }
                        }
                        border.width: 1
                        border.color: panel.theme ? Qt.lighter(panel.theme.accent, 1.25) : "#e0c7ff"
                        Behavior on x {
                            NumberAnimation { duration: 130; easing.type: Easing.OutQuad }
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 4
                        anchors.rightMargin: 4
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: "System"
                            font.family: panel.theme ? panel.theme.fontFamily : "sans-serif"
                            font.pixelSize: 12
                            font.bold: !themeSwitch.catppuccin
                            color: !themeSwitch.catppuccin
                                ? (panel.theme ? panel.theme.accentInk : "#161618")
                                : (panel.theme ? panel.theme.muted : "#a9a3ab")
                        }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: "Catppuccin"
                            font.family: panel.theme ? panel.theme.fontFamily : "sans-serif"
                            font.pixelSize: 12
                            font.bold: themeSwitch.catppuccin
                            color: themeSwitch.catppuccin
                                ? (panel.theme ? panel.theme.accentInk : "#161618")
                                : (panel.theme ? panel.theme.muted : "#a9a3ab")
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (panel.theme) panel.theme.toggleMode();
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: 16
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: closeMouse.containsMouse
                            ? (panel.theme ? Qt.lighter(panel.theme.hover, 1.25) : "#34343a")
                            : (panel.theme ? Qt.lighter(panel.theme.surface, 1.25) : "#2c2c31") }
                        GradientStop { position: 1.0; color: closeMouse.containsMouse
                            ? (panel.theme ? panel.theme.hover : "#26262a")
                            : (panel.theme ? panel.theme.surface : "#232326") }
                    }
                    border.width: 1
                    border.color: panel.theme ? panel.theme.border : "#3a3a3f"

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: panel.theme ? panel.theme.iconFont : "sans-serif"
                        font.pixelSize: 15
                        color: panel.theme ? panel.theme.text : "#e6e1e8"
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

            // Mode tabs.
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: panel.modes

                    delegate: CalcButton {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 36
                        theme: panel.theme
                        label: modelData.label
                        variant: "func"
                        active: panel.mode === modelData.key
                        onClicked: panel.mode = modelData.key
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: panel.theme ? panel.theme.border : "#3a3a3f"
            }

            // Active view.
            Item {
                id: viewArea
                Layout.fillWidth: true
                implicitHeight: {
                    switch (panel.mode) {
                    case "standard": return standardView.implicitHeight;
                    case "scientific": return scientificView.implicitHeight;
                    case "programmer": return programmerView.implicitHeight;
                    case "converter": return converterView.implicitHeight;
                    }
                    return 0;
                }

                StandardView {
                    id: standardView
                    width: viewArea.width
                    visible: panel.mode === "standard"
                    theme: panel.theme
                    core: standardCore
                }

                ScientificView {
                    id: scientificView
                    width: viewArea.width
                    visible: panel.mode === "scientific"
                    theme: panel.theme
                    core: scientificCore
                }

                ProgrammerView {
                    id: programmerView
                    width: viewArea.width
                    visible: panel.mode === "programmer"
                    theme: panel.theme
                }

                ConverterView {
                    id: converterView
                    width: viewArea.width
                    visible: panel.mode === "converter"
                    theme: panel.theme
                }
            }

            Text {
                Layout.fillWidth: true
                text: "Type on the keyboard or click. Esc closes."
                font.family: panel.theme ? panel.theme.fontFamily : "sans-serif"
                font.pixelSize: 11
                color: panel.theme ? panel.theme.muted : "#a9a3ab"
            }
        }
        }
    }

    ExpressionCore {
        id: standardCore
    }

    ExpressionCore {
        id: scientificCore
    }
}
