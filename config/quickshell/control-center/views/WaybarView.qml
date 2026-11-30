// Waybar Visual Layout & Module Arranger (Phase 2)
// Visual 3-column arranger with bar preview, clone incrementing, and syntax checks.

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import "../components"

Item {
    id: wbView

    property var theme: null
    property var backend: null
    property var helpService: null

    property var leftModules: []
    property var centerModules: []
    property var rightModules: []
    property bool isModified: false
    property bool showCloneModal: false
    property string customCloneName: ""
    property bool showAddModal: false
    property string addColumnTarget: "left"
    property string moduleSearchQuery: ""
    property bool showConfigSelector: false

    // The row the shared context menu acts on. The menu itself lives outside the
    // delegates, so a model change cannot destroy the object that owns the
    // handler it is running.
    property string menuColumn: ""
    property int menuIndex: -1

    function getModuleIcon(name) {
        if (!name) return "󰐤";
        var n = name.toLowerCase();
        if (n.indexOf("clock") !== -1) return "󰥔";
        if (n.indexOf("cpu") !== -1) return "󰍛";
        if (n.indexOf("memory") !== -1) return "󰘚";
        if (n.indexOf("disk") !== -1) return "󰋊";
        if (n.indexOf("temp") !== -1) return "󰈸";
        if (n.indexOf("weather") !== -1) return "󰖐";
        if (n.indexOf("network") !== -1 || n.indexOf("wifi") !== -1) return "󰖩";
        if (n.indexOf("battery") !== -1) return "󰂄";
        if (n.indexOf("backlight") !== -1) return "󰃠";
        if (n.indexOf("pulse") !== -1 || n.indexOf("audio") !== -1 || n.indexOf("volume") !== -1) return "󰕾";
        if (n.indexOf("window") !== -1) return "󰖲";
        if (n.indexOf("workspace") !== -1) return "󰍹";
        if (n.indexOf("tray") !== -1) return "󱊖";
        if (n.indexOf("power") !== -1 || n.indexOf("session") !== -1) return "󰐥";
        if (n.indexOf("submap") !== -1) return "󰌌";
        if (n.indexOf("cava") !== -1 || n.indexOf("mviz") !== -1) return "󰎈";
        if (n.indexOf("player") !== -1 || n.indexOf("mpris") !== -1) return "󰐊";
        if (n.indexOf("menu") !== -1 || n.indexOf("launcher") !== -1) return "󰣇";
        if (n.indexOf("separator") !== -1) return "󰇝";
        if (n.indexOf("nightlight") !== -1) return "󰃞";
        if (n.indexOf("idle") !== -1) return "󰒲";
        if (n.indexOf("group") !== -1) return "󰅩";
        return "󰐤";
    }

    function syncFromBackend() {
        if (!backend || !backend.waybarLayout) return;
        var l = backend.waybarLayout.modules_left || [];
        var c = backend.waybarLayout.modules_center || [];
        var r = backend.waybarLayout.modules_right || [];
        leftModules = l.slice();
        centerModules = c.slice();
        rightModules = r.slice();
        customCloneName = backend.waybarLayout.suggested_clone || "";
        isModified = false;
    }

    // Every column edit goes through these helpers.
    //
    // Two reasons. The arrays are always written together, so a move is one
    // atomic change rather than two halves that can disagree; and the work is
    // deferred with Qt.callLater, so it never runs inside the delegate it is
    // about to replace. Assigning an array rebuilds the column's ListView and
    // destroys that delegate, which cut the rest of its handler short: a row
    // moved out of a column arrived nowhere, and the preview never moved it.
    function columnArray(column) {
        if (column === "left") return leftModules;
        if (column === "center") return centerModules;
        return rightModules;
    }

    function setColumnArray(column, list) {
        if (column === "left") leftModules = list;
        else if (column === "center") centerModules = list;
        else rightModules = list;
    }

    // index and moduleName are both taken from the row that was clicked. A
    // column may hold the same module more than once (the separators do), so
    // the name alone is not enough to find it again after the list has shifted.
    function commitMove(fromColumn, toColumn, index, moduleName) {
        var source = columnArray(fromColumn).slice();
        var at = (source[index] === moduleName) ? index : source.indexOf(moduleName);
        if (at === -1) return;
        source.splice(at, 1);
        var target = columnArray(toColumn).slice();
        target.push(moduleName);
        setColumnArray(fromColumn, source);
        setColumnArray(toColumn, target);
        isModified = true;
    }

    function moveModule(fromColumn, index, toColumn) {
        if (!fromColumn || fromColumn === toColumn) return;
        var source = columnArray(fromColumn);
        if (!source || index < 0 || index >= source.length) return;
        var moduleName = source[index];
        Qt.callLater(function() { wbView.commitMove(fromColumn, toColumn, index, moduleName); });
    }

    function reorderModule(column, index, delta) {
        var list = columnArray(column);
        var target = index + delta;
        if (!list || index < 0 || index >= list.length) return;
        if (target < 0 || target >= list.length) return;
        Qt.callLater(function() {
            var next = wbView.columnArray(column).slice();
            var moved = next[index];
            next[index] = next[target];
            next[target] = moved;
            wbView.setColumnArray(column, next);
            wbView.isModified = true;
        });
    }

    function removeModule(column, index) {
        var list = columnArray(column);
        if (!list || index < 0 || index >= list.length) return;
        var moduleName = list[index];
        Qt.callLater(function() {
            var next = wbView.columnArray(column).slice();
            var at = (next[index] === moduleName) ? index : next.indexOf(moduleName);
            if (at === -1) return;
            next.splice(at, 1);
            wbView.setColumnArray(column, next);
            wbView.isModified = true;
        });
    }

    function addModule(column, moduleName) {
        if (!moduleName) return;
        Qt.callLater(function() {
            var next = wbView.columnArray(column).slice();
            next.push(moduleName);
            wbView.setColumnArray(column, next);
            wbView.isModified = true;
        });
    }

    function resetColumn(column) {
        var layout = backend && backend.waybarLayout ? backend.waybarLayout : null;
        if (!layout) return;
        var original = column === "left" ? layout.modules_left
                     : column === "center" ? layout.modules_center
                     : layout.modules_right;
        Qt.callLater(function() { wbView.setColumnArray(column, (original || []).slice()); });
    }

    function menuModuleName() {
        var list = columnArray(menuColumn);
        if (!list || menuIndex < 0 || menuIndex >= list.length) return "";
        return list[menuIndex];
    }

    function openRowMenu(column, index) {
        menuColumn = column;
        menuIndex = index;
        rowMenu.popup();
    }

    Connections {
        target: backend
        function onWaybarLayoutChanged() {
            wbView.syncFromBackend();
        }
    }

    Component.onCompleted: {
        wbView.syncFromBackend();
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        // Contextual Help Drawer
        HelpDrawer {
            Layout.fillWidth: true
            theme: wbView.theme
            backend: wbView.backend
            targetFile: backend && backend.waybarLayout ? (backend.configHome + "/hypr/waybar/configs/" + backend.waybarLayout.name) : ""
            helpData: wbView.helpService ? wbView.helpService.getHelp("waybar") : null
        }

        // Top Control Header: Active Config Banner, Selector, Clone Button
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 52
            radius: 8
            color: theme ? theme.surface : "#1c1c20"
            border.width: 1
            border.color: theme ? theme.border : "#303036"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                // Current Config Banner
                RowLayout {
                    spacing: 6
                    Text {
                        text: "Current cfg:"
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 12
                        font.bold: true
                        color: theme ? theme.muted : "#aaaaaa"
                    }

                    Rectangle {
                        implicitWidth: cfgNameText.implicitWidth + 14
                        implicitHeight: 26
                        radius: 5
                        color: backend && backend.waybarLayout && backend.waybarLayout.is_custom ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.surfaceAlt : "#26262e")
                        border.width: 1
                        border.color: theme ? theme.accent : "#cba6f7"

                        Text {
                            id: cfgNameText
                            anchors.centerIn: parent
                            text: backend && backend.waybarLayout ? backend.waybarLayout.name : (backend ? backend.waybarActiveConfig : "TOP-Default")
                            font.family: theme ? theme.fontFamily : "monospace"
                            font.pixelSize: 11
                            font.bold: true
                            color: backend && backend.waybarLayout && backend.waybarLayout.is_custom ? (theme ? theme.accentInk : "#111111") : (theme ? theme.text : "#ffffff")
                        }
                    }
                }

                // Choose Layout Dropdown Button
                Rectangle {
                    implicitWidth: selBtnText.implicitWidth + 28
                    implicitHeight: 32
                    radius: 6
                    color: cfgSelectMouse.containsMouse ? (theme ? theme.hover : "#2c2c34") : (theme ? theme.surfaceAlt : "#222228")
                    border.width: 1
                    border.color: theme ? theme.border : "#35353d"

                    RowLayout {
                        id: selBtnText
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: "󰍹 Select Config"; font.pixelSize: 11; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Text { text: wbView.showConfigSelector ? "▲" : "▼"; font.pixelSize: 9; color: theme ? theme.muted : "#888888" }
                    }

                    MouseArea {
                        id: cfgSelectMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: wbView.showConfigSelector = !wbView.showConfigSelector
                    }
                }

                // Clone Config Button
                Rectangle {
                    implicitWidth: cloneBtnText.implicitWidth + 24
                    implicitHeight: 32
                    radius: 6
                    color: cloneMouse.containsMouse ? (theme ? Qt.lighter(theme.accent, 1.1) : "#d9b8ff") : (theme ? theme.accent : "#cba6f7")

                    RowLayout {
                        id: cloneBtnText
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: "󰑍"; font.pixelSize: 12; font.bold: true; color: theme ? theme.accentInk : "#111111" }
                        Text { text: "Clone Config"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accentInk : "#111111" }
                    }

                    MouseArea {
                        id: cloneMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            wbView.customCloneName = backend && backend.waybarLayout ? backend.waybarLayout.suggested_clone : "[Custom-1]-TOP-Default";
                            wbView.showCloneModal = true;
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Direct Edit active file in default editor
                Rectangle {
                    implicitWidth: editDirectText.implicitWidth + 20
                    implicitHeight: 30
                    radius: 6
                    color: editDirectMouse.containsMouse ? (theme ? theme.hover : "#2a2a32") : "transparent"
                    border.width: 1
                    border.color: theme ? theme.border : "#35353d"

                    RowLayout {
                        id: editDirectText
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: ""; font.pixelSize: 11; color: theme ? theme.info : "#89b4fa" }
                        Text { text: "Open File in Editor"; font.pixelSize: 11; color: theme ? theme.text : "#ffffff" }
                    }

                    MouseArea {
                        id: editDirectMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (backend && backend.waybarLayout && backend.waybarLayout.name) {
                                backend.editFile(backend.configHome + "/hypr/waybar/configs/" + backend.waybarLayout.name);
                            }
                        }
                    }
                }
            }
        }

        // Config Selector Drawer / Dropdown
        Rectangle {
            visible: wbView.showConfigSelector
            Layout.fillWidth: true
            implicitHeight: 120
            radius: 8
            color: theme ? theme.surfaceAlt : "#202026"
            border.width: 1
            border.color: theme ? theme.accent : "#cba6f7"
            clip: true

            ScrollView {
                anchors.fill: parent
                anchors.margins: 8

                Flow {
                    width: parent.width
                    spacing: 8

                    Repeater {
                        model: backend ? backend.waybarConfigs : []
                        delegate: Rectangle {
                            required property var modelData
                            implicitWidth: cfgPillText.implicitWidth + 18
                            implicitHeight: 28
                            radius: 6
                            color: modelData.name === (backend && backend.waybarLayout ? backend.waybarLayout.name : "")
                                ? (theme ? theme.accent : "#cba6f7")
                                : (cfgPillMouse.containsMouse ? (theme ? theme.hover : "#2c2c36") : (theme ? theme.surface : "#1a1a1e"))
                            border.width: 1
                            border.color: modelData.is_custom ? (theme ? theme.warning : "#f9e2af") : (theme ? theme.border : "#35353d")

                            RowLayout {
                                id: cfgPillText
                                anchors.centerIn: parent
                                spacing: 6
                                Text {
                                    visible: modelData.is_custom
                                    text: "★"
                                    font.pixelSize: 10
                                    color: modelData.name === (backend && backend.waybarLayout ? backend.waybarLayout.name : "") ? (theme ? theme.accentInk : "#111111") : (theme ? theme.warning : "#f9e2af")
                                }
                                Text {
                                    text: modelData.name
                                    font.family: theme ? theme.fontFamily : "monospace"
                                    font.pixelSize: 11
                                    font.bold: modelData.is_active || modelData.is_custom
                                    color: modelData.name === (backend && backend.waybarLayout ? backend.waybarLayout.name : "")
                                        ? (theme ? theme.accentInk : "#111111")
                                        : (theme ? theme.text : "#ffffff")
                                }
                            }

                            MouseArea {
                                id: cfgPillMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (backend) {
                                        backend.loadWaybarLayout(modelData.name);
                                    }
                                    wbView.showConfigSelector = false;
                                }
                            }
                        }
                    }
                }
            }
        }

        // Live Bar Visual Layout Preview Banner
        //
        // Every module is drawn at its natural width and the strip scrolls
        // sideways. Squeezing a long bar into the available width shrank the
        // pills below their text, which read as the right end being truncated.
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 52
            radius: 8
            color: theme ? theme.surfaceAlt : "#16161a"
            border.width: 1
            border.color: theme ? theme.border : "#282830"

            Flickable {
                id: previewFlick
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 6
                height: 30
                clip: true
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                // A short bar still spans the card, so the two flexible spacers
                // below spread the groups to the left, centre and right edges.
                contentWidth: Math.max(width, previewRow.implicitWidth)
                contentHeight: height

                RowLayout {
                    id: previewRow
                    width: previewFlick.contentWidth
                    height: previewFlick.height
                    spacing: 8

                    // Left preview
                    RowLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 4
                        Repeater {
                            model: wbView.leftModules
                            delegate: Rectangle {
                                required property string modelData
                                implicitWidth: pLText.implicitWidth + 10
                                implicitHeight: 24
                                radius: 4
                                color: theme ? theme.surface : "#222228"
                                border.width: 1
                                border.color: theme ? theme.border : "#33333d"
                                RowLayout {
                                    id: pLText
                                    anchors.centerIn: parent
                                    spacing: 4
                                    Text { text: wbView.getModuleIcon(modelData); font.pixelSize: 10; color: theme ? theme.accent : "#cba6f7" }
                                    Text { text: modelData.split('/').pop().split('#')[0]; font.pixelSize: 9; color: theme ? theme.text : "#ffffff" }
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true; Layout.minimumWidth: 8 }

                    // Center preview
                    RowLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 4
                        Repeater {
                            model: wbView.centerModules
                            delegate: Rectangle {
                                required property string modelData
                                implicitWidth: pCText.implicitWidth + 10
                                implicitHeight: 24
                                radius: 4
                                color: theme ? theme.surface : "#222228"
                                border.width: 1
                                border.color: theme ? theme.border : "#33333d"
                                RowLayout {
                                    id: pCText
                                    anchors.centerIn: parent
                                    spacing: 4
                                    Text { text: wbView.getModuleIcon(modelData); font.pixelSize: 10; color: theme ? theme.accent : "#cba6f7" }
                                    Text { text: modelData.split('/').pop().split('#')[0]; font.pixelSize: 9; color: theme ? theme.text : "#ffffff" }
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true; Layout.minimumWidth: 8 }

                    // Right preview
                    RowLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 4
                        Repeater {
                            model: wbView.rightModules
                            delegate: Rectangle {
                                required property string modelData
                                implicitWidth: pRText.implicitWidth + 10
                                implicitHeight: 24
                                radius: 4
                                color: theme ? theme.surface : "#222228"
                                border.width: 1
                                border.color: theme ? theme.border : "#33333d"
                                RowLayout {
                                    id: pRText
                                    anchors.centerIn: parent
                                    spacing: 4
                                    Text { text: wbView.getModuleIcon(modelData); font.pixelSize: 10; color: theme ? theme.accent : "#cba6f7" }
                                    Text { text: modelData.split('/').pop().split('#')[0]; font.pixelSize: 9; color: theme ? theme.text : "#ffffff" }
                                }
                            }
                        }
                    }
                }
            }

            // Scroll indicator. It only exists while the bar is wider than the
            // card, so a short bar shows no track at all.
            Rectangle {
                id: previewTrack
                visible: previewFlick.contentWidth > previewFlick.width + 1
                anchors.left: previewFlick.left
                anchors.right: previewFlick.right
                anchors.top: previewFlick.bottom
                anchors.topMargin: 4
                height: 4
                radius: 2
                color: theme ? theme.border : "#33333d"

                Rectangle {
                    id: previewThumb
                    height: parent.height
                    radius: 2
                    color: theme ? theme.accent : "#cba6f7"
                    width: Math.max(24, previewTrack.width * (previewFlick.width / Math.max(1, previewFlick.contentWidth)))
                    x: (previewTrack.width - width) * (previewFlick.contentX / Math.max(1, previewFlick.contentWidth - previewFlick.width))

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        property real pressX: 0
                        property real pressContentX: 0
                        onPressed: function(mouse) {
                            pressX = mouse.x;
                            pressContentX = previewFlick.contentX;
                        }
                        onPositionChanged: function(mouse) {
                            var span = previewFlick.contentWidth - previewFlick.width;
                            var track = previewTrack.width - previewThumb.width;
                            if (span <= 0 || track <= 0) return;
                            previewFlick.contentX = Math.max(0, Math.min(span, pressContentX + (mouse.x - pressX) * span / track));
                        }
                    }
                }
            }

            // Most mice have no horizontal axis, so the wheel steps the strip
            // sideways while it overflows and is passed on when it does not.
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse
                onWheel: function(event) {
                    var span = previewFlick.contentWidth - previewFlick.width;
                    if (span <= 1) {
                        event.accepted = false;
                        return;
                    }
                    previewFlick.contentX = Math.max(0, Math.min(span, previewFlick.contentX - event.angleDelta.y));
                }
            }
        }

        // Main 3-Column Arranger Layout (Start, Center, End) matching reference image
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // ==================== COLUMN 1: START (modules-left) ====================
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 8
                color: theme ? theme.surface : "#1c1c20"
                border.width: 1
                border.color: theme ? theme.border : "#303036"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    // Header
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Start"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Rectangle {
                            implicitWidth: leftCount.implicitWidth + 10
                            implicitHeight: 18
                            radius: 9
                            color: theme ? theme.surfaceAlt : "#24242a"
                            Text { id: leftCount; anchors.centerIn: parent; text: wbView.leftModules.length; font.pixelSize: 10; color: theme ? theme.muted : "#888888" }
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "Reset"
                            font.pixelSize: 11
                            color: resetLMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#888888")
                            MouseArea {
                                id: resetLMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: wbView.resetColumn("left")
                            }
                        }
                    }

                    // List
                    ListView {
                        id: leftList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: wbView.leftModules
                        delegate: Rectangle {
                            id: lDelegate
                            required property string modelData
                            required property int index
                            width: leftList.width
                            implicitHeight: 38
                            radius: 6
                            color: lItemMouse.containsMouse ? (theme ? theme.hover : "#26262e") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.border : "#303036"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8

                                Text { text: "≡"; font.pixelSize: 13; color: theme ? theme.muted : "#666666" }
                                Text { text: wbView.getModuleIcon(lDelegate.modelData); font.pixelSize: 13; color: theme ? theme.accent : "#cba6f7" }
                                Text {
                                    Layout.fillWidth: true
                                    text: lDelegate.modelData
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: theme ? theme.text : "#ffffff"
                                    elide: Text.ElideRight
                                }

                                // Move Up
                                Text {
                                    visible: lDelegate.index > 0
                                    text: "▲"
                                    font.pixelSize: 10
                                    color: upLMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#888888")
                                    MouseArea {
                                        id: upLMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.reorderModule("left", lDelegate.index, -1)
                                    }
                                }

                                // Move Down
                                Text {
                                    visible: lDelegate.index < wbView.leftModules.length - 1
                                    text: "▼"
                                    font.pixelSize: 10
                                    color: dnLMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#888888")
                                    MouseArea {
                                        id: dnLMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.reorderModule("left", lDelegate.index, 1)
                                    }
                                }

                                // Move to Center ->
                                Text {
                                    text: "→"
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: toCMouse.containsMouse ? (theme ? theme.info : "#89b4fa") : (theme ? theme.muted : "#666666")
                                    MouseArea {
                                        id: toCMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.moveModule("left", lDelegate.index, "center")
                                    }
                                }

                                // Edit Module Source in Default Editor
                                Text {
                                    text: ""
                                    font.pixelSize: 11
                                    color: editLMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#777777")
                                    MouseArea {
                                        id: editLMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (backend) backend.editWaybarModule(lDelegate.modelData);
                                        }
                                    }
                                }

                                // Delete from column
                                Text {
                                    text: "✕"
                                    font.pixelSize: 10
                                    color: delLMouse.containsMouse ? (theme ? theme.bad : "#f38ba8") : (theme ? theme.muted : "#777777")
                                    MouseArea {
                                        id: delLMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.removeModule("left", lDelegate.index)
                                    }
                                }
                            }

                            MouseArea {
                                id: lItemMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.RightButton
                                onClicked: function(mouse) {
                                    if (mouse.button === Qt.RightButton) {
                                        wbView.openRowMenu("left", lDelegate.index);
                                    }
                                }
                            }
                        }
                    }

                    // + Add Module button
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: 6
                        color: addLMouse.containsMouse ? (theme ? theme.hover : "#282830") : "transparent"
                        border.width: 1
                        border.color: theme ? theme.border : "#35353d"

                        Text {
                            anchors.centerIn: parent
                            text: "+ Add Module"
                            font.pixelSize: 11
                            font.bold: true
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        MouseArea {
                            id: addLMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                wbView.addColumnTarget = "left";
                                wbView.moduleSearchQuery = "";
                                wbView.showAddModal = true;
                            }
                        }
                    }
                }
            }

            // ==================== COLUMN 2: CENTER (modules-center) ====================
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 8
                color: theme ? theme.surface : "#1c1c20"
                border.width: 1
                border.color: theme ? theme.border : "#303036"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    // Header
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Center"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Rectangle {
                            implicitWidth: centerCount.implicitWidth + 10
                            implicitHeight: 18
                            radius: 9
                            color: theme ? theme.surfaceAlt : "#24242a"
                            Text { id: centerCount; anchors.centerIn: parent; text: wbView.centerModules.length; font.pixelSize: 10; color: theme ? theme.muted : "#888888" }
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "Reset"
                            font.pixelSize: 11
                            color: resetCMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#888888")
                            MouseArea {
                                id: resetCMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: wbView.resetColumn("center")
                            }
                        }
                    }

                    // List
                    ListView {
                        id: centerList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: wbView.centerModules
                        delegate: Rectangle {
                            id: cDelegate
                            required property string modelData
                            required property int index
                            width: centerList.width
                            implicitHeight: 38
                            radius: 6
                            color: cItemMouse.containsMouse ? (theme ? theme.hover : "#26262e") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.border : "#303036"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8

                                Text { text: "≡"; font.pixelSize: 13; color: theme ? theme.muted : "#666666" }
                                Text { text: wbView.getModuleIcon(cDelegate.modelData); font.pixelSize: 13; color: theme ? theme.accent : "#cba6f7" }
                                Text {
                                    Layout.fillWidth: true
                                    text: cDelegate.modelData
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: theme ? theme.text : "#ffffff"
                                    elide: Text.ElideRight
                                }

                                // Move Left <-
                                Text {
                                    text: "←"
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: toLMouse.containsMouse ? (theme ? theme.info : "#89b4fa") : (theme ? theme.muted : "#666666")
                                    MouseArea {
                                        id: toLMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.moveModule("center", cDelegate.index, "left")
                                    }
                                }

                                // Move Up
                                Text {
                                    visible: cDelegate.index > 0
                                    text: "▲"
                                    font.pixelSize: 10
                                    color: upCMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#888888")
                                    MouseArea {
                                        id: upCMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.reorderModule("center", cDelegate.index, -1)
                                    }
                                }

                                // Move Down
                                Text {
                                    visible: cDelegate.index < wbView.centerModules.length - 1
                                    text: "▼"
                                    font.pixelSize: 10
                                    color: dnCMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#888888")
                                    MouseArea {
                                        id: dnCMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.reorderModule("center", cDelegate.index, 1)
                                    }
                                }

                                // Move Right ->
                                Text {
                                    text: "→"
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: toRMouse.containsMouse ? (theme ? theme.info : "#89b4fa") : (theme ? theme.muted : "#666666")
                                    MouseArea {
                                        id: toRMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.moveModule("center", cDelegate.index, "right")
                                    }
                                }

                                // Edit Module Source in Default Editor
                                Text {
                                    text: ""
                                    font.pixelSize: 11
                                    color: editCMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#777777")
                                    MouseArea {
                                        id: editCMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (backend) backend.editWaybarModule(cDelegate.modelData);
                                        }
                                    }
                                }

                                // Delete from column
                                Text {
                                    text: "✕"
                                    font.pixelSize: 10
                                    color: delCMouse.containsMouse ? (theme ? theme.bad : "#f38ba8") : (theme ? theme.muted : "#777777")
                                    MouseArea {
                                        id: delCMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.removeModule("center", cDelegate.index)
                                    }
                                }
                            }

                            MouseArea {
                                id: cItemMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.RightButton
                                onClicked: function(mouse) {
                                    if (mouse.button === Qt.RightButton) {
                                        wbView.openRowMenu("center", cDelegate.index);
                                    }
                                }
                            }
                        }
                    }

                    // + Add Module button
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: 6
                        color: addCMouse.containsMouse ? (theme ? theme.hover : "#282830") : "transparent"
                        border.width: 1
                        border.color: theme ? theme.border : "#35353d"

                        Text {
                            anchors.centerIn: parent
                            text: "+ Add Module"
                            font.pixelSize: 11
                            font.bold: true
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        MouseArea {
                            id: addCMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                wbView.addColumnTarget = "center";
                                wbView.moduleSearchQuery = "";
                                wbView.showAddModal = true;
                            }
                        }
                    }
                }
            }

            // ==================== COLUMN 3: END (modules-right) ====================
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 8
                color: theme ? theme.surface : "#1c1c20"
                border.width: 1
                border.color: theme ? theme.border : "#303036"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    // Header
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "End"; font.pixelSize: 13; font.bold: true; color: theme ? theme.text : "#ffffff" }
                        Rectangle {
                            implicitWidth: rightCount.implicitWidth + 10
                            implicitHeight: 18
                            radius: 9
                            color: theme ? theme.surfaceAlt : "#24242a"
                            Text { id: rightCount; anchors.centerIn: parent; text: wbView.rightModules.length; font.pixelSize: 10; color: theme ? theme.muted : "#888888" }
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "Reset"
                            font.pixelSize: 11
                            color: resetRMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#888888")
                            MouseArea {
                                id: resetRMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: wbView.resetColumn("right")
                            }
                        }
                    }

                    // List
                    ListView {
                        id: rightList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: wbView.rightModules
                        delegate: Rectangle {
                            id: rDelegate
                            required property string modelData
                            required property int index
                            width: rightList.width
                            implicitHeight: 38
                            radius: 6
                            color: rItemMouse.containsMouse ? (theme ? theme.hover : "#26262e") : (theme ? theme.surfaceAlt : "#222228")
                            border.width: 1
                            border.color: theme ? theme.border : "#303036"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8

                                Text { text: "≡"; font.pixelSize: 13; color: theme ? theme.muted : "#666666" }
                                Text { text: wbView.getModuleIcon(rDelegate.modelData); font.pixelSize: 13; color: theme ? theme.accent : "#cba6f7" }
                                Text {
                                    Layout.fillWidth: true
                                    text: rDelegate.modelData
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: theme ? theme.text : "#ffffff"
                                    elide: Text.ElideRight
                                }

                                // Move Left <-
                                Text {
                                    text: "←"
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: toLFromRMouse.containsMouse ? (theme ? theme.info : "#89b4fa") : (theme ? theme.muted : "#666666")
                                    MouseArea {
                                        id: toLFromRMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.moveModule("right", rDelegate.index, "center")
                                    }
                                }

                                // Move Up
                                Text {
                                    visible: rDelegate.index > 0
                                    text: "▲"
                                    font.pixelSize: 10
                                    color: upRMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#888888")
                                    MouseArea {
                                        id: upRMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.reorderModule("right", rDelegate.index, -1)
                                    }
                                }

                                // Move Down
                                Text {
                                    visible: rDelegate.index < wbView.rightModules.length - 1
                                    text: "▼"
                                    font.pixelSize: 10
                                    color: dnRMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#888888")
                                    MouseArea {
                                        id: dnRMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.reorderModule("right", rDelegate.index, 1)
                                    }
                                }

                                // Edit Module Source in Default Editor
                                Text {
                                    text: ""
                                    font.pixelSize: 11
                                    color: editRMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#777777")
                                    MouseArea {
                                        id: editRMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (backend) backend.editWaybarModule(rDelegate.modelData);
                                        }
                                    }
                                }

                                // Delete from column
                                Text {
                                    text: "✕"
                                    font.pixelSize: 10
                                    color: delRMouse.containsMouse ? (theme ? theme.bad : "#f38ba8") : (theme ? theme.muted : "#777777")
                                    MouseArea {
                                        id: delRMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: wbView.removeModule("right", rDelegate.index)
                                    }
                                }
                            }

                            MouseArea {
                                id: rItemMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.RightButton
                                onClicked: function(mouse) {
                                    if (mouse.button === Qt.RightButton) {
                                        wbView.openRowMenu("right", rDelegate.index);
                                    }
                                }
                            }
                        }
                    }

                    // + Add Module button
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: 6
                        color: addRMouse.containsMouse ? (theme ? theme.hover : "#282830") : "transparent"
                        border.width: 1
                        border.color: theme ? theme.border : "#35353d"

                        Text {
                            anchors.centerIn: parent
                            text: "+ Add Module"
                            font.pixelSize: 11
                            font.bold: true
                            color: theme ? theme.accent : "#cba6f7"
                        }

                        MouseArea {
                            id: addRMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                wbView.addColumnTarget = "right";
                                wbView.moduleSearchQuery = "";
                                wbView.showAddModal = true;
                            }
                        }
                    }
                }
            }
        }

        // Bottom Action Bar
        ActionButtons {
            Layout.fillWidth: true
            theme: wbView.theme
            backend: wbView.backend
            targetFile: backend && backend.waybarLayout ? (backend.configHome + "/hypr/waybar/configs/" + backend.waybarLayout.name) : ""
            canApply: true
            canRevert: true
            canEdit: true
            onApplyClicked: {
                if (backend && backend.waybarLayout) {
                    var targetName = backend.waybarLayout.name;
                    // If saving a system preset, auto-clone to [Custom-#] to protect system file
                    if (!backend.waybarLayout.is_custom) {
                        targetName = backend.waybarLayout.suggested_clone || ("[Custom-1]-" + backend.waybarLayout.name);
                    }
                    backend.saveWaybarLayout(targetName, wbView.leftModules, wbView.centerModules, wbView.rightModules, true);
                    wbView.isModified = false;
                }
            }
            onValidateClicked: {
                if (backend && backend.waybarLayout) {
                    backend.validateWaybarSyntax(backend.waybarLayout.path);
                }
            }
            onRevertClicked: {
                wbView.syncFromBackend();
            }
        }
    }

    // Shared row context menu. One popup for the whole view rather than one per
    // row: a Menu created inside a delegate is destroyed by the model change
    // its own entry triggers, which cut its handler short.
    Menu {
        id: rowMenu
        width: 240
        padding: 6

        // No implicit sizes here: the control stretches its background to
        // itself, and binding them to the menu's own implicit size is a loop.
        background: Rectangle {
            radius: 8
            color: wbView.theme ? wbView.theme.surfaceAlt : "#222228"
            border.width: 1
            border.color: wbView.theme ? wbView.theme.border : "#35353d"
        }

        ThemedMenuItem {
            theme: wbView.theme
            text: "Move to Start"
            enabled: wbView.menuColumn !== "left"
            onTriggered: wbView.moveModule(wbView.menuColumn, wbView.menuIndex, "left")
        }

        ThemedMenuItem {
            theme: wbView.theme
            text: "Move to Center"
            enabled: wbView.menuColumn !== "center"
            onTriggered: wbView.moveModule(wbView.menuColumn, wbView.menuIndex, "center")
        }

        ThemedMenuItem {
            theme: wbView.theme
            text: "Move to End"
            enabled: wbView.menuColumn !== "right"
            onTriggered: wbView.moveModule(wbView.menuColumn, wbView.menuIndex, "right")
        }

        MenuSeparator {
            contentItem: Rectangle {
                implicitWidth: 220
                implicitHeight: 1
                color: wbView.theme ? wbView.theme.border : "#35353d"
            }
        }

        ThemedMenuItem {
            theme: wbView.theme
            text: "Open definition in Editor"
            onTriggered: {
                var moduleName = wbView.menuModuleName();
                if (moduleName && backend) backend.editWaybarModule(moduleName);
            }
        }

        ThemedMenuItem {
            theme: wbView.theme
            text: "Remove from Waybar"
            onTriggered: wbView.removeModule(wbView.menuColumn, wbView.menuIndex)
        }
    }

    // Modal: Clone Configuration
    Rectangle {
        visible: wbView.showCloneModal
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.7)
        z: 100

        MouseArea { anchors.fill: parent; onClicked: {} } // block clicks

        Rectangle {
            width: 480
            implicitHeight: cloneCol.implicitHeight + 36
            anchors.centerIn: parent
            radius: 10
            color: theme ? theme.surface : "#1c1c20"
            border.width: 1
            border.color: theme ? theme.accent : "#cba6f7"

            ColumnLayout {
                id: cloneCol
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                Text {
                    text: "󰑍 Clone Waybar Configuration"
                    font.pixelSize: 15
                    font.bold: true
                    color: theme ? theme.text : "#ffffff"
                }

                Text {
                    Layout.fillWidth: true
                    text: "System configurations are protected. Cloned files are named '[Custom-#]-<name>' so your customized layouts are sorted together at the top of the menu. You can customize the name below:"
                    font.pixelSize: 11
                    color: theme ? theme.muted : "#888888"
                    wrapMode: Text.WordWrap
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: 6
                    color: theme ? theme.surfaceAlt : "#24242a"
                    border.width: 1
                    border.color: theme ? theme.accent : "#cba6f7"

                    TextInput {
                        id: cloneInput
                        anchors.fill: parent
                        anchors.margins: 8
                        text: wbView.customCloneName
                        font.family: theme ? theme.fontFamily : "monospace"
                        font.pixelSize: 12
                        color: theme ? theme.text : "#ffffff"
                        onTextChanged: wbView.customCloneName = text
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: 80
                        implicitHeight: 30
                        radius: 6
                        color: cancelCloneM.containsMouse ? (theme ? theme.hover : "#2c2c34") : "transparent"
                        border.width: 1
                        border.color: theme ? theme.border : "#35353d"
                        Text { anchors.centerIn: parent; text: "Cancel"; font.pixelSize: 11; color: theme ? theme.text : "#ffffff" }
                        MouseArea {
                            id: cancelCloneM
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: wbView.showCloneModal = false
                        }
                    }

                    Rectangle {
                        implicitWidth: 110
                        implicitHeight: 30
                        radius: 6
                        color: theme ? theme.accent : "#cba6f7"
                        Text { anchors.centerIn: parent; text: "Clone & Edit"; font.pixelSize: 11; font.bold: true; color: theme ? theme.accentInk : "#111111" }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (backend && backend.waybarLayout) {
                                    backend.cloneWaybarConfig(backend.waybarLayout.name, wbView.customCloneName);
                                }
                                wbView.showCloneModal = false;
                            }
                        }
                    }
                }
            }
        }
    }

    // Modal: Add Module to Column
    Rectangle {
        visible: wbView.showAddModal
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.7)
        z: 100

        MouseArea { anchors.fill: parent; onClicked: {} } // block clicks

        Rectangle {
            width: 520
            height: 420
            anchors.centerIn: parent
            radius: 10
            color: theme ? theme.surface : "#1c1c20"
            border.width: 1
            border.color: theme ? theme.accent : "#cba6f7"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "+ Add Module to " + (wbView.addColumnTarget === "left" ? "Start" : (wbView.addColumnTarget === "center" ? "Center" : "End"))
                        font.pixelSize: 14
                        font.bold: true
                        color: theme ? theme.text : "#ffffff"
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "✕"
                        font.pixelSize: 12
                        color: theme ? theme.muted : "#888888"
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: wbView.showAddModal = false
                        }
                    }
                }

                // Search Box
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 32
                    radius: 6
                    color: theme ? theme.surfaceAlt : "#24242a"
                    border.width: 1
                    border.color: theme ? theme.border : "#35353d"

                    TextInput {
                        anchors.fill: parent
                        anchors.margins: 6
                        font.family: theme ? theme.fontFamily : "sans-serif"
                        font.pixelSize: 11
                        color: theme ? theme.text : "#ffffff"
                        onTextChanged: wbView.moduleSearchQuery = text

                        Text {
                            anchors.fill: parent
                            text: "Filter available modules..."
                            font: parent.font
                            color: theme ? theme.muted : "#666666"
                            visible: !parent.text && !parent.activeFocus
                        }
                    }
                }

                // Available Modules List
                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    Flow {
                        width: parent.width
                        spacing: 8

                        Repeater {
                            model: {
                                var all = backend && backend.waybarLayout ? (backend.waybarLayout.available_modules || []) : [];
                                if (!wbView.moduleSearchQuery) return all;
                                var q = wbView.moduleSearchQuery.toLowerCase().trim();
                                return all.filter(function(m) { return m.toLowerCase().indexOf(q) !== -1; });
                            }

                            delegate: Rectangle {
                                required property string modelData
                                implicitWidth: addPillText.implicitWidth + 20
                                implicitHeight: 30
                                radius: 6
                                color: addPillM.containsMouse ? (theme ? theme.hover : "#2e2e38") : (theme ? theme.surfaceAlt : "#222228")
                                border.width: 1
                                border.color: theme ? theme.border : "#35353d"

                                RowLayout {
                                    id: addPillText
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text { text: wbView.getModuleIcon(modelData); font.pixelSize: 11; color: theme ? theme.accent : "#cba6f7" }
                                    Text { text: modelData; font.pixelSize: 11; font.bold: true; color: theme ? theme.text : "#ffffff" }
                                }

                                MouseArea {
                                    id: addPillM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        wbView.addModule(wbView.addColumnTarget, modelData);
                                        wbView.showAddModal = false;
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
