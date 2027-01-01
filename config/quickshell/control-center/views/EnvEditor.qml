// Environment section of the Settings tab.
//
// Lists every hl.env() variable in effect: the ones lua/env.lua ships and the
// ones UserConfigs/user_env.lua holds. Editing a shipped value, or adding a new
// variable, writes an entry into the managed block of user_env.lua; switching a
// line off comments it out, so the shipped value applies again.
//
// `owned` marks the rows user_env.lua is responsible for. It starts as the
// engine's `source === "user"` and turns on as soon as a shipped row is edited,
// which is what puts it in the payload sent on Apply.

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../components"

Item {
    id: envEditor

    property var theme: null
    property var backend: null

    property string searchQuery: ""
    property var rows: []
    property bool dirty: false
    // Set between Apply and the engine's answer, so the re-fetch that follows a
    // successful apply is allowed to replace the rows while `dirty` is still set.
    property bool awaitingApply: false
    property int revision: 0

    property string newName: ""
    property string newValue: ""
    property string addError: ""

    readonly property string userFile: backend && backend.envUserFile
        ? backend.envUserFile
        : (backend ? backend.configHome + "/hypr/UserConfigs/user_env.lua" : "")

    // Deliberately independent of `revision`: re-evaluating this would rebuild
    // every delegate, and a rebuild drops the focus of the field being typed in.
    readonly property var visibleRows: {
        var q = envEditor.searchQuery.toLowerCase().trim();
        if (q === "") return envEditor.rows;
        var out = [];
        for (var i = 0; i < envEditor.rows.length; i++) {
            var r = envEditor.rows[i];
            if ((r.name + " " + r.value).toLowerCase().indexOf(q) === -1) continue;
            out.push(r);
        }
        return out;
    }

    readonly property int ownedCount: {
        envEditor.revision;
        var n = 0;
        for (var i = 0; i < envEditor.rows.length; i++) {
            if (envEditor.rows[i].owned) n++;
        }
        return n;
    }

    function loadFromBackend() {
        if (!envEditor.backend) return;
        var source = envEditor.backend.envEntries || [];
        var next = [];
        for (var i = 0; i < source.length; i++) {
            var r = source[i];
            next.push({
                "name": r.name,
                "value": r.value,
                "default": r.default,
                "has_default": r.has_default === true,
                "enabled": r.enabled !== false,
                "source": r.source,
                "owned": r.source === "user",
                "readonly": r.readonly === true
            });
        }
        envEditor.rows = next;
        envEditor.revision++;
        envEditor.dirty = false;
    }

    function indexOfRow(name) {
        for (var i = 0; i < envEditor.rows.length; i++) {
            if (envEditor.rows[i].name === name) return i;
        }
        return -1;
    }

    // Edited in place: reassigning the model would rebuild the list and take the
    // focus out of the field. `revision` is what tells the row to redraw.
    function setRowValue(name, value) {
        var i = envEditor.indexOfRow(name);
        if (i < 0) return;
        var r = envEditor.rows[i];
        if (r.readonly) return;
        // Clicking through a field is not an edit, and must not turn a shipped
        // value into an override of itself.
        if (String(r.value) === String(value)) return;
        r.value = value;
        r.owned = true;
        r.enabled = true;
        r.source = "user";
        envEditor.dirty = true;
        envEditor.revision++;
    }

    function toggleRow(name) {
        var i = envEditor.indexOfRow(name);
        if (i < 0) return;
        var r = envEditor.rows[i];
        if (r.readonly) return;
        r.owned = true;
        r.enabled = !r.enabled;
        envEditor.dirty = true;
        envEditor.revision++;
    }

    // Back to the shipped value: drop the entry, so the shipped file's value
    // applies again. A variable with no shipped value has nothing to fall back
    // to, so the entry goes.
    function resetRow(name) {
        var i = envEditor.indexOfRow(name);
        if (i < 0) return;
        var r = envEditor.rows[i];
        if (r.has_default) {
            r.value = r.default;
            r.enabled = true;
            r.owned = false;
            envEditor.dirty = true;
            envEditor.revision++;
            return;
        }
        envEditor.deleteRow(name);
    }

    function deleteRow(name) {
        var i = envEditor.indexOfRow(name);
        if (i < 0) return;
        var next = envEditor.rows.slice();
        next.splice(i, 1);
        envEditor.rows = next;
        envEditor.dirty = true;
        envEditor.revision++;
    }

    function validName(name) {
        return /^[A-Za-z_][A-Za-z0-9_]*$/.test(name);
    }

    function addRow() {
        var name = envEditor.newName.trim();
        var value = envEditor.newValue;
        if (!envEditor.validName(name)) {
            envEditor.addError = "A name starts with a letter or _ and holds letters, digits and _";
            return;
        }
        if (name === "DOTS_VERSION") {
            envEditor.addError = "DOTS_VERSION is read-only";
            return;
        }
        envEditor.addError = "";

        var i = envEditor.indexOfRow(name);
        if (i >= 0) {
            if (envEditor.rows[i].readonly) {
                envEditor.addError = name + " is read-only";
                return;
            }
            var next = envEditor.rows.slice();
            next[i].value = value;
            next[i].owned = true;
            next[i].enabled = true;
            next[i].source = "user";
            envEditor.rows = next;
        } else {
            var appended = envEditor.rows.slice();
            appended.push({
                "name": name,
                "value": value,
                "default": "",
                "has_default": false,
                "enabled": true,
                "source": "user",
                "owned": true,
                "readonly": false
            });
            envEditor.rows = appended;
        }

        envEditor.newName = "";
        envEditor.newValue = "";
        newNameInput.text = "";
        newValueInput.text = "";
        envEditor.dirty = true;
        envEditor.revision++;
    }

    // Everything the panel showed, and the entries user_env.lua should hold.
    // The engine needs both: a name it showed and was not sent back was deleted
    // on purpose, while a name it never showed was written by something else and
    // is left alone.
    function pendingPayload() {
        var entries = [];
        var known = [];
        for (var i = 0; i < envEditor.rows.length; i++) {
            var r = envEditor.rows[i];
            known.push(r.name);
            if (r.owned && !r.readonly) {
                entries.push({ "name": r.name, "value": r.value, "enabled": r.enabled });
            }
        }
        return { "entries": entries, "known": known };
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // Add a variable
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.preferredWidth: 220
                implicitHeight: 32
                radius: 6
                color: theme ? theme.surface : "#202024"
                border.width: 1
                border.color: newNameInput.activeFocus ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.border : "#35353d")

                TextInput {
                    id: newNameInput
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    font.family: theme ? theme.fontFamily : "monospace"
                    font.pixelSize: 11
                    color: theme ? theme.text : "#ffffff"
                    clip: true
                    text: envEditor.newName
                    onTextChanged: envEditor.newName = text

                    Text {
                        anchors.fill: parent
                        text: "VARIABLE_NAME"
                        font: parent.font
                        color: theme ? theme.muted : "#666666"
                        visible: !newNameInput.text && !newNameInput.activeFocus
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 32
                radius: 6
                color: theme ? theme.surface : "#202024"
                border.width: 1
                border.color: newValueInput.activeFocus ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.border : "#35353d")

                TextInput {
                    id: newValueInput
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    font.family: theme ? theme.fontFamily : "monospace"
                    font.pixelSize: 11
                    color: theme ? theme.text : "#ffffff"
                    clip: true
                    text: envEditor.newValue
                    onTextChanged: envEditor.newValue = text

                    Text {
                        anchors.fill: parent
                        text: "value"
                        font: parent.font
                        color: theme ? theme.muted : "#666666"
                        visible: !newValueInput.text && !newValueInput.activeFocus
                    }
                }
            }

            Rectangle {
                implicitWidth: addLabel.implicitWidth + 24
                implicitHeight: 32
                radius: 6
                color: addMouse.containsMouse ? (theme ? Qt.lighter(theme.accent, 1.1) : "#d9b8ff") : (theme ? theme.accent : "#cba6f7")

                Text {
                    id: addLabel
                    anchors.centerIn: parent
                    text: "+ Add Variable"
                    font.family: theme ? theme.fontFamily : "sans-serif"
                    font.pixelSize: 11
                    font.bold: true
                    color: theme ? theme.accentInk : "#111111"
                }

                MouseArea {
                    id: addMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: envEditor.addRow()
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: envEditor.addError.length > 0
            text: envEditor.addError
            font.family: theme ? theme.fontFamily : "sans-serif"
            font.pixelSize: 10
            color: theme ? theme.bad : "#f38ba8"
            elide: Text.ElideRight
        }

        // Search
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 32
            radius: 6
            color: theme ? theme.surface : "#202024"
            border.width: 1
            border.color: searchInput.activeFocus ? (theme ? theme.accent : "#cba6f7") : (theme ? theme.border : "#35353d")

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 8

                TextInput {
                    id: searchInput
                    Layout.fillWidth: true
                    font.family: theme ? theme.fontFamily : "sans-serif"
                    font.pixelSize: 11
                    color: theme ? theme.text : "#ffffff"
                    clip: true
                    onTextChanged: envEditor.searchQuery = text

                    Text {
                        anchors.fill: parent
                        text: "Search environment variables..."
                        font: parent.font
                        color: theme ? theme.muted : "#666666"
                        visible: !searchInput.text && !searchInput.activeFocus
                    }
                }

                Text {
                    visible: envEditor.ownedCount > 0
                    text: envEditor.ownedCount + " from user_env.lua"
                    font.family: theme ? theme.fontFamily : "sans-serif"
                    font.pixelSize: 10
                    color: theme ? theme.warning : "#f9e2af"
                }
            }
        }

        // Variables
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 8
            color: theme ? theme.surface : "#1c1c20"
            border.width: 1
            border.color: theme ? theme.border : "#303036"
            clip: true

            ListView {
                id: envList
                anchors.fill: parent
                anchors.margins: 4
                model: envEditor.visibleRows
                spacing: 2
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                delegate: EnvRow {
                    required property var modelData
                    width: envList.width
                    theme: envEditor.theme
                    entry: modelData
                    revision: envEditor.revision
                    onToggled: envEditor.toggleRow(modelData.name)
                    onValueEdited: function(newValue) {
                        envEditor.setRowValue(modelData.name, newValue);
                    }
                    onResetRequested: envEditor.resetRow(modelData.name)
                    onDeleteRequested: envEditor.deleteRow(modelData.name)
                }

                Text {
                    anchors.centerIn: parent
                    visible: envEditor.visibleRows.length === 0
                    text: envEditor.rows.length === 0 ? "Loading environment..." : "No variables match"
                    font.family: theme ? theme.fontFamily : "sans-serif"
                    font.pixelSize: 12
                    color: theme ? theme.muted : "#888888"
                }
            }
        }

        ActionButtons {
            Layout.fillWidth: true
            theme: envEditor.theme
            backend: envEditor.backend
            targetFile: envEditor.userFile
            canApply: envEditor.dirty
            onApplyClicked: {
                if (!envEditor.backend || !envEditor.dirty) return;
                envEditor.awaitingApply = true;
                envEditor.backend.applyEnv(envEditor.pendingPayload());
            }
            onValidateClicked: {
                if (envEditor.backend) {
                    validateEnvProcess.command = [envEditor.backend.script, "validate", envEditor.userFile];
                    validateEnvProcess.running = true;
                }
            }
        }
    }

    Process {
        id: validateEnvProcess
        stdout: StdioCollector {
            onStreamFinished: {
                if (envEditor.backend) {
                    envEditor.backend.statusMessage = "Syntax check passed for " + envEditor.userFile.split('/').pop();
                    envEditor.backend.statusType = "success";
                }
            }
        }
    }

    Connections {
        target: envEditor.backend

        function onEnvEntriesChanged() {
            // A refresh that is not the answer to an apply must not throw away
            // edits that have not been applied yet.
            if (envEditor.dirty && !envEditor.awaitingApply) return;
            envEditor.awaitingApply = false;
            envEditor.loadFromBackend();
        }

        function onHasErrorChanged() {
            // A rejected apply keeps the rows as they are, so it can be fixed
            // and applied again.
            if (envEditor.backend && envEditor.backend.hasError) envEditor.awaitingApply = false;
        }
    }

    Component.onCompleted: envEditor.loadFromBackend()
}
