// Backend communication bridge between Control Center QML and KoolSettingsEngine.sh

import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: backend

    readonly property string configHome: {
        var xdg = Quickshell.env("XDG_CONFIG_HOME");
        if (xdg) return xdg;
        var home = Quickshell.env("HOME");
        return (home ? home : "") + "/.config";
    }

    readonly property string script: configHome + "/hypr/scripts/KoolSettingsEngine.sh"

    property var systemInfo: ({
        "dots_version": "v3.0.0",
        "hyprland_version": "v0.57.x",
        "distro": "Linux",
        "kernel": "Unknown"
    })

    property var keybinds: []
    property var windowRules: []
    property var startupApps: []
    property var toggles: ({
        "weather_units": "metric",
        "wobble_enabled": false,
        "update_news_enabled": false,
        "donation_nag_enabled": false,
        "kitty_theme": "Default no color",
        "ghostty_theme": "Default - no color",
        "witty_theme": "Default - no color",
        "foot_theme": "Default - no color",
        "foot_server_running": false,
        "foot_server_enabled": false,
        "zsh_theme": "Default",
        "rofi_theme": "Default",
        "global_theme": "Theme set by wallpaper",
        "kool_launcher_swapped": false
    })

    // Waybar Visual Editor state
    property string waybarActiveConfig: "TOP-Default"
    property var waybarConfigs: []
    property var waybarLayout: ({
        "name": "TOP-Default",
        "path": "",
        "is_custom": false,
        "suggested_clone": "[Custom-1]-TOP-Default",
        "layer": "top",
        "position": "top",
        "modules_left": [],
        "modules_center": [],
        "modules_right": [],
        "available_modules": []
    })

    // Settings model: every shipped option merged with the user's overrides.
    property var settings: []
    property var settingsGroups: []
    property var monitors: []

    // Environment model: every hl.env() variable in effect, merged the same way.
    property var envEntries: []
    property string envUserFile: ""

    // Animation presets model: available files in config/hypr/animations and active preset.
    property var animations: []
    property string currentAnimation: ""
    property string currentAnimationLabel: "default"
    property string animationsUserFile: ""

    property bool busy: false
    property string statusMessage: ""
    property string statusType: "normal" // "normal", "success", "error"
    property bool hasError: false
    property string lastErrorMessage: ""
    property string lastErrorTarget: ""

    function refreshAll() {
        fetchInfoProcess.running = true;
        fetchKeybindsProcess.running = true;
        fetchRulesProcess.running = true;
        fetchStartupProcess.running = true;
        fetchTogglesProcess.running = true;
        fetchSettingsProcess.running = true;
        fetchEnvProcess.running = true;
        fetchAnimationsProcess.running = true;
        fetchMonitorsProcess.running = true;
        fetchWaybarConfigsProcess.running = true;
        loadWaybarLayoutProcess.command = [backend.script, "get-waybar-layout", ""];
        loadWaybarLayoutProcess.running = true;
    }

    function fetchSettings() {
        fetchSettingsProcess.running = true;
    }

    function fetchToggles() {
        fetchTogglesProcess.running = true;
    }

    function fetchEnv() {
        fetchEnvProcess.running = true;
    }

    function fetchAnimations() {
        fetchAnimationsProcess.running = true;
    }

    function applyAnimation(presetName) {
        if (!presetName) return;
        backend.busy = true;
        backend.statusMessage = "Applying animation preset: " + presetName + "...";
        backend.statusType = "normal";
        applyAnimationProcess.command = [backend.script, "apply-animation", presetName];
        applyAnimationProcess.running = true;
    }

    // `payload` carries every variable the panel showed (known) and the ones the
    // user file should hold (entries), so the engine can tell a deletion from a
    // line written while the panel was open.
    function applyEnv(payload) {
        backend.busy = true;
        backend.statusMessage = "Validating and applying environment variables...";
        backend.statusType = "normal";
        applyEnvProcess.command = [backend.script, "apply-env", JSON.stringify(payload || {})];
        applyEnvProcess.running = true;
    }

    function applySettings(changes) {
        backend.busy = true;
        backend.statusMessage = "Validating and applying settings...";
        backend.statusType = "normal";
        applySettingsProcess.command = [backend.script, "apply-settings", JSON.stringify(changes || [])];
        applySettingsProcess.running = true;
    }

    function resetSetting(target, key) {
        backend.busy = true;
        backend.statusMessage = "Restoring the shipped default...";
        backend.statusType = "normal";
        resetSettingProcess.command = [backend.script, "reset-setting", target, key];
        resetSettingProcess.running = true;
    }

    function applyStartup(commands) {
        backend.busy = true;
        backend.statusMessage = "Saving startup applications...";
        backend.statusType = "normal";
        applyStartupProcess.command = [backend.script, "apply-startup", JSON.stringify(commands || [])];
        applyStartupProcess.running = true;
    }

    function deleteRule(name) {
        backend.busy = true;
        backend.statusMessage = "Deleting rule...";
        backend.statusType = "normal";
        deleteRuleProcess.command = [backend.script, "delete-rule", name];
        deleteRuleProcess.running = true;
    }

    function deleteLayerRule(name) {
        backend.busy = true;
        backend.statusMessage = "Deleting layer rule...";
        backend.statusType = "normal";
        deleteLayerRuleProcess.command = [backend.script, "delete-layer-rule", name];
        deleteLayerRuleProcess.running = true;
    }

    function deleteKeybind(chord) {
        backend.busy = true;
        backend.statusMessage = "Deleting keybind...";
        backend.statusType = "normal";
        deleteKeybindProcess.command = [backend.script, "delete-keybind", chord];
        deleteKeybindProcess.running = true;
    }

    function fetchMonitors() {
        fetchMonitorsProcess.running = true;
    }

    function applyKeybind(mods, key, actionType, actionVal, desc, origMods, origKey) {
        backend.busy = true;
        backend.statusMessage = "Validating and applying keybinding...";
        backend.statusType = "normal";
        applyKeybindProcess.command = [
            backend.script, "apply-keybind",
            mods, key, actionType, actionVal, desc,
            origMods || "", origKey || ""
        ];
        applyKeybindProcess.running = true;
    }

    function applyRule(name, matchObj, actionsObj) {
        backend.busy = true;
        backend.statusMessage = "Validating and applying window rule...";
        backend.statusType = "normal";
        applyRuleProcess.command = [
            backend.script, "apply-rule",
            name, JSON.stringify(matchObj), JSON.stringify(actionsObj)
        ];
        applyRuleProcess.running = true;
    }

    function applyLayerRule(name, matchObj, actionsObj) {
        backend.busy = true;
        backend.statusMessage = "Validating and applying layer rule...";
        backend.statusType = "normal";
        applyLayerRuleProcess.command = [
            backend.script, "apply-layer-rule",
            name, JSON.stringify(matchObj), JSON.stringify(actionsObj)
        ];
        applyLayerRuleProcess.running = true;
    }

    function setToggle(toggleName, val) {
        backend.busy = true;
        toggleProcess.command = [backend.script, "set-toggle", toggleName, val || ""];
        toggleProcess.running = true;
    }

    function revertFile(targetFile) {
        backend.busy = true;
        backend.statusMessage = "Reverting to backup...";
        revertProcess.command = [backend.script, "revert", targetFile];
        revertProcess.running = true;
    }

    function copyErrorToClipboard() {
        copyErrorProcess.running = true;
    }

    function editFile(targetFile) {
        if (!targetFile) return;
        editFileProcess.command = [backend.script, "edit-file", targetFile];
        editFileProcess.running = true;
    }

    function fetchWaybarConfigs() {
        fetchWaybarConfigsProcess.running = true;
    }

    function loadWaybarLayout(cfgName) {
        backend.busy = true;
        loadWaybarLayoutProcess.command = [backend.script, "get-waybar-layout", cfgName || ""];
        loadWaybarLayoutProcess.running = true;
    }

    function cloneWaybarConfig(sourceName, customName) {
        backend.busy = true;
        backend.statusMessage = "Cloning Waybar layout configuration...";
        backend.statusType = "normal";
        cloneWaybarProcess.command = [backend.script, "clone-waybar-config", sourceName || "", customName || ""];
        cloneWaybarProcess.running = true;
    }

    function saveWaybarLayout(configName, leftArr, centerArr, rightArr, activate) {
        backend.busy = true;
        backend.statusMessage = "Validating and saving Waybar layout...";
        backend.statusType = "normal";
        saveWaybarProcess.command = [
            backend.script, "save-waybar-layout",
            configName,
            JSON.stringify(leftArr || []),
            JSON.stringify(centerArr || []),
            JSON.stringify(rightArr || []),
            activate !== false ? "true" : "false"
        ];
        saveWaybarProcess.running = true;
    }

    function renameWaybarConfig(oldName, newName) {
        backend.busy = true;
        backend.statusMessage = "Renaming Waybar layout...";
        backend.statusType = "normal";
        renameWaybarProcess.command = [backend.script, "rename-waybar-config", oldName || "", newName || ""];
        renameWaybarProcess.running = true;
    }

    function deleteWaybarConfig(cfgName) {
        backend.busy = true;
        backend.statusMessage = "Deleting Waybar layout...";
        backend.statusType = "normal";
        deleteWaybarProcess.command = [backend.script, "delete-waybar-config", cfgName || ""];
        deleteWaybarProcess.running = true;
    }

    function validateWaybarSyntax(configNameOrPath) {
        backend.busy = true;
        var p = configNameOrPath;
        if (p && !p.startsWith("/")) {
            p = configHome + "/hypr/waybar/configs/" + p;
        }
        validateWaybarProcess.command = [backend.script, "validate-waybar-syntax", p || ""];
        validateWaybarProcess.running = true;
    }

    function editWaybarModule(moduleName) {
        findWaybarModuleProcess.command = [backend.script, "find-waybar-module", moduleName];
        findWaybarModuleProcess.running = true;
    }

    function launchSddmWallpaper() {
        launchSddmWallpaperProcess.command = [configHome + "/hypr/scripts/sddm_wallpaper.sh", "--normal"];
        launchSddmWallpaperProcess.running = true;
    }

    function launchWallpaperCarousel() {
        launchWallpaperCarouselProcess.command = [configHome + "/hypr/scripts/QsWallpaper.sh", "select"];
        launchWallpaperCarouselProcess.running = true;
    }

    function launchHyprlockWallpaper() {
        launchHyprlockWallpaperProcess.command = [configHome + "/hypr/scripts/QsWallpaper.sh", "select-hyprlock"];
        launchHyprlockWallpaperProcess.running = true;
    }

    function launchWlogoutTheme() {
        launchWlogoutThemeProcess.command = [configHome + "/hypr/scripts/RofiWlogoutTheme.sh"];
        launchWlogoutThemeProcess.running = true;
    }

    // Terminal Theme Selection State
    property var currentTerminalThemes: []
    property string activeThemeTerminal: ""
    property string activeThemeTerminalName: ""
    property string activeThemeCurrent: ""
    property bool themeDialogVisible: false

    function openThemeDialog(term, termName, currentTheme) {
        backend.activeThemeTerminal = term;
        backend.activeThemeTerminalName = termName;
        backend.activeThemeCurrent = currentTheme || "";
        backend.currentTerminalThemes = [];
        backend.themeDialogVisible = true;
        backend.fetchTerminalThemes(term);
    }

    function closeThemeDialog() {
        backend.themeDialogVisible = false;
        backend.activeThemeTerminal = "";
        backend.activeThemeTerminalName = "";
        backend.currentTerminalThemes = [];
    }

    function fetchTerminalThemes(term) {
        backend.busy = true;
        fetchTerminalThemesProcess.command = [backend.script, "list-terminal-themes", term];
        fetchTerminalThemesProcess.running = true;
    }

    function themeTargetLabel(term) {
        if (term === "zsh") return "Oh-My-Zsh";
        if (term === "rofi") return "Rofi";
        if (term === "global") return "Global";
        if (term === "kitty") return "Kitty";
        if (term === "ghostty") return "Ghostty";
        if (term === "witty") return "Witty";
        if (term === "foot") return "Foot";
        if (term === "superfile") return "Superfile";
        return term || "Terminal";
    }

    function footServerAction(action) {
        backend.busy = true;
        var act = action || "status";
        var verb = act === "start" ? "Starting" :
                   act === "stop" ? "Stopping" :
                   act === "restart" ? "Restarting" :
                   act === "enable" ? "Enabling startup for" :
                   act === "disable" ? "Disabling startup for" : "Updating";
        backend.statusMessage = verb + " Foot server...";
        backend.statusType = "normal";
        footServerProcess.command = [backend.script, "foot-server", act];
        footServerProcess.running = true;
    }

    function applyTerminalTheme(term, themeName) {
        backend.busy = true;
        backend.statusMessage = "Applying " + backend.themeTargetLabel(term) + " theme: " + themeName + "...";
        backend.statusType = "normal";
        applyTerminalThemeProcess.command = [backend.script, "apply-terminal-theme", term, themeName];
        applyTerminalThemeProcess.running = true;
    }

    Process {
        id: fetchTerminalThemesProcess
        stdout: StdioCollector {
            onStreamFinished: {
                backend.busy = false;
                try {
                    var res = JSON.parse(text);
                    if (res && res.themes) {
                        backend.currentTerminalThemes = res.themes;
                        if (res.current) {
                            backend.activeThemeCurrent = res.current;
                        }
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: applyTerminalThemeProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res && res.applied) {
                        var termLabel = backend.themeTargetLabel(res.terminal);
                        backend.statusMessage = termLabel + " theme applied: " + (res.theme || "");
                        backend.statusType = "success";
                        backend.hasError = false;
                        backend.fetchToggles();
                    } else {
                        backend.statusMessage = "Failed to apply theme: " + (res.error || "Unknown error");
                        backend.statusType = "error";
                        backend.hasError = true;
                        backend.lastErrorMessage = res.error || "Failed to apply theme";
                        backend.lastErrorTarget = (res.terminal || "terminal") + " config";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: footServerProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res && res.ok) {
                        if (res.action === "enable" || res.action === "disable") {
                            backend.statusMessage = "Foot server startup " + (res.enabled_on_startup ? "enabled" : "disabled") + " in user_startup.lua";
                        } else {
                            var stateLabel = res.running ? "Running" : "Stopped";
                            backend.statusMessage = "Foot server " + (res.action || "updated") + " (" + stateLabel + ")";
                        }
                        backend.statusType = "success";
                        backend.hasError = false;
                    } else if (res) {
                        backend.statusMessage = res.error || "Foot server command failed";
                        backend.statusType = "error";
                        backend.hasError = true;
                        backend.lastErrorMessage = res.error || "Foot server command failed";
                        backend.lastErrorTarget = "foot.ini";
                    }
                } catch (e) {}
                backend.fetchToggles();
                fetchStartupProcess.running = true;
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: launchSddmWallpaperProcess
    }

    Process {
        id: launchWallpaperCarouselProcess
    }

    Process {
        id: launchHyprlockWallpaperProcess
    }

    Process {
        id: launchWlogoutThemeProcess
    }

    // Processes
    Process {
        id: fetchInfoProcess
        command: [backend.script, "get-info"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    backend.systemInfo = JSON.parse(text);
                } catch (e) {}
            }
        }
    }

    Process {
        id: fetchKeybindsProcess
        command: [backend.script, "list-keybinds"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    backend.keybinds = JSON.parse(text);
                } catch (e) {}
            }
        }
    }

    Process {
        id: fetchRulesProcess
        command: [backend.script, "list-rules"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    backend.windowRules = JSON.parse(text);
                } catch (e) {}
            }
        }
    }

    Process {
        id: fetchStartupProcess
        command: [backend.script, "list-startup"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    backend.startupApps = JSON.parse(text);
                } catch (e) {}
            }
        }
    }

    Process {
        id: fetchTogglesProcess
        command: [backend.script, "get-toggles"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    backend.toggles = JSON.parse(text);
                } catch (e) {}
            }
        }
    }

    Process {
        id: fetchSettingsProcess
        command: [backend.script, "get-settings"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.settings) backend.settings = res.settings;
                    if (res.groups) backend.settingsGroups = res.groups;
                } catch (e) {}
            }
        }
    }

    Process {
        id: fetchEnvProcess
        command: [backend.script, "env-list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.entries) backend.envEntries = res.entries;
                    if (res.user_file) backend.envUserFile = res.user_file;
                } catch (e) {}
            }
        }
    }

    Process {
        id: fetchAnimationsProcess
        command: [backend.script, "list-animations"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.animations) backend.animations = res.animations;
                    backend.currentAnimation = res.current || "";
                    backend.currentAnimationLabel = res.current_label || (res.current ? res.current : "default");
                    if (res.user_file) backend.animationsUserFile = res.user_file;
                } catch (e) {}
            }
        }
    }

    Process {
        id: applyAnimationProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res && res.applied) {
                        backend.statusMessage = "Animation preset applied: " + (res.preset || "");
                        backend.statusType = "success";
                        backend.hasError = false;
                        backend.fetchAnimations();
                        backend.fetchSettings();
                        backend.fetchToggles();
                    } else {
                        backend.statusMessage = "Failed to apply animation: " + (res && res.error ? res.error : "Unknown error");
                        backend.statusType = "error";
                        backend.hasError = true;
                        backend.lastErrorMessage = (res && res.error) ? res.error : "Failed to apply animation";
                        backend.lastErrorTarget = "user_animations.lua";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: fetchMonitorsProcess
        command: [backend.script, "list-monitors"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    backend.monitors = JSON.parse(text);
                } catch (e) {}
            }
        }
    }

    Process {
        id: applySettingsProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.applied) {
                        backend.statusMessage = "Settings applied and Hyprland reloaded.";
                        backend.statusType = "success";
                        backend.hasError = false;
                        backend.fetchSettings();
                        backend.fetchToggles();
                    } else {
                        backend.statusMessage = res.error || "Failed to apply settings";
                        backend.statusType = "error";
                        backend.hasError = true;
                        backend.lastErrorMessage = res.error || "Validation failed";
                        backend.lastErrorTarget = "UserConfigs";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: resetSettingProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.applied) {
                        backend.statusMessage = "Restored the shipped default.";
                        backend.statusType = "success";
                        backend.hasError = false;
                        backend.fetchSettings();
                    } else {
                        backend.statusMessage = res.error || "Failed to reset setting";
                        backend.statusType = "error";
                        backend.hasError = true;
                        backend.lastErrorMessage = res.error || "Reset failed";
                        backend.lastErrorTarget = "UserConfigs";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: applyEnvProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.applied) {
                        backend.statusMessage = "Environment variables applied and Hyprland reloaded.";
                        backend.statusType = "success";
                        backend.hasError = false;
                        backend.fetchEnv();
                        // Default Applications reads EDITOR and VISUAL out of
                        // user_env.lua, and the toggles read WEATHER_UNITS from it.
                        backend.fetchSettings();
                        backend.fetchToggles();
                    } else {
                        backend.statusMessage = res.error || "Failed to apply environment variables";
                        backend.statusType = "error";
                        backend.hasError = true;
                        backend.lastErrorMessage = res.error || "Validation failed";
                        backend.lastErrorTarget = "user_env.lua";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: applyStartupProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.applied) {
                        backend.statusMessage = "Startup applications saved.";
                        backend.statusType = "success";
                        backend.hasError = false;
                        fetchStartupProcess.running = true;
                    } else {
                        backend.statusMessage = res.error || "Failed to save startup applications";
                        backend.statusType = "error";
                        backend.hasError = true;
                        backend.lastErrorMessage = res.error || "Validation failed";
                        backend.lastErrorTarget = "user_startup.lua";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: deleteRuleProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.applied) {
                        backend.statusMessage = "Rule deleted.";
                        backend.statusType = "success";
                        backend.hasError = false;
                        fetchRulesProcess.running = true;
                    } else {
                        backend.statusMessage = res.error || "Failed to delete rule";
                        backend.statusType = "error";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: deleteLayerRuleProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.applied) {
                        backend.statusMessage = "Layer rule deleted.";
                        backend.statusType = "success";
                        backend.hasError = false;
                        fetchRulesProcess.running = true;
                    } else {
                        backend.statusMessage = res.error || "Failed to delete layer rule";
                        backend.statusType = "error";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: deleteKeybindProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.applied) {
                        backend.statusMessage = "Keybind deleted.";
                        backend.statusType = "success";
                        backend.hasError = false;
                        fetchKeybindsProcess.running = true;
                    } else {
                        backend.statusMessage = res.error || "Failed to delete keybind";
                        backend.statusType = "error";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: applyKeybindProcess
        stdout: StdioCollector {
            id: applyKbOut
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.applied) {
                        backend.statusMessage = "Keybinding applied successfully!";
                        backend.statusType = "success";
                        backend.hasError = false;
                        fetchKeybindsProcess.running = true;
                    } else if (res.valid === false) {
                        backend.statusMessage = "Validation failed: " + res.error;
                        backend.statusType = "error";
                        backend.hasError = true;
                        backend.lastErrorMessage = res.error;
                        backend.lastErrorTarget = "user_keybinds.lua";
                    }
                } catch (e) {}
            }
        }
        onExited: function(code) {
            backend.busy = false;
        }
    }

    Process {
        id: applyRuleProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.applied) {
                        backend.statusMessage = "Window rule applied successfully!";
                        backend.statusType = "success";
                        backend.hasError = false;
                        fetchRulesProcess.running = true;
                    } else {
                        backend.statusMessage = "Failed to apply rule: " + (res.error || "Unknown error");
                        backend.statusType = "error";
                        backend.hasError = true;
                        backend.lastErrorMessage = res.error || "Syntax or regex error";
                        backend.lastErrorTarget = "user_window_rules.lua";
                    }
                } catch (e) {}
            }
        }
        onExited: function(code) {
            backend.busy = false;
        }
    }

    Process {
        id: applyLayerRuleProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.applied) {
                        backend.statusMessage = "Layer rule applied successfully!";
                        backend.statusType = "success";
                        backend.hasError = false;
                        fetchRulesProcess.running = true;
                    } else {
                        backend.statusMessage = "Failed to apply layer rule: " + (res.error || "Unknown error");
                        backend.statusType = "error";
                        backend.hasError = true;
                        backend.lastErrorMessage = res.error || "Syntax or regex error";
                        backend.lastErrorTarget = "user_layer_rules.lua";
                    }
                } catch (e) {}
            }
        }
        onExited: function(code) {
            backend.busy = false;
        }
    }

    Process {
        id: toggleProcess
        onExited: function() {
            backend.busy = false;
            fetchTogglesProcess.running = true;
            fetchKeybindsProcess.running = true;
        }
    }

    Process {
        id: revertProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.reverted) {
                        backend.statusMessage = "Reverted successfully from backup!";
                        backend.statusType = "success";
                        backend.hasError = false;
                        backend.refreshAll();
                    } else {
                        backend.statusMessage = "Revert failed: " + (res.error || "No backup found");
                        backend.statusType = "error";
                    }
                } catch (e) {}
            }
        }
        onExited: function() {
            backend.busy = false;
        }
    }

    Process {
        id: copyErrorProcess
        command: [backend.script, "copy-error"]
        stdout: StdioCollector {
            onStreamFinished: {
                backend.statusMessage = "Error details copied to clipboard!";
                backend.statusType = "normal";
            }
        }
    }

    Process {
        id: editFileProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.edited) {
                        var fname = res.file.split('/').pop();
                        backend.statusMessage = "Opened in editor: " + fname;
                        backend.statusType = "success";
                    } else if (res.error) {
                        backend.statusMessage = "Failed to open editor: " + res.error;
                        backend.statusType = "error";
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: fetchWaybarConfigsProcess
        command: [backend.script, "list-waybar-configs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.active_config) backend.waybarActiveConfig = res.active_config;
                    if (res.configs) backend.waybarConfigs = res.configs;
                } catch (e) {}
            }
        }
    }

    Process {
        id: loadWaybarLayoutProcess
        stdout: StdioCollector {
            onStreamFinished: {
                backend.busy = false;
                try {
                    var res = JSON.parse(text);
                    if (res && !res.error) {
                        backend.waybarLayout = res;
                    } else if (res && res.error) {
                        backend.statusMessage = "Failed to load layout: " + res.error;
                        backend.statusType = "error";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: cloneWaybarProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.cloned) {
                        backend.statusMessage = "Cloned layout as: " + res.name;
                        backend.statusType = "success";
                        backend.fetchWaybarConfigs();
                        backend.loadWaybarLayout(res.name);
                    } else {
                        backend.statusMessage = "Clone failed: " + (res.error || "Unknown error");
                        backend.statusType = "error";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: saveWaybarProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.saved) {
                        backend.statusMessage = "Waybar layout applied successfully!";
                        backend.statusType = "success";
                        backend.hasError = false;
                        backend.fetchWaybarConfigs();
                        backend.loadWaybarLayout(res.name);
                    } else {
                        backend.statusMessage = "Save failed: " + (res.error || "Syntax error");
                        backend.statusType = "error";
                        backend.hasError = true;
                        backend.lastErrorMessage = res.error || "Syntax check failed";
                        backend.lastErrorTarget = res.name || "waybar config";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: renameWaybarProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.renamed) {
                        backend.statusMessage = "Renamed layout to: " + res.name;
                        backend.statusType = "success";
                        backend.fetchWaybarConfigs();
                        backend.loadWaybarLayout(res.name);
                    } else {
                        backend.statusMessage = "Rename failed: " + (res.error || "Unknown error");
                        backend.statusType = "error";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: deleteWaybarProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.deleted) {
                        backend.statusMessage = (res.was_active && res.fallback)
                            ? "Deleted " + res.name + ". Active layout is now " + res.fallback
                            : "Deleted layout: " + res.name;
                        backend.statusType = "success";
                        // The deleted layout may be the one on screen, so ask
                        // for no name: the engine resolves the `config`
                        // symlink, which it has already repaired. Asking for
                        // the deleted name is what raised "Config file not
                        // found" over a delete that had in fact worked.
                        backend.fetchWaybarConfigs();
                        backend.loadWaybarLayout("");
                    } else {
                        backend.statusMessage = "Delete failed: " + (res.error || "Unknown error");
                        backend.statusType = "error";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: validateWaybarProcess
        stdout: StdioCollector {
            onStreamFinished: {
                backend.busy = false;
                try {
                    var res = JSON.parse(text);
                    if (res.valid) {
                        backend.statusMessage = "Waybar configuration syntax check passed!";
                        backend.statusType = "success";
                    } else {
                        backend.statusMessage = "Syntax error: " + (res.error || "Invalid JSONC");
                        backend.statusType = "error";
                        backend.hasError = true;
                        backend.lastErrorMessage = res.error || "Invalid syntax";
                        backend.lastErrorTarget = "waybar config";
                    }
                } catch (e) {}
            }
        }
        onExited: function() { backend.busy = false; }
    }

    Process {
        id: findWaybarModuleProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var res = JSON.parse(text);
                    if (res.file) {
                        backend.editFile(res.file);
                    }
                } catch (e) {}
            }
        }
    }

    Component.onCompleted: {
        backend.refreshAll();
    }
}
