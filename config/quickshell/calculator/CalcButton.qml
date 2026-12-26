// One calculator button. Variants pick the colour role:
//   digit  neutral surface      op     accent text on raised surface
//   func   muted text           accent primary action (equals)
//   danger red text (AC)
// The face is a three-stop gradient with a light top bevel and a dark bottom
// edge, and it shifts down 2 px while pressed.

import QtQuick

Rectangle {
    id: button

    property Theme theme: null
    property string label: ""
    property string variant: "digit"
    property bool active: false
    property bool disabled: false
    signal clicked()

    readonly property color face: {
        if (!theme) return "#2a2a2f";
        if (active) return theme.accent;
        if (hover.containsMouse && !disabled) {
            switch (variant) {
            case "accent": return Qt.lighter(theme.accent, 1.12);
            case "op": return Qt.lighter(theme.surfaceAlt, 1.22);
            case "func": return Qt.lighter(theme.surface, 1.35);
            case "danger": return Qt.lighter(theme.surfaceAlt, 1.22);
            default: return Qt.lighter(theme.surface, 1.35);
            }
        }
        switch (variant) {
        case "accent": return theme.accent;
        case "op": return theme.surfaceAlt;
        case "func": return theme.surface;
        case "danger": return theme.surfaceAlt;
        default: return theme.surface;
        }
    }

    implicitWidth: 64
    implicitHeight: 50
    radius: 12
    opacity: disabled ? 0.32 : 1

    gradient: Gradient {
        GradientStop { position: 0.0; color: button.active ? Qt.lighter(button.face, 1.18) : Qt.lighter(button.face, 1.30) }
        GradientStop { position: 0.48; color: button.face }
        GradientStop { position: 1.0; color: Qt.darker(button.face, 1.24) }
    }
    border.width: 1
    border.color: active
        ? (theme ? theme.accent : "#cba6f7")
        : (theme ? Qt.darker(theme.border, 1.10) : "#2c2c32")

    transform: Translate {
        y: hover.pressed && !button.disabled ? 2 : 0
        Behavior on y { NumberAnimation { duration: 60 } }
    }

    // Top bevel highlight.
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 2
        anchors.leftMargin: 5
        anchors.rightMargin: 5
        height: 1
        radius: 0.5
        color: "#ffffff"
        opacity: button.active ? 0.40 : 0.16
    }

    // Bottom bevel shadow.
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottomMargin: 2
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        height: 2
        radius: 1
        color: "#000000"
        opacity: 0.30
    }

    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -1
        text: button.label
        font.family: button.theme ? button.theme.fontFamily : "sans-serif"
        font.pixelSize: button.label.length > 8 ? 12
            : (button.label.length > 3 ? 14 : 19)
        font.bold: button.variant === "accent" || button.active
        color: {
            if (!button.theme) return "#ffffff";
            if (button.active) return button.theme.accentInk;
            switch (button.variant) {
            case "accent": return button.theme.accentInk;
            case "op": return button.theme.accent;
            case "danger": return button.theme.bad;
            case "func": return button.theme.muted;
            default: return button.theme.text;
            }
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        enabled: !button.disabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
