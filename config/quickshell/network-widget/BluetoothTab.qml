// Bluetooth tab: adapter switch, discovery and the device list. Connected
// devices show their battery level when BlueZ reports one.

import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    property Theme theme: Theme {}
    property Backend backend
    property string hoverHint: ""

    height: implicitHeight
    spacing: 6

    readonly property var connectedDevices: backend.btDevices.filter(function (device) {
        return device.connected;
    })

    readonly property var otherDevices: backend.btDevices.filter(function (device) {
        return !device.connected;
    })

    function batteryGlyph(level) {
        if (level >= 80) return "󰁹";
        if (level >= 40) return "󰂀";
        if (level >= 20) return "󰁾";
        return "󰁺";
    }

    function deviceGlyph(device) {
        if (device.icon === "audio-headset" || device.icon === "audio-headphones") return "󰋋";
        if (device.icon === "audio-speakers") return "󰓃";
        if (device.icon === "input-keyboard") return "󰌌";
        if (device.icon === "input-mouse") return "󰍽";
        if (device.icon === "phone") return "󰏲";
        if (device.icon === "computer") return "󰟀";
        return device.connected ? "󰂱" : "󰂯";
    }

    function batteryText(device) {
        if (device.battery < 0) return "";
        return root.batteryGlyph(device.battery) + " " + device.battery + "%";
    }

    function deviceDetail(device) {
        if (device.connected) return "Connected";
        if (device.paired) return "Paired · click to connect";
        return "Available · click to pair";
    }

    function activate(device) {
        if (device.connected) {
            backend.disconnectBluetooth(device.address);
        } else if (device.paired) {
            backend.connectBluetooth(device.address);
        } else {
            backend.pairBluetooth(device.address);
        }
    }

    // -------------------------------------------------------------- radio row
    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Text {
            text: root.backend.btEnabled ? "󰂯" : "󰂲"
            font.family: root.theme.iconFont
            font.pixelSize: 15
            color: root.backend.btEnabled ? root.theme.accent : root.theme.muted
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                text: "Bluetooth"
                font.family: root.theme.fontFamily
                font.pixelSize: 12
                font.bold: true
                color: root.theme.text
            }

            Text {
                Layout.fillWidth: true
                text: !root.backend.btEnabled ? "Disabled"
                    : (root.backend.btScanning ? "Scanning…"
                        : (root.backend.controller !== "" ? root.backend.controller : "No adapter"))
                font.family: root.theme.fontFamily
                font.pixelSize: 10
                color: root.theme.muted
                elide: Text.ElideRight
            }
        }

        IconButton {
            theme: root.theme
            glyph: "󰑓"
            visible: root.backend.btEnabled && !root.backend.btScanning
            onClicked: root.backend.scanBluetooth()
        }

        Switch {
            theme: root.theme
            checked: root.backend.btEnabled
            onToggled: root.backend.setBluetooth(!root.backend.btEnabled)
        }
    }

    // ------------------------------------------------------------ device list
    Flickable {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(deviceList.implicitHeight, 320)
        contentHeight: deviceList.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        visible: root.backend.btEnabled

        ColumnLayout {
            id: deviceList
            width: parent.width
            spacing: 2

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.topMargin: 2
                visible: root.connectedDevices.length > 0
                text: "Connected"
                font.family: root.theme.fontFamily
                font.pixelSize: 9
                color: root.theme.muted
            }

            Component {
                id: btDeviceDelegate

                Rectangle {
                    id: deviceRow
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: 8
                    color: deviceRow.highlighted
                        ? Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.22)
                        : (rowHover.hovered ? root.theme.hover : "transparent")
                    readonly property bool highlighted: modelData.connected
                    readonly property bool isPairedOrConnected: modelData.paired || modelData.connected

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activate(deviceRow.modelData)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 8
                        spacing: 8

                        Text {
                            text: root.deviceGlyph(deviceRow.modelData)
                            font.family: root.theme.iconFont
                            font.pixelSize: 16
                            color: deviceRow.highlighted ? root.theme.accent : root.theme.muted
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: deviceRow.modelData.name !== "" ? deviceRow.modelData.name : deviceRow.modelData.address
                                color: root.theme.text
                                font.family: root.theme.fontFamily
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                text: root.deviceDetail(deviceRow.modelData)
                                color: root.theme.muted
                                font.family: root.theme.fontFamily
                                font.pixelSize: 10
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        Text {
                            text: root.batteryText(deviceRow.modelData)
                            visible: text !== ""
                            color: root.theme.accent
                            font.family: root.theme.fontFamily
                            font.pixelSize: 11
                            Layout.alignment: Qt.AlignVCenter
                        }

                        IconButton {
                            id: unpairBtn
                            theme: root.theme
                            glyph: "󰌹"
                            glyphColor: root.theme.warning
                            visible: deviceRow.isPairedOrConnected
                            onClicked: root.backend.unpairBluetooth(deviceRow.modelData.address)

                            HoverHandler {
                                id: unpairHover
                                onHoveredChanged: root.hoverHint = hovered
                                    ? "Unpair " + (deviceRow.modelData.name || deviceRow.modelData.address)
                                    : ""
                            }
                        }

                        IconButton {
                            id: removeBtn
                            theme: root.theme
                            glyph: "󰆴"
                            glyphColor: root.theme.bad
                            visible: deviceRow.isPairedOrConnected
                            onClicked: root.backend.removeBluetooth(deviceRow.modelData.address)

                            HoverHandler {
                                id: removeHover
                                onHoveredChanged: root.hoverHint = hovered
                                    ? "Remove " + (deviceRow.modelData.name || deviceRow.modelData.address)
                                    : ""
                            }
                        }
                    }

                    HoverHandler {
                        id: rowHover
                    }
                }
            }

            Repeater {
                model: root.connectedDevices
                delegate: btDeviceDelegate
            }

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.topMargin: 6
                visible: root.otherDevices.length > 0
                text: "Paired & available"
                font.family: root.theme.fontFamily
                font.pixelSize: 9
                color: root.theme.muted
            }

            Repeater {
                model: root.otherDevices
                delegate: btDeviceDelegate
            }

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.topMargin: 4
                visible: root.backend.loaded && root.backend.btDevices.length === 0
                text: root.backend.btScanning ? "Scanning for devices…" : "No devices found"
                font.family: root.theme.fontFamily
                font.pixelSize: 10
                color: root.theme.muted
            }
        }
    }

    Text {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        visible: !root.backend.btEnabled
        text: "Bluetooth is off"
        font.family: root.theme.fontFamily
        font.pixelSize: 11
        color: root.theme.muted
    }
}
