// One Waybar module row in a Control Center column.
//
// The row is both the display and the drag target. Press the handle on the left
// and drag to move the row up or down its column; right click anywhere on the
// row for the move menu. The handle also answers the complaint that reordering
// with the arrows needs the pointer moved after every step: a drag keeps the row
// under the pointer for the whole gesture.
//
// The model is only touched when the drag is released. A reorder replaces the
// array behind the ListView, which rebuilds every delegate in the column, so
// doing it during the drag would destroy the row being dragged. For the same
// reason the drag offset is a transform on the visual row rather than a change
// to `y`: a ListView owns its delegates' y, and fighting it there would be
// overwritten on the next layout pass.

import QtQuick
import QtQuick.Layouts

Item {
    id: rowSlot

    required property string modelData
    required property int index

    property var theme: null
    // Supplied by the view so the module glyph table lives in one place.
    property var iconFor: null
    property string columnId: ""
    property int total: 0
    // One row plus the list's spacing, so a drag reads as whole rows.
    property real rowStep: 44

    signal reorderRequested(int from, int to)
    signal moveRequested(int index, string targetColumn)
    signal removeRequested(int index)
    signal editRequested(string moduleName)
    signal menuRequested(int index)

    implicitHeight: 38

    property bool dragging: false
    property real dragOffset: 0
    property int targetIndex: index

    readonly property int lastIndex: total > 0 ? total - 1 : 0

    // The drag arithmetic, split out of the handler so it can be exercised
    // directly: the pointer gesture needs a real pointer, this does not.

    // Drag travel in pixels -> the clamped offset and the slot it lands on. A
    // row cannot be dragged past either end of its column.
    function applyDrag(travel) {
        var lowest = -index * rowStep;
        var highest = (lastIndex - index) * rowStep;
        dragOffset = Math.max(lowest, Math.min(highest, travel));
        targetIndex = Math.max(0, Math.min(lastIndex,
            index + Math.round(dragOffset / rowStep)));
    }

    function beginDrag() {
        dragging = true;
        dragOffset = 0;
        targetIndex = index;
    }

    // A drag that ends where it started emits nothing.
    function endDrag() {
        if (!dragging) return;
        var from = index;
        var to = targetIndex;
        dragging = false;
        dragOffset = 0;
        targetIndex = index;
        if (to !== from) reorderRequested(from, to);
    }

    Rectangle {
        id: row
        anchors.fill: parent
        radius: 6
        color: rowMouse.containsMouse || rowSlot.dragging
            ? (theme ? theme.hover : "#26262e")
            : (theme ? theme.surfaceAlt : "#222228")
        border.width: 1
        border.color: rowSlot.dragging
            ? (theme ? theme.accent : "#cba6f7")
            : (theme ? theme.border : "#303036")
        opacity: rowSlot.dragging ? 0.92 : 1
        z: rowSlot.dragging ? 1 : 0

        transform: Translate { y: rowSlot.dragOffset }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 8
            spacing: 6

            // Drag handle. Left press and drag reorders the row.
            //
            // A DragHandler rather than a MouseArea: the column is a ListView,
            // and a Flickable takes the grab away from a child MouseArea as soon
            // as the pointer moves, so the column scrolled under the row instead
            // of the row being dragged. A pointer handler wins that negotiation.
            Item {
                id: handle
                Layout.preferredWidth: 18
                Layout.fillHeight: true

                HoverHandler {
                    id: handleHover
                    cursorShape: rowSlot.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                }

                Text {
                    anchors.centerIn: parent
                    text: "\u2261"
                    font.pixelSize: 13
                    color: rowSlot.dragging
                        ? (theme ? theme.accent : "#cba6f7")
                        : (handleHover.hovered
                            ? (theme ? theme.text : "#ffffff")
                            : (theme ? theme.muted : "#666666"))
                }

                DragHandler {
                    id: handleDrag
                    // Nothing is moved directly, so the drag only has to report
                    // its own travel; the model is reordered on release.
                    target: null
                    xAxis.enabled: false
                    yAxis.enabled: true
                    grabPermissions: PointerHandler.CanTakeOverFromAnything

                    onActiveChanged: {
                        if (active) rowSlot.beginDrag();
                        else rowSlot.endDrag();
                    }

                    onTranslationChanged: {
                        if (active) rowSlot.applyDrag(translation.y);
                    }
                }
            }

            Text {
                text: rowSlot.iconFor ? rowSlot.iconFor(rowSlot.modelData) : ""
                font.family: theme ? theme.iconFont : "sans-serif"
                font.pixelSize: 13
                color: theme ? theme.accent : "#cba6f7"
            }

            Text {
                Layout.fillWidth: true
                text: rowSlot.modelData
                font.family: theme ? theme.fontFamily : "sans-serif"
                font.pixelSize: 11
                font.bold: true
                color: theme ? theme.text : "#ffffff"
                elide: Text.ElideRight
            }

            // Move Up
            Text {
                visible: rowSlot.index > 0
                text: "\u25b2"
                font.pixelSize: 10
                color: upMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#888888")
                MouseArea {
                    id: upMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rowSlot.reorderRequested(rowSlot.index, rowSlot.index - 1)
                }
            }

            // Move Down
            Text {
                visible: rowSlot.index < rowSlot.lastIndex
                text: "\u25bc"
                font.pixelSize: 10
                color: downMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#888888")
                MouseArea {
                    id: downMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rowSlot.reorderRequested(rowSlot.index, rowSlot.index + 1)
                }
            }

            // Move one column towards End
            Text {
                visible: rowSlot.columnId !== "right"
                text: "\u2192"
                font.pixelSize: 11
                font.bold: true
                color: toEndMouse.containsMouse ? (theme ? theme.info : "#89b4fa") : (theme ? theme.muted : "#666666")
                MouseArea {
                    id: toEndMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rowSlot.moveRequested(rowSlot.index, rowSlot.columnId === "left" ? "center" : "right")
                }
            }

            // Move one column towards Start
            Text {
                visible: rowSlot.columnId !== "left"
                text: "\u2190"
                font.pixelSize: 11
                font.bold: true
                color: toStartMouse.containsMouse ? (theme ? theme.info : "#89b4fa") : (theme ? theme.muted : "#666666")
                MouseArea {
                    id: toStartMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rowSlot.moveRequested(rowSlot.index, rowSlot.columnId === "right" ? "center" : "left")
                }
            }

            // Edit Module Source in Default Editor
            Text {
                text: "\uf044"
                font.family: theme ? theme.iconFont : "sans-serif"
                font.pixelSize: 11
                color: editMouse.containsMouse ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.muted : "#777777")
                MouseArea {
                    id: editMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rowSlot.editRequested(rowSlot.modelData)
                }
            }

            // Delete from column
            Text {
                text: "\u2715"
                font.pixelSize: 10
                color: removeMouse.containsMouse ? (theme ? theme.bad : "#f38ba8") : (theme ? theme.muted : "#777777")
                MouseArea {
                    id: removeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rowSlot.removeRequested(rowSlot.index)
                }
            }
        }
    }

    // Where the dragged row would land. Drawn in this slot's own coordinates, so
    // it needs no knowledge of the list's scroll offset.
    Rectangle {
        visible: rowSlot.dragging && rowSlot.targetIndex !== rowSlot.index
        y: (rowSlot.targetIndex - rowSlot.index) * rowSlot.rowStep
        width: parent.width
        height: 2
        radius: 1
        color: theme ? theme.accent : "#cba6f7"
        z: 3
    }

    // Right click anywhere on the row, the handle included, opens the move menu.
    MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.RightButton
        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) rowSlot.menuRequested(rowSlot.index);
        }
    }
}
