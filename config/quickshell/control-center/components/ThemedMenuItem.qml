// Menu row for the Control Center's context menus.
//
// QtQuick.Controls' MenuItem takes its font and colours from the platform
// style, so a menu opened over the themed UI came up in the system font and
// elided its own labels. This draws the row from the theme instead.

import QtQuick
import QtQuick.Controls

MenuItem {
    id: control

    property var theme: null

    font.family: theme ? theme.fontFamily : "sans-serif"
    font.pixelSize: 12

    // Fixed rather than content-sized: a Menu laid out from its longest label
    // was constrained by the delegate that opened it and elided every entry.
    implicitWidth: 240

    contentItem: Text {
        id: label
        text: control.text
        font: control.font
        color: !control.enabled
            ? (theme ? theme.muted : "#777777")
            : (control.highlighted ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.text : "#ffffff"))
        verticalAlignment: Text.AlignVCenter
        leftPadding: 10
        rightPadding: 10
    }

    background: Rectangle {
        implicitWidth: 240
        implicitHeight: 30
        radius: 4
        color: control.highlighted ? (theme ? theme.hover : "#2c2c34") : "transparent"
    }
}
