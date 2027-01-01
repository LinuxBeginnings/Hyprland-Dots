// Settings view: every option shipped in config/hypr/lua/{settings,decorations,
// animations}.lua merged with the user's overrides in config/hypr/UserConfigs/.
// Edits are written to the matching UserConfigs file through the managed block.

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../components"

Item {
    id: settingsView

    property var theme: null
    property var backend: null
    property var helpService: null

    property string activeSubcategory: "input"
    property string searchQuery: ""

    // Environment variables are not hl.config() options: they are one hl.env()
    // statement each, drawn by EnvEditor from the engine's env-list.
    readonly property bool isEnv: settingsView.activeSubcategory === "env"
    // Animation presets are whole Lua preset files in config/hypr/animations/,
    // drawn by AnimationsEditor from the engine's list-animations.
    readonly property bool isAnimations: settingsView.activeSubcategory === "animations"

    // Pending edits keyed by dotted setting key.
    property var overrides: ({})
    // Bumped whenever `overrides` changes, so bindings re-evaluate.
    property int revision: 0

    readonly property var groups: {
        if (backend && backend.settingsGroups && backend.settingsGroups.length > 0)
            return backend.settingsGroups;
        return [
            { "id": "input", "title": "Input & Keyboard", "icon": "" },
            { "id": "touchpad", "title": "Touchpad & Mouse", "icon": "" },
            { "id": "gestures", "title": "Gestures", "icon": "" },
            { "id": "decorations", "title": "Decorations & Blur", "icon": "" },
            { "id": "wobble", "title": "Wobble Physics", "icon": "" },
            { "id": "animations", "title": "Animations", "icon": "" },
            { "id": "layout", "title": "Layouts", "icon": "" },
            { "id": "misc", "title": "Misc & Advanced", "icon": "" },
            { "id": "defaults", "title": "Default Applications", "icon": "" },
            { "id": "env", "title": "Environment", "icon": "" }
        ];
    }

    // Settings for the active subcategory, or matches across every group when searching.
    readonly property var visibleSettings: {
        if (!backend || !backend.settings) return [];
        var q = settingsView.searchQuery.toLowerCase().trim();
        var out = [];
        for (var i = 0; i < backend.settings.length; i++) {
            var e = backend.settings[i];
            if (q === "") {
                if (e.group !== settingsView.activeSubcategory) continue;
            } else if ((e.label + " " + e.key).toLowerCase().indexOf(q) === -1) {
                continue;
            }
            out.push(e);
        }
        return out;
    }

    // Which UserConfigs file the active subcategory writes to.
    readonly property string targetFile: {
        if (settingsView.isEnv && backend) {
            return backend.envUserFile
                ? backend.envUserFile
                : backend.configHome + "/hypr/UserConfigs/user_env.lua";
        }
        if (settingsView.isAnimations && backend) {
            return backend.animationsUserFile
                ? backend.animationsUserFile
                : backend.configHome + "/hypr/UserConfigs/user_animations.lua";
        }
        if (backend && backend.settings) {
            for (var i = 0; i < backend.settings.length; i++) {
                if (backend.settings[i].group === settingsView.activeSubcategory) {
                    return backend.configHome + "/hypr/UserConfigs/" + backend.settings[i].target;
                }
            }
        }
        return backend ? backend.configHome + "/hypr/UserConfigs/user_settings.lua" : "";
    }

    readonly property int pendingCount: {
        settingsView.revision;
        var n = 0;
        for (var k in settingsView.overrides) n++;
        return n;
    }

    function currentValue(entry) {
        settingsView.revision;
        var o = settingsView.overrides[entry.key];
        return (o !== undefined) ? o.value : entry.value;
    }

    function isModified(entry) {
        settingsView.revision;
        var o = settingsView.overrides[entry.key];
        var v = (o !== undefined) ? o.value : entry.value;
        return v !== entry.default;
    }

    function isPending(entry) {
        settingsView.revision;
        return settingsView.overrides[entry.key] !== undefined;
    }

    function setValue(entry, value) {
        var next = {};
        for (var k in settingsView.overrides) next[k] = settingsView.overrides[k];
        next[entry.key] = { "target": entry.target, "key": entry.key, "value": value };
        settingsView.overrides = next;
        settingsView.revision++;
    }

    function clearPending() {
        settingsView.overrides = ({});
        settingsView.revision++;
    }

    function pendingChanges() {
        var arr = [];
        for (var k in settingsView.overrides) arr.push(settingsView.overrides[k]);
        return arr;
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        HelpDrawer {
            Layout.fillWidth: true
            theme: settingsView.theme
            backend: settingsView.backend
            targetFile: settingsView.targetFile
            helpData: settingsView.helpService ? settingsView.helpService.getHelp("settings", settingsView.activeSubcategory) : null
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            SubcategoryNav {
                Layout.fillHeight: true
                theme: settingsView.theme
                categories: settingsView.groups
                activeSubcategory: settingsView.activeSubcategory
                onSubcategorySelected: function(catId) {
                    settingsView.activeSubcategory = catId;
                    settingsView.searchQuery = "";
                    searchInput.text = "";
                }
            }

            EnvEditor {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: settingsView.isEnv
                theme: settingsView.theme
                backend: settingsView.backend
            }

            AnimationsEditor {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: settingsView.isAnimations
                theme: settingsView.theme
                backend: settingsView.backend
            }

            ColumnLayout {
                visible: !settingsView.isEnv && !settingsView.isAnimations
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                // Search across every group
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

                        Text {
                            text: ""
                            font.family: theme ? theme.iconFont : "sans-serif"
                            font.pixelSize: 12
                            color: theme ? theme.muted : "#888888"
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            font.family: theme ? theme.fontFamily : "sans-serif"
                            font.pixelSize: 11
                            color: theme ? theme.text : "#ffffff"
                            clip: true
                            onTextChanged: settingsView.searchQuery = text

                            Text {
                                anchors.fill: parent
                                text: "Search every setting by name or key..."
                                font: parent.font
                                color: theme ? theme.muted : "#666666"
                                visible: !searchInput.text && !searchInput.activeFocus
                            }
                        }

                        Text {
                            visible: settingsView.pendingCount > 0
                            text: settingsView.pendingCount + " pending"
                            font.family: theme ? theme.fontFamily : "sans-serif"
                            font.pixelSize: 10
                            color: theme ? theme.warning : "#f9e2af"
                        }
                    }
                }

                // Settings list
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 8
                    color: theme ? theme.surface : "#1c1c20"
                    border.width: 1
                    border.color: theme ? theme.border : "#303036"
                    clip: true

                    ListView {
                        id: settingsList
                        anchors.fill: parent
                        anchors.margins: 4
                        model: settingsView.visibleSettings
                        spacing: 2
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: SettingRow {
                            required property var modelData
                            width: settingsList.width
                            theme: settingsView.theme
                            entry: modelData
                            value: settingsView.currentValue(modelData)
                            modified: settingsView.isModified(modelData)
                            pending: settingsView.isPending(modelData)
                            onValueEdited: function(newValue) {
                                settingsView.setValue(modelData, newValue);
                            }
                            onResetRequested: {
                                // Drop any pending edit, then remove the stored override.
                                var next = {};
                                for (var k in settingsView.overrides) {
                                    if (k !== modelData.key) next[k] = settingsView.overrides[k];
                                }
                                settingsView.overrides = next;
                                settingsView.revision++;
                                if (settingsView.backend) {
                                    settingsView.backend.resetSetting(modelData.target, modelData.key);
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: settingsView.visibleSettings.length === 0
                            text: backend && backend.settings.length === 0
                                ? "Loading settings..."
                                : "No settings match"
                            font.family: theme ? theme.fontFamily : "sans-serif"
                            font.pixelSize: 12
                            color: theme ? theme.muted : "#888888"
                        }
                    }
                }
            }
        }

        // EnvEditor and AnimationsEditor bring their own bars, pointed at
        // user_env.lua and user_animations.lua.
        ActionButtons {
            visible: !settingsView.isEnv && !settingsView.isAnimations
            Layout.fillWidth: true
            theme: settingsView.theme
            backend: settingsView.backend
            targetFile: settingsView.targetFile
            canApply: settingsView.pendingCount > 0
            onApplyClicked: {
                if (backend && settingsView.pendingCount > 0) {
                    backend.applySettings(settingsView.pendingChanges());
                    settingsView.clearPending();
                }
            }
            onValidateClicked: {
                if (backend) {
                    validateSettingsProcess.command = [backend.script, "validate", settingsView.targetFile];
                    validateSettingsProcess.running = true;
                }
            }
        }
    }

    Process {
        id: validateSettingsProcess
        stdout: StdioCollector {
            onStreamFinished: {
                if (backend) {
                    backend.statusMessage = "Syntax check passed for " + settingsView.targetFile.split('/').pop();
                    backend.statusType = "success";
                }
            }
        }
    }
}
