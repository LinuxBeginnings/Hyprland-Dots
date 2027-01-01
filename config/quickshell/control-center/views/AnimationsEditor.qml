// Animations section of the Settings tab.
//
// Displays the active animation preset and lists all available animation preset
// files from ~/.config/hypr/animations/*.lua directly on the page so they can be
// selected and applied into ~/.config/hypr/UserConfigs/user_animations.lua
// without opening a pop-up dialog.

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../components"

Item {
    id: animEditor

    property var theme: null
    property var backend: null

    property string searchQuery: ""
    property string selectedPreset: ""

    readonly property var presets: (backend && backend.animations) ? backend.animations : []
    readonly property string currentAnimation: (backend && backend.currentAnimation) ? backend.currentAnimation : ""
    readonly property string currentLabel: (backend && backend.currentAnimationLabel)
        ? backend.currentAnimationLabel
        : (currentAnimation ? currentAnimation : "default")

    readonly property string userFile: (backend && backend.animationsUserFile)
        ? backend.animationsUserFile
        : (backend ? backend.configHome + "/hypr/UserConfigs/user_animations.lua" : "")

    readonly property var filteredPresets: {
        var all = animEditor.presets;
        var q = animEditor.searchQuery.trim().toLowerCase();
        if (q.length === 0) return all;
        var out = [];
        for (var i = 0; i < all.length; i++) {
            if (String(all[i]).toLowerCase().indexOf(q) !== -1) {
                out.push(all[i]);
            }
        }
        return out;
    }

    function syncSelection() {
        if (animEditor.currentAnimation && animEditor.currentAnimation.length > 0) {
            animEditor.selectedPreset = animEditor.currentAnimation;
        } else if (animEditor.selectedPreset.length === 0 && animEditor.presets.length > 0) {
            animEditor.selectedPreset = "";
        }
    }

    function applySelected() {
        if (!animEditor.backend || animEditor.selectedPreset.length === 0) return;
        animEditor.backend.applyAnimation(animEditor.selectedPreset);
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // Top Bar: Current Animation Status + Search Filter
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 44
            radius: 8
            color: theme ? theme.surface : "#1c1c20"
            border.width: 1
            border.color: theme ? theme.border : "#303036"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 10

                Text {
                    text: "󰔛"
                    font.family: theme ? theme.iconFont : "sans-serif"
                    font.pixelSize: 16
                    color: theme ? theme.accent : "#cba6f7"
                }

                Text {
                    text: "Current Animation:"
                    font.family: theme ? theme.fontFamily : "sans-serif"
                    font.pixelSize: 12
                    font.bold: true
                    color: theme ? theme.muted : "#aaaaaa"
                }

                Rectangle {
                    implicitWidth: curAnimText.implicitWidth + 16
                    implicitHeight: 26
                    radius: 5
                    color: theme ? theme.surfaceAlt : "#26262e"
                    border.width: 1
                    border.color: theme ? theme.accent : "#cba6f7"

                    Text {
                        id: curAnimText
                        anchors.centerIn: parent
                        text: animEditor.currentLabel
                        font.family: theme ? theme.fontFamily : "monospace"
                        font.pixelSize: 11
                        font.bold: true
                        color: theme ? theme.accent : "#cba6f7"
                    }
                }

                Rectangle {
                    implicitWidth: countText.implicitWidth + 12
                    implicitHeight: 20
                    radius: 10
                    color: theme ? theme.surfaceAlt : "#24242a"

                    Text {
                        id: countText
                        anchors.centerIn: parent
                        text: animEditor.presets.length + " presets"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 10
                        color: theme ? theme.muted : "#888888"
                    }
                }

                Text {
                    visible: animEditor.selectedPreset.length > 0 && animEditor.selectedPreset !== animEditor.currentAnimation
                    text: "Selected: " + animEditor.selectedPreset
                    font.family: theme ? theme.fontFamily : "sans-serif"
                    font.pixelSize: 10
                    font.bold: true
                    color: theme ? theme.warning : "#f9e2af"
                    elide: Text.ElideRight
                    Layout.maximumWidth: 180
                }

                Item { Layout.fillWidth: true }

                // Compact Search Filter Input
                Rectangle {
                    Layout.preferredWidth: 230
                    implicitHeight: 28
                    radius: 6
                    color: theme ? theme.surfaceAlt : "#222228"
                    border.width: 1
                    border.color: searchInput.activeFocus ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.border : "#35353d")

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 6

                        Text {
                            text: "󰍉"
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 12
                            color: theme ? theme.muted : "#888888"
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            verticalAlignment: TextInput.AlignVCenter
                            font.family: theme ? theme.fontFamily : "sans-serif"
                            font.pixelSize: 11
                            color: theme ? theme.text : "#ffffff"
                            clip: true
                            onTextChanged: animEditor.searchQuery = text

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                text: "Filter animations..."
                                font: parent.font
                                color: theme ? theme.muted : "#666666"
                                visible: !searchInput.text && !searchInput.activeFocus
                            }
                        }

                        Text {
                            visible: searchInput.text.length > 0
                            text: "✕"
                            font.pixelSize: 10
                            color: theme ? theme.muted : "#888888"

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    searchInput.text = "";
                                    animEditor.searchQuery = "";
                                }
                            }
                        }
                    }
                }
            }
        }

        // Available Animation Presets Grid (all presets visible on the page)
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 8
            color: theme ? theme.surface : "#1c1c20"
            border.width: 1
            border.color: theme ? theme.border : "#303036"
            clip: true

            Flickable {
                id: gridFlick
                anchors.fill: parent
                anchors.margins: 8
                contentWidth: width
                contentHeight: animGrid.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                GridLayout {
                    id: animGrid
                    width: gridFlick.width
                    columns: 3
                    rowSpacing: 6
                    columnSpacing: 8

                    Repeater {
                        model: animEditor.filteredPresets

                        delegate: Rectangle {
                            id: presetCard
                            required property string modelData
                            Layout.fillWidth: true
                            implicitHeight: 40
                            radius: 6

                            readonly property bool isSelected: animEditor.selectedPreset === modelData
                            readonly property bool isCurrent: animEditor.currentAnimation === modelData

                            color: isSelected
                                ? (theme ? theme.hover : "#2c2c36")
                                : (cardMouse.containsMouse ? (theme ? theme.surfaceAlt : "#24242a") : (theme ? theme.bg : "#16161a"))
                            border.width: 1
                            border.color: isSelected
                                ? (theme ? theme.accent : "#cba6f7")
                                : (isCurrent ? (theme ? theme.good : "#a6e3a1") : (theme ? theme.border : "#303036"))

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                // Selection radio circle
                                Rectangle {
                                    width: 15
                                    height: 15
                                    radius: 8
                                    color: presetCard.isSelected ? (theme ? theme.accent : "#cba6f7") : "transparent"
                                    border.width: 1.5
                                    border.color: presetCard.isSelected
                                        ? (theme ? theme.accent : "#cba6f7")
                                        : (presetCard.isCurrent ? (theme ? theme.good : "#a6e3a1") : (theme ? theme.muted : "#666666"))

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 5
                                        height: 5
                                        radius: 3
                                        color: theme ? theme.accentInk : "#141416"
                                        visible: presetCard.isSelected
                                    }
                                }

                                // Animation preset filename (without .lua)
                                Text {
                                    Layout.fillWidth: true
                                    text: presetCard.modelData
                                    font.family: theme ? theme.fontFamily : "sans-serif"
                                    font.pixelSize: 11
                                    font.bold: presetCard.isSelected || presetCard.isCurrent
                                    color: presetCard.isSelected
                                        ? (theme ? theme.accent : "#cba6f7")
                                        : (theme ? theme.text : "#ffffff")
                                    elide: Text.ElideRight
                                }

                                // Active / Current badge
                                Rectangle {
                                    visible: presetCard.isCurrent
                                    implicitWidth: activeBadgeText.implicitWidth + 10
                                    implicitHeight: 18
                                    radius: 4
                                    color: theme ? theme.surfaceAlt : "#26262e"
                                    border.width: 1
                                    border.color: theme ? theme.good : "#a6e3a1"

                                    Text {
                                        id: activeBadgeText
                                        anchors.centerIn: parent
                                        text: "Current"
                                        font.family: theme ? theme.fontFamily : "sans-serif"
                                        font.pixelSize: 9
                                        font.bold: true
                                        color: theme ? theme.good : "#a6e3a1"
                                    }
                                }
                            }

                            MouseArea {
                                id: cardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    animEditor.selectedPreset = presetCard.modelData;
                                }
                                onDoubleClicked: {
                                    animEditor.selectedPreset = presetCard.modelData;
                                    animEditor.applySelected();
                                }
                            }
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: animEditor.filteredPresets.length === 0
                text: animEditor.presets.length === 0 ? "Loading animation presets..." : "No animation presets match"
                font.family: theme ? theme.fontFamily : "sans-serif"
                font.pixelSize: 12
                color: theme ? theme.muted : "#888888"
            }
        }

        ActionButtons {
            Layout.fillWidth: true
            theme: animEditor.theme
            backend: animEditor.backend
            targetFile: animEditor.userFile
            canApply: animEditor.selectedPreset.length > 0
            onApplyClicked: animEditor.applySelected()
            onValidateClicked: {
                if (animEditor.backend) {
                    validateAnimProcess.command = [animEditor.backend.script, "validate", animEditor.userFile];
                    validateAnimProcess.running = true;
                }
            }
        }
    }

    Process {
        id: validateAnimProcess
        stdout: StdioCollector {
            onStreamFinished: {
                if (animEditor.backend) {
                    animEditor.backend.statusMessage = "Syntax check passed for " + animEditor.userFile.split('/').pop();
                    animEditor.backend.statusType = "success";
                }
            }
        }
    }

    Connections {
        target: animEditor.backend

        function onCurrentAnimationChanged() {
            animEditor.syncSelection();
        }

        function onAnimationsChanged() {
            animEditor.syncSelection();
        }
    }

    Component.onCompleted: animEditor.syncSelection()
}
