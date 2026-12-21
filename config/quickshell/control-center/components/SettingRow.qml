// One setting row: label, a control chosen from the setting type, a "modified"
// badge and a per-field reset action.

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Item {
    id: row

    property var theme: null
    property var entry: null
    property var value: null
    property bool modified: false
    property bool pending: false

    signal valueEdited(var newValue)
    signal resetRequested()

    readonly property string kind: entry ? entry.type : "string"
    readonly property bool readOnly: entry ? (entry.readonly || kind === "readonly") : true
    readonly property bool hasRange: entry && entry.min !== undefined && entry.max !== undefined
    readonly property var options: entry && entry.options ? entry.options : []
    readonly property bool isUser: row.modified || row.pending || (entry && entry.overridden)

    implicitHeight: kind === "enum" && options.length > 4 ? 72 : 44

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: row.pending
            ? (theme ? theme.surfaceAlt : "#2a2a32")
            : (rowMouse.containsMouse ? (theme ? theme.hover : "#24242a") : "transparent")

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                spacing: 10

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    RowLayout {
                        spacing: 6

                        Text {
                            text: row.entry ? row.entry.label : ""
                            font.family: theme ? theme.fontFamily : "sans-serif"
                            font.pixelSize: 12
                            font.bold: row.modified
                            color: theme ? theme.text : "#ffffff"
                            elide: Text.ElideRight
                            Layout.maximumWidth: 320
                        }

                        Rectangle {
                            implicitWidth: srcBadgeText.implicitWidth + 10
                            implicitHeight: 16
                            radius: 8
                            color: row.isUser
                                ? (theme ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.18) : "#2c1c38")
                                : "transparent"
                            border.width: 1
                            border.color: row.isUser ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.border : "#45454d")

                            Text {
                                id: srcBadgeText
                                anchors.centerIn: parent
                                text: row.isUser ? "user" : "system"
                                font.pixelSize: 9
                                font.bold: true
                                color: row.isUser ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#8a8a8a")
                            }
                        }

                        Rectangle {
                            visible: row.modified
                            implicitWidth: badgeText.implicitWidth + 10
                            implicitHeight: 16
                            radius: 8
                            color: theme ? Qt.rgba(theme.warning.r, theme.warning.g, theme.warning.b, 0.22) : "#3a3524"
                            border.width: 1
                            border.color: theme ? theme.warning : "#f9e2af"

                            Text {
                                id: badgeText
                                anchors.centerIn: parent
                                text: "modified"
                                font.pixelSize: 9
                                font.bold: true
                                color: theme ? theme.warning : "#f9e2af"
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: row.entry ? row.entry.key : ""
                        font.family: theme ? theme.fontFamily : "monospace"
                        font.pixelSize: 9
                        color: theme ? theme.muted : "#7a7a7a"
                        elide: Text.ElideRight
                    }
                }

                // Reset to the shipped default
                Rectangle {
                    visible: row.modified && !row.readOnly
                    implicitWidth: 24
                    implicitHeight: 24
                    radius: 12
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
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: row.resetRequested()
                    }
                }

                // ---- Bool switch ----
                Rectangle {
                    visible: row.kind === "bool"
                    implicitWidth: 46
                    implicitHeight: 24
                    radius: 12
                    color: row.value ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.surfaceAlt : "#2a2a32")
                    border.width: 1
                    border.color: theme ? theme.border : "#35353d"
                    opacity: row.readOnly ? 0.5 : 1.0

                    Rectangle {
                        width: 18
                        height: 18
                        radius: 9
                        y: 3
                        x: row.value ? 25 : 3
                        color: theme ? theme.bg : "#161618"
                        Behavior on x { NumberAnimation { duration: 120 } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: row.readOnly ? Qt.ArrowCursor : Qt.PointingHandCursor
                        enabled: !row.readOnly
                        onClicked: row.valueEdited(!row.value)
                    }
                }

                // ---- Numeric slider (when a range is known) ----
                RowLayout {
                    visible: (row.kind === "int" || row.kind === "float") && row.hasRange
                    Layout.preferredWidth: 260
                    spacing: 8

                    Slider {
                        Layout.fillWidth: true
                        from: row.entry ? row.entry.min : 0
                        to: row.entry ? row.entry.max : 100
                        stepSize: row.entry && row.entry.step !== undefined ? row.entry.step : 1
                        value: row.value !== null && row.value !== undefined ? row.value : from
                        enabled: !row.readOnly
                        onMoved: {
                            var v = row.kind === "int" ? Math.round(value) : Math.round(value * 1000) / 1000;
                            row.valueEdited(v);
                        }
                    }

                    Rectangle {
                        implicitWidth: 56
                        implicitHeight: 24
                        radius: 4
                        color: theme ? theme.surface : "#1a1a1e"
                        border.width: 1
                        border.color: theme ? theme.border : "#35353d"

                        Text {
                            anchors.centerIn: parent
                            text: {
                                if (row.value === null || row.value === undefined) return "";
                                return row.kind === "float" ? Number(row.value).toFixed(2) : String(row.value);
                            }
                            font.family: theme ? theme.fontFamily : "monospace"
                            font.pixelSize: 10
                            color: theme ? theme.accent : "#cba6f7"
                        }
                    }
                }

                // ---- Numeric without a range, or string ----
                Rectangle {
                    visible: ((row.kind === "int" || row.kind === "float") && !row.hasRange) || row.kind === "string"
                    Layout.fillWidth: row.kind === "string"
                    Layout.maximumWidth: row.kind === "string" ? 520 : 220
                    Layout.minimumWidth: 220
                    implicitWidth: 320
                    implicitHeight: 26
                    radius: 4
                    color: theme ? theme.surface : "#1a1a1e"
                    border.width: 1
                    border.color: textInput.activeFocus ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.border : "#35353d")
                    opacity: row.readOnly ? 0.5 : 1.0

                    TextInput {
                        id: textInput
                        anchors.fill: parent
                        anchors.margins: 5
                        enabled: !row.readOnly
                        text: row.value === null || row.value === undefined ? "" : String(row.value)
                        font.family: theme ? theme.fontFamily : "monospace"
                        font.pixelSize: 11
                        color: theme ? theme.text : "#ffffff"
                        clip: true
                        selectByMouse: true
                        onTextEdited: {
                            if (row.kind === "string") {
                                row.valueEdited(text);
                            } else if (row.kind === "int") {
                                var iv = parseInt(text, 10);
                                if (!isNaN(iv)) row.valueEdited(iv);
                            } else if (row.kind === "float") {
                                var fv = parseFloat(text);
                                if (!isNaN(fv)) row.valueEdited(fv);
                            }
                        }
                        onEditingFinished: {
                            var raw = text;
                            if (row.kind === "int") {
                                var iv = parseInt(raw, 10);
                                if (!isNaN(iv)) row.valueEdited(iv);
                                else text = String(row.value);
                            } else if (row.kind === "float") {
                                var fv = parseFloat(raw);
                                if (!isNaN(fv)) row.valueEdited(fv);
                                else text = String(row.value);
                            } else {
                                row.valueEdited(raw);
                            }
                        }
                    }
                }

                // ---- Enum chips ----
                Flow {
                    visible: row.kind === "enum"
                    Layout.preferredWidth: 320
                    spacing: 4

                    Repeater {
                        model: row.options
                        delegate: Rectangle {
                            required property var modelData
                            implicitWidth: chipLabel.implicitWidth + 14
                            implicitHeight: 22
                            radius: 4
                            color: String(row.value) === String(modelData)
                                ? (theme ? theme.accent : "#cba6f7")
                                : (chipMouse.containsMouse ? (theme ? theme.hover : "#303038") : (theme ? theme.surfaceAlt : "#222228"))
                            border.width: 1
                            border.color: String(row.value) === String(modelData)
                                ? (theme ? theme.accent : "#cba6f7")
                                : (theme ? theme.border : "#35353d")

                            Text {
                                id: chipLabel
                                anchors.centerIn: parent
                                text: String(modelData)
                                font.family: theme ? theme.fontFamily : "sans-serif"
                                font.pixelSize: 10
                                color: String(row.value) === String(modelData)
                                    ? (theme ? theme.accentInk : "#111111")
                                    : (theme ? theme.text : "#ffffff")
                            }

                            MouseArea {
                                id: chipMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: row.valueEdited(modelData)
                            }
                        }
                    }
                }

                // ---- Read-only summary ----
                Text {
                    visible: row.kind === "readonly"
                    Layout.fillWidth: true
                    text: row.value === null || row.value === undefined ? "" : String(row.value)
                    font.family: theme ? theme.fontFamily : "monospace"
                    font.pixelSize: 10
                    color: theme ? theme.muted : "#888888"
                    elide: Text.ElideRight
                }

                Item { Layout.fillWidth: row.kind !== "readonly" }
            }
        }
    }
}
