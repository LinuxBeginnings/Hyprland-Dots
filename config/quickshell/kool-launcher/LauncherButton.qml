// 3D button component for kool-launcher with drop shadow, three-stop gradient,
// specular top highlight bevel, dark bottom bevel, and press-down translation.

import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property Theme theme: null
    property string iconText: ""
    property string label: ""
    property bool active: false
    property bool disabled: false
    property int buttonRadius: 12
    property int horizontalPadding: 14
    property int fontSize: 13
    property real bgOpacity: 0.92

    signal clicked()

    implicitWidth: row.implicitWidth + horizontalPadding * 2
    implicitHeight: 40
    opacity: disabled ? 0.38 : 1.0

    readonly property color baseColor: {
        if (!theme) return active ? "#b794b8" : "#18181c";
        if (active) {
            return mouse.containsMouse && !disabled
                ? Qt.lighter(theme.accent, 1.10)
                : theme.accent;
        }
        if (mouse.containsMouse && !disabled) {
            return Qt.lighter(theme.surfaceAlt, 1.18);
        }
        return theme.bg;
    }

    // 3D Drop Shadow
    Rectangle {
        anchors.fill: faceRect
        anchors.topMargin: mouse.pressed && !root.disabled ? 1 : 4
        anchors.leftMargin: 1
        anchors.rightMargin: 1
        radius: root.buttonRadius
        color: "#000000"
        opacity: root.active ? 0.52 : 0.42
        Behavior on anchors.topMargin { NumberAnimation { duration: 60 } }
    }

    // Button 3D Face
    Rectangle {
        id: faceRect
        anchors.fill: parent
        radius: root.buttonRadius
        opacity: root.active ? 1.0 : root.bgOpacity

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: root.active
                    ? Qt.lighter(root.baseColor, 1.18)
                    : Qt.lighter(root.baseColor, 1.28)
            }
            GradientStop {
                position: 0.48
                color: root.baseColor
            }
            GradientStop {
                position: 1.0
                color: Qt.darker(root.baseColor, 1.26)
            }
        }

        border.width: 1
        border.color: root.active
            ? (root.theme ? Qt.lighter(root.theme.accent, 1.28) : "#dfc2e0")
            : (mouse.containsMouse && !root.disabled
                ? (root.theme ? root.theme.accent : "#b794b8")
                : (root.theme ? Qt.lighter(root.theme.border, 1.15) : "#3a3a44"))

        transform: Translate {
            y: mouse.pressed && !root.disabled ? 2 : 0
            Behavior on y { NumberAnimation { duration: 60 } }
        }

        // Top specular highlight bevel
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 1
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            height: 1
            radius: 0.5
            color: "#ffffff"
            opacity: root.active ? 0.38 : 0.16
        }

        // Bottom dark shadow bevel
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottomMargin: 1
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            height: 2
            radius: 1
            color: "#000000"
            opacity: 0.35
        }

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: root.iconText !== "" && root.label !== "" ? 7 : 0

            Text {
                visible: root.iconText !== ""
                text: root.iconText
                font.family: root.theme ? root.theme.iconFont : "JetBrainsMono Nerd Font"
                font.pixelSize: root.fontSize + 1
                font.bold: root.active
                color: root.active
                    ? (root.theme ? root.theme.accentInk : "#141418")
                    : (root.theme ? root.theme.text : "#e6e1e8")
            }

            Text {
                visible: root.label !== ""
                text: root.label
                font.family: root.theme ? root.theme.fontFamily : "JetBrainsMono Nerd Font"
                font.pixelSize: root.fontSize
                font.bold: root.active
                color: root.active
                    ? (root.theme ? root.theme.accentInk : "#141418")
                    : (root.theme ? root.theme.text : "#e6e1e8")
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: !root.disabled
        hoverEnabled: true
        cursorShape: root.disabled ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
