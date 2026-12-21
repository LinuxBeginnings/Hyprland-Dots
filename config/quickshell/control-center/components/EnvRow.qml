// One environment variable row.
//
// The toggle is the line in user_env.lua: on is an active hl.env(...) statement,
// off is the same statement commented out, which is what WaybarFont.sh and
// copy.sh already write when they clear an override. A row that only exists in
// lua/env.lua has no toggle - the shipped file sets it unconditionally, so there
// is no line of yours to switch off - and shows the value it ships with.
//
// `revision` is bumped by the editor whenever a row is changed in place. Every
// value below reads it, so editing a row updates the row without the editor
// having to rebuild the list, which would drop the focus of the field being
// typed in.

import QtQuick
import QtQuick.Layouts

Item {
    id: row

    property var theme: null
    property var entry: null
    property int revision: 0

    signal toggled()
    signal valueEdited(var newValue)
    signal resetRequested()
    signal deleteRequested()

    readonly property var rowData: {
        row.revision;
        return row.entry ? row.entry : ({});
    }

    readonly property string variable: rowData.name !== undefined ? String(rowData.name) : ""
    readonly property string currentValue: rowData.value !== undefined && rowData.value !== null ? String(rowData.value) : ""
    readonly property string shippedValue: rowData.default !== undefined && rowData.default !== null ? String(rowData.default) : ""
    readonly property bool locked: rowData.readonly === true
    readonly property bool owned: rowData.owned === true
    readonly property bool lineEnabled: rowData.enabled !== false
    readonly property bool hasDefault: rowData.has_default === true
    readonly property bool modified: owned && !locked
        && (hasDefault ? currentValue !== shippedValue : true)

    // A shipped value is editable: typing a new one takes the variable over and
    // writes the override to user_env.lua. A line you switched off is not, so
    // the remembered value cannot be changed behind the switch.
    readonly property bool editable: !locked && (!owned || lineEnabled)

    readonly property string tag: {
        if (locked) return "readonly";
        if (!owned) return "system";
        return lineEnabled ? "user" : "disabled";
    }
    readonly property color tagColor: {
        if (!theme) return "#888888";
        if (tag === "user") return theme.accent;
        if (tag === "disabled") return theme.warning;
        return theme.muted;
    }

    implicitHeight: 46

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: rowMouse.containsMouse ? (theme ? theme.hover : "#24242a") : (theme ? theme.surfaceAlt : "#222228")

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 10

            // Enable / disable, for the rows the user file owns.
            Rectangle {
                implicitWidth: 18
                implicitHeight: 18
                radius: 4
                opacity: row.owned && !row.locked ? 1.0 : 0.0
                color: row.lineEnabled ? (theme ? theme.accent : "#cba6f7") : "transparent"
                border.width: 1
                border.color: theme ? theme.accent : "#cba6f7"

                Text {
                    anchors.centerIn: parent
                    visible: row.lineEnabled
                    text: "✓"
                    font.pixelSize: 11
                    font.bold: true
                    color: theme ? theme.accentInk : "#111111"
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: row.owned && !row.locked
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row.toggled()
                }
            }

            // Name, and what a disabled line falls back to.
            ColumnLayout {
                Layout.preferredWidth: 210
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: row.variable
                    font.family: theme ? theme.fontFamily : "monospace"
                    font.pixelSize: 12
                    font.bold: row.owned
                    color: row.lineEnabled || !row.owned
                        ? (theme ? theme.text : "#ffffff")
                        : (theme ? theme.muted : "#8a8a8a")
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    visible: row.owned && !row.lineEnabled && row.hasDefault
                    text: "falls back to " + row.shippedValue
                    font.family: theme ? theme.fontFamily : "sans-serif"
                    font.pixelSize: 9
                    color: theme ? theme.muted : "#7a7a7a"
                    elide: Text.ElideRight
                }
            }

            // Value
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 26
                radius: 4
                color: theme ? theme.surface : "#1a1a1e"
                border.width: 1
                border.color: valueInput.activeFocus ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.border : "#35353d")
                opacity: row.editable ? 1.0 : 0.6

                TextInput {
                    id: valueInput
                    anchors.fill: parent
                    anchors.margins: 5
                    enabled: row.editable
                    text: row.currentValue
                    font.family: theme ? theme.fontFamily : "monospace"
                    font.pixelSize: 11
                    font.strikeout: row.owned && !row.lineEnabled
                    color: row.owned && !row.lineEnabled
                        ? (theme ? theme.muted : "#8a8a8a")
                        : (theme ? theme.text : "#ffffff")
                    clip: true
                    selectByMouse: true
                    onTextEdited: row.valueEdited(text)
                    onEditingFinished: row.valueEdited(text)

                    Text {
                        anchors.fill: parent
                        text: "value"
                        font: parent.font
                        color: theme ? theme.muted : "#666666"
                        visible: !valueInput.text && !valueInput.activeFocus
                    }
                }
            }

            // Where the value comes from
            Rectangle {
                implicitWidth: tagLabel.implicitWidth + 12
                implicitHeight: 18
                radius: 9
                color: "transparent"
                border.width: 1
                border.color: row.tagColor

                Text {
                    id: tagLabel
                    anchors.centerIn: parent
                    text: row.tag
                    font.family: theme ? theme.fontFamily : "sans-serif"
                    font.pixelSize: 9
                    color: row.tagColor
                }
            }

            // Back to the shipped value, or gone when it has none. Always laid
            // out, so a value that differs from the default does not resize the
            // field while it is being typed in.
            Rectangle {
                implicitWidth: 24
                implicitHeight: 24
                radius: 12
                opacity: row.modified ? 1.0 : 0.0
                color: resetMouse.containsMouse ? (theme ? theme.hover : "#303038") : "transparent"
                border.width: 1
                border.color: theme ? theme.warning : "#f9e2af"

                Text {
                    anchors.centerIn: parent
                    text: "↺"
                    font.pixelSize: 11
                    color: theme ? theme.warning : "#f9e2af"
                }

                MouseArea {
                    id: resetMouse
                    anchors.fill: parent
                    enabled: row.modified
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row.resetRequested()
                }
            }

            // Delete the line
            Rectangle {
                implicitWidth: 26
                implicitHeight: 26
                radius: 4
                opacity: row.owned && !row.locked ? 1.0 : 0.0
                color: delMouse.containsMouse ? (theme ? theme.bad : "#f38ba8") : "transparent"
                border.width: 1
                border.color: theme ? theme.border : "#35353d"

                Text {
                    anchors.centerIn: parent
                    text: "🗑"
                    font.pixelSize: 11
                }

                MouseArea {
                    id: delMouse
                    anchors.fill: parent
                    enabled: row.owned && !row.locked
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row.deleteRequested()
                }
            }
        }
    }
}
