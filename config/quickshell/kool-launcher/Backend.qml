// Backend service for KoolDots Quickshell App Launcher (kool-launcher).
//
// Responsibilities:
//   1. Resolve current focused monitor wallpaper for the top banner preview
//   2. List & search desktop applications with Most Recently Used (MRU) on top
//   3. Simple file manager starting at $HOME with up/down directory navigation & search
//   4. Discover & run executables in $PATH without .desktop files (direct or in terminal)
//   5. List, search, and focus currently open Hyprland windows
//   6. Persist theme choice and MRU history in ~/.config/quickshell/kool-launcher-state.json

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Item {
    id: backend

    property Theme theme: null

    readonly property string homeDir: {
        var h = Quickshell.env("HOME");
        return h ? h : "/home";
    }

    readonly property string configHome: {
        var xdg = Quickshell.env("XDG_CONFIG_HOME");
        if (xdg) return xdg;
        return homeDir + "/.config";
    }

    readonly property string stateFile: configHome + "/quickshell/kool-launcher-state.json"
    readonly property string scriptsDir: configHome + "/hypr/scripts"

    // Active mode: "apps", "files", "term", "window"
    property string mode: "apps"
    property string query: ""

    // Current wallpaper path for banner preview
    property string wallpaperPath: ""
    property int wallpaperRevision: 0
    readonly property string wallpaperSource: {
        if (!wallpaperPath || wallpaperPath === "") return "";
        return "file://" + wallpaperPath;
    }

    // MRU state maps: { "<id>": { count: int, lastUsed: number } }
    property var mruApps: ({})
    property var mruCommands: ({})
    property bool stateLoaded: false

    // Desktop entries fallback list if DesktopEntries singleton is empty
    property var fallbackDesktopApps: []

    // File manager state (starts at $HOME)
    property string currentDir: homeDir
    property bool showHiddenFiles: false
    property var dirEntries: []
    property var deepFileResults: []
    readonly property bool canGoUp: currentDir !== "" && currentDir !== "/"

    // Term / Run mode state
    property bool runInTerminal: false
    property var allBinaries: []

    // Open windows state
    property var openWindows: []

    // Icon substitution table for common window classes / binaries
    property var iconSubstitutions: ({
        "code-url-handler": "visual-studio-code",
        "Code": "visual-studio-code",
        "code": "visual-studio-code",
        "vesktop": "discord",
        "WebCord": "discord",
        "discord": "discord",
        "dev.warp.Warp": "dev.warp.Warp",
        "warp-terminal": "dev.warp.Warp",
        "pavucontrol-qt": "pavucontrol",
        "org.pulseaudio.pavucontrol": "multimedia-volume-control",
        "pavucontrol": "multimedia-volume-control",
        "gnome-tweaks": "org.gnome.tweaks",
        "footclient": "foot",
        "zen": "zen-browser",
        "zen-alpha": "zen-browser",
        "google-chrome": "google-chrome",
        "Google-chrome": "google-chrome",
        "chromium-browser": "chromium",
        "Alacritty": "Alacritty",
        "kitty": "kitty",
        "kitty-dropterm": "kitty",
        "com.mitchellh.ghostty": "com.mitchellh.ghostty",
        "ghostty": "com.mitchellh.ghostty",
        "thunar": "org.xfce.thunar",
        "Thunar": "org.xfce.thunar",
        "nautilus": "org.gnome.Nautilus",
        "org.gnome.Nautilus": "org.gnome.Nautilus",
        "dolphin": "system-file-manager",
        "nemo": "folder",
        "firefox": "firefox",
        "Firefox": "firefox",
        "arandr": "video-display",
        "nwg-displays": "video-display"
    })

    function resolveIconPath(iconName, fallbackName) {
        var fb = fallbackName || "application-x-executable";
        if (!iconName || iconName === "") {
            var fbPath = Quickshell.iconPath(fb, true);
            return fbPath.length > 0 ? fbPath : Quickshell.iconPath("application-x-executable", "image-missing");
        }
        if (iconName.charAt(0) === "/") {
            return "file://" + iconName;
        }
        var mapped = iconSubstitutions[iconName] || iconName;
        var p = Quickshell.iconPath(mapped, true);
        if (p && p.length > 0 && p.indexOf("image-missing") === -1) return p;

        // Try lowercase / last segment of reverse-DNS
        var lower = mapped.toLowerCase();
        p = Quickshell.iconPath(lower, true);
        if (p && p.length > 0 && p.indexOf("image-missing") === -1) return p;

        if (mapped.indexOf(".") !== -1) {
            var tail = mapped.split(".").pop().toLowerCase();
            p = Quickshell.iconPath(tail, true);
            if (p && p.length > 0 && p.indexOf("image-missing") === -1) return p;
        }

        var kebab = lower.replace(/\s+/g, "-");
        p = Quickshell.iconPath(kebab, true);
        if (p && p.length > 0 && p.indexOf("image-missing") === -1) return p;

        var fbResolved = Quickshell.iconPath(fb, true);
        if (fbResolved && fbResolved.length > 0) return fbResolved;
        return Quickshell.iconPath("application-x-executable", "image-missing");
    }

    function guessWindowIcon(winClass) {
        if (!winClass || winClass === "") return "application-x-executable";
        if (iconSubstitutions[winClass]) return iconSubstitutions[winClass];
        try {
            var entry = DesktopEntries.heuristicLookup(winClass);
            if (entry && entry.icon && entry.icon !== "") return entry.icon;
        } catch (e) {}
        return winClass;
    }

    // ----------------------------------------------------------------- APPS --
    readonly property var rawApps: {
        var qsList = [];
        try {
            if (DesktopEntries && DesktopEntries.applications && DesktopEntries.applications.values) {
                qsList = Array.from(DesktopEntries.applications.values);
            }
        } catch (e) {
            qsList = [];
        }

        var out = [];
        var seen = {};
        if (qsList.length > 0) {
            for (var i = 0; i < qsList.length; i++) {
                var a = qsList[i];
                if (!a || !a.name || a.noDisplay) continue;
                var key = (a.id && a.id !== "") ? a.id : a.name;
                if (seen[key]) continue;
                seen[key] = true;
                var kw = "";
                try {
                    if (a.keywords && a.keywords.length > 0) kw = Array.from(a.keywords).join(" ");
                } catch (e2) {}
                out.push({
                    kind: "app",
                    id: key,
                    name: a.name,
                    subtitle: a.genericName || a.comment || "",
                    comment: a.comment || "",
                    keywords: kw,
                    icon: a.icon || "application-x-executable",
                    execString: a.execString || "",
                    runInTerminal: Boolean(a.runInTerminal),
                    desktopEntry: a
                });
            }
        } else {
            for (var j = 0; j < fallbackDesktopApps.length; j++) {
                var fa = fallbackDesktopApps[j];
                out.push({
                    kind: "app",
                    id: fa.id || fa.name,
                    name: fa.name,
                    subtitle: fa.genericName || fa.comment || "",
                    comment: fa.comment || "",
                    keywords: fa.keywords || "",
                    icon: fa.icon || "application-x-executable",
                    execString: fa.exec || "",
                    runInTerminal: Boolean(fa.terminal),
                    desktopEntry: null
                });
            }
        }
        return out;
    }

    function lookupAppMruStat(mru, item) {
        if (!mru || !item) return { count: 0, lastUsed: 0 };
        var rawId = item.id || "";
        var stem = rawId.endsWith(".desktop") ? rawId.slice(0, -8) : rawId;
        var candidates = [rawId, stem, stem ? (stem + ".desktop") : "", item.name || ""];
        var bestCount = 0;
        var bestLastUsed = 0;
        for (var i = 0; i < candidates.length; i++) {
            var key = candidates[i];
            if (!key || !mru[key]) continue;
            var st = mru[key];
            var cnt = st.count ? Number(st.count) : 0;
            var lu = st.lastUsed ? Number(st.lastUsed) : 0;
            if (cnt > 0 && lu > bestLastUsed) {
                bestLastUsed = lu;
            }
            if (cnt > bestCount) {
                bestCount = cnt;
            }
        }
        return { count: bestCount, lastUsed: bestCount > 0 ? bestLastUsed : 0 };
    }

    function compareAppNames(aName, bName) {
        var al = (aName || "").toLowerCase();
        var bl = (bName || "").toLowerCase();
        var cmp = al.localeCompare(bl);
        if (cmp !== 0) return cmp;
        return (aName || "").localeCompare(bName || "");
    }

    readonly property var filteredApps: {
        var list = rawApps;
        var mru = mruApps || {};
        var q = query.trim().toLowerCase();
        var tokens = q === "" ? [] : q.split(/\s+/);

        var scored = [];
        for (var i = 0; i < list.length; i++) {
            var item = list[i];
            var stat = lookupAppMruStat(mru, item);
            var lastUsed = stat.lastUsed;
            var count = stat.count;

            if (tokens.length === 0) {
                scored.push({
                    item: item,
                    lastUsed: lastUsed,
                    count: count,
                    score: lastUsed > 0 ? 1 : 0
                });
                continue;
            }

            var nameLower = item.name.toLowerCase();
            var idLower = (item.id || "").toLowerCase();
            var haystack = (nameLower + " " + idLower + " " + (item.subtitle || "").toLowerCase() + " " + (item.keywords || "").toLowerCase() + " " + (item.execString || "").toLowerCase());

            var allMatch = true;
            for (var t = 0; t < tokens.length; t++) {
                if (tokens[t] !== "" && haystack.indexOf(tokens[t]) === -1) {
                    allMatch = false;
                    break;
                }
            }
            if (!allMatch) continue;

            var score = 0;
            if (nameLower === q) score += 10000;
            else if (nameLower.indexOf(q) === 0) score += 5000;
            else if (nameLower.indexOf(" " + q) !== -1 || nameLower.indexOf("-" + q) !== -1) score += 2500;
            else if (nameLower.indexOf(q) !== -1) score += 1200;
            else if (idLower.indexOf(q) !== -1) score += 600;
            else score += 200;

            if (lastUsed > 0) {
                score += 450 + Math.min(350, count * 25);
            }

            scored.push({
                item: item,
                lastUsed: lastUsed,
                count: count,
                score: score
            });
        }

        scored.sort(function(a, b) {
            if (tokens.length === 0) {
                if (a.lastUsed !== b.lastUsed) return b.lastUsed - a.lastUsed;
                if (a.count !== b.count) return b.count - a.count;
                return backend.compareAppNames(a.item.name, b.item.name);
            }
            if (b.score !== a.score) return b.score - a.score;
            if (b.lastUsed !== a.lastUsed) return b.lastUsed - a.lastUsed;
            return backend.compareAppNames(a.item.name, b.item.name);
        });

        var result = [];
        for (var k = 0; k < scored.length; k++) {
            var entry = scored[k].item;
            result.push({
                kind: "app",
                id: entry.id,
                name: entry.name,
                subtitle: entry.subtitle,
                icon: entry.icon,
                execString: entry.execString,
                runInTerminal: entry.runInTerminal,
                desktopEntry: entry.desktopEntry,
                isRecent: scored[k].lastUsed > 0
            });
        }
        return result;
    }

    // ---------------------------------------------------------------- FILES --
    readonly property var filteredFiles: {
        var q = query.trim().toLowerCase();
        if (q === "") return dirEntries;

        var tokens = q.split(/\s+/);
        var out = [];
        var seenPaths = {};

        for (var i = 0; i < dirEntries.length; i++) {
            var entry = dirEntries[i];
            if (entry.isParent) continue;
            var hay = entry.name.toLowerCase();
            var match = true;
            for (var t = 0; t < tokens.length; t++) {
                if (tokens[t] !== "" && hay.indexOf(tokens[t]) === -1) {
                    match = false;
                    break;
                }
            }
            if (match) {
                seenPaths[entry.path] = true;
                out.push(entry);
            }
        }

        for (var j = 0; j < deepFileResults.length; j++) {
            var deep = deepFileResults[j];
            if (!seenPaths[deep.path]) {
                seenPaths[deep.path] = true;
                out.push(deep);
            }
        }
        return out;
    }

    // ----------------------------------------------------------------- TERM --
    readonly property var filteredCommands: {
        var q = query.trim();
        var qLower = q.toLowerCase();
        var mru = mruCommands || {};
        var out = [];
        var seen = {};

        if (q === "") {
            // Put MRU commands at the top
            var mruKeys = Object.keys(mru);
            mruKeys.sort(function(a, b) {
                var la = mru[a] && mru[a].lastUsed ? Number(mru[a].lastUsed) : 0;
                var lb = mru[b] && mru[b].lastUsed ? Number(mru[b].lastUsed) : 0;
                return lb - la;
            });

            for (var m = 0; m < mruKeys.length; m++) {
                var cmdKey = mruKeys[m];
                if (!cmdKey) continue;
                seen[cmdKey] = true;
                out.push({
                    kind: "term",
                    id: cmdKey,
                    name: cmdKey,
                    command: cmdKey,
                    subtitle: "Recent command",
                    icon: "utilities-terminal",
                    isRecent: true
                });
            }

            var limit = Math.min(allBinaries.length, 240);
            for (var i = 0; i < limit; i++) {
                var bin = allBinaries[i];
                if (seen[bin]) continue;
                seen[bin] = true;
                out.push({
                    kind: "term",
                    id: bin,
                    name: bin,
                    command: bin,
                    subtitle: "Executable in $PATH",
                    icon: iconSubstitutions[bin] || "utilities-terminal",
                    isRecent: false
                });
            }
            return out;
        }

        // Non-empty query: allow running arbitrary command with arguments
        var exactMatch = false;
        var scored = [];
        var tokens = qLower.split(/\s+/);
        var binToken = tokens[0] || "";

        for (var j = 0; j < allBinaries.length; j++) {
            var bName = allBinaries[j];
            var bLower = bName.toLowerCase();
            if (bName === q) exactMatch = true;
            if (bLower.indexOf(binToken) === -1) continue;

            var st = mru[bName] || null;
            var lu = st && st.lastUsed ? Number(st.lastUsed) : 0;
            var sc = 0;
            if (bLower === qLower) sc += 10000;
            else if (bLower.indexOf(qLower) === 0) sc += 5000;
            else if (bLower.indexOf(binToken) === 0) sc += 2500;
            else sc += 800;
            if (lu > 0) sc += 600;

            scored.push({
                name: bName,
                lastUsed: lu,
                score: sc
            });
        }

        scored.sort(function(a, b) {
            if (b.score !== a.score) return b.score - a.score;
            if (b.lastUsed !== a.lastUsed) return b.lastUsed - a.lastUsed;
            return a.name.localeCompare(b.name);
        });

        if (!exactMatch || q.indexOf(" ") !== -1) {
            out.push({
                kind: "term",
                id: q,
                name: q,
                command: q,
                subtitle: runInTerminal ? "Run command in terminal" : "Run command directly",
                icon: "utilities-terminal",
                isRecent: Boolean(mru[q])
            });
            seen[q] = true;
        }

        var maxResults = Math.min(scored.length, 200);
        for (var r = 0; r < maxResults; r++) {
            var matchName = scored[r].name;
            if (seen[matchName]) continue;
            seen[matchName] = true;
            out.push({
                kind: "term",
                id: matchName,
                name: matchName,
                command: matchName,
                subtitle: scored[r].lastUsed > 0 ? "Recent executable" : "Executable in $PATH",
                icon: iconSubstitutions[matchName] || "utilities-terminal",
                isRecent: scored[r].lastUsed > 0
            });
        }
        return out;
    }

    // -------------------------------------------------------------- WINDOWS --
    readonly property var filteredWindows: {
        var q = query.trim().toLowerCase();
        if (q === "") return openWindows;
        var tokens = q.split(/\s+/);
        var out = [];
        for (var i = 0; i < openWindows.length; i++) {
            var w = openWindows[i];
            var hay = (w.name + " " + w.subtitle + " " + w.appClass + " " + w.workspaceName).toLowerCase();
            var hit = true;
            for (var t = 0; t < tokens.length; t++) {
                if (tokens[t] !== "" && hay.indexOf(tokens[t]) === -1) {
                    hit = false;
                    break;
                }
            }
            if (hit) out.push(w);
        }
        return out;
    }

    // Active items list for the current mode
    readonly property var activeItems: {
        switch (mode) {
        case "files": return filteredFiles;
        case "term": return filteredCommands;
        case "window": return filteredWindows;
        default: return filteredApps;
        }
    }

    // -------------------------------------------------------------- ACTIONS --
    function refreshAll() {
        refreshWallpaper();
        refreshWindows();
        if (dirEntries.length === 0) refreshDirectory();
        if (allBinaries.length === 0) scanPathProcess.running = true;
        if (rawApps.length === 0) scanDesktopAppsProcess.running = true;
    }

    function refreshWallpaper() {
        wallpaperProcess.running = true;
    }

    function refreshWindows() {
        windowsProcess.running = true;
    }

    function refreshDirectory() {
        listDirProcess.command = [
            "python3", "-c",
            "import os, sys, json\n"
            + "target = os.path.expanduser(sys.argv[1])\n"
            + "show_hidden = sys.argv[2] == '1'\n"
            + "if not os.path.isdir(target):\n"
            + "    target = os.path.expanduser('~')\n"
            + "target = os.path.abspath(target)\n"
            + "parent = os.path.dirname(target) if target != '/' else ''\n"
            + "folder_icons = {\n"
            + "    'Desktop': 'user-desktop', 'Documents': 'folder-documents',\n"
            + "    'Downloads': 'folder-download', 'Music': 'folder-music',\n"
            + "    'Pictures': 'folder-pictures', 'Videos': 'folder-videos',\n"
            + "    'Public': 'folder-publicshare', 'Templates': 'folder-templates'\n"
            + "}\n"
            + "ext_icons = {\n"
            + "    '.png': 'image-x-generic', '.jpg': 'image-x-generic', '.jpeg': 'image-x-generic',\n"
            + "    '.webp': 'image-x-generic', '.gif': 'image-x-generic', '.svg': 'image-x-generic',\n"
            + "    '.mp4': 'video-x-generic', '.mkv': 'video-x-generic', '.webm': 'video-x-generic',\n"
            + "    '.mp3': 'audio-x-generic', '.flac': 'audio-x-generic', '.wav': 'audio-x-generic', '.ogg': 'audio-x-generic',\n"
            + "    '.pdf': 'application-pdf', '.zip': 'package-x-generic', '.tar': 'package-x-generic',\n"
            + "    '.gz': 'package-x-generic', '.xz': 'package-x-generic', '.7z': 'package-x-generic',\n"
            + "    '.sh': 'text-x-script', '.py': 'text-x-python', '.lua': 'text-x-script',\n"
            + "    '.qml': 'text-x-script', '.js': 'text-x-script', '.json': 'application-json',\n"
            + "    '.md': 'text-markdown', '.txt': 'text-x-generic', '.conf': 'preferences-system'\n"
            + "}\n"
            + "def fmt_size(sz):\n"
            + "    for unit in ['B', 'KB', 'MB', 'GB', 'TB']:\n"
            + "        if sz < 1024.0 or unit == 'TB':\n"
            + "            return f'{int(sz)} B' if unit == 'B' else f'{sz:.1f} {unit}'\n"
            + "        sz /= 1024.0\n"
            + "dirs, files = [], []\n"
            + "try:\n"
            + "    with os.scandir(target) as it:\n"
            + "        for e in it:\n"
            + "            if not show_hidden and e.name.startswith('.'):\n"
            + "                continue\n"
            + "            try:\n"
            + "                is_d = e.is_dir(follow_symlinks=True)\n"
            + "            except Exception:\n"
            + "                is_d = False\n"
            + "            if is_d:\n"
            + "                dirs.append({\n"
            + "                    'kind': 'file',\n"
            + "                    'name': e.name,\n"
            + "                    'path': e.path,\n"
            + "                    'isDir': True,\n"
            + "                    'isParent': False,\n"
            + "                    'subtitle': 'Folder',\n"
            + "                    'icon': folder_icons.get(e.name, 'folder')\n"
            + "                })\n"
            + "            else:\n"
            + "                try:\n"
            + "                    sz = fmt_size(e.stat(follow_symlinks=True).st_size)\n"
            + "                except Exception:\n"
            + "                    sz = 'File'\n"
            + "                _, ext = os.path.splitext(e.name.lower())\n"
            + "                files.append({\n"
            + "                    'kind': 'file',\n"
            + "                    'name': e.name,\n"
            + "                    'path': e.path,\n"
            + "                    'isDir': False,\n"
            + "                    'isParent': False,\n"
            + "                    'subtitle': sz,\n"
            + "                    'icon': ext_icons.get(ext, 'text-x-generic')\n"
            + "                })\n"
            + "except Exception:\n"
            + "    pass\n"
            + "dirs.sort(key=lambda x: x['name'].lower())\n"
            + "files.sort(key=lambda x: x['name'].lower())\n"
            + "out = []\n"
            + "if parent:\n"
            + "    out.append({\n"
            + "        'kind': 'file',\n"
            + "        'name': '.. (Up to ' + (os.path.basename(parent) or '/') + ')',\n"
            + "        'path': parent,\n"
            + "        'isDir': True,\n"
            + "        'isParent': True,\n"
            + "        'subtitle': parent,\n"
            + "        'icon': 'go-up'\n"
            + "    })\n"
            + "out.extend(dirs)\n"
            + "out.extend(files)\n"
            + "print(json.dumps({'dir': target, 'entries': out}))\n",
            backend.currentDir,
            backend.showHiddenFiles ? "1" : "0"
        ];
        listDirProcess.running = true;
    }

    function navigateUp() {
        if (!canGoUp) return;
        var idx = currentDir.lastIndexOf("/");
        var next = idx <= 0 ? "/" : currentDir.substring(0, idx);
        navigateTo(next);
    }

    function navigateHome() {
        navigateTo(homeDir);
    }

    function navigateTo(targetPath) {
        if (!targetPath || targetPath === "") return;
        currentDir = targetPath;
        deepFileResults = [];
        if (query !== "") query = "";
        refreshDirectory();
    }

    function toggleHiddenFiles() {
        showHiddenFiles = !showHiddenFiles;
        refreshDirectory();
        if (mode === "files" && query.trim().length >= 2) {
            deepSearchTimer.restart();
        }
    }

    function openExternalFileManager(dirPath) {
        var target = dirPath || currentDir || homeDir;
        actionProcess.command = [
            "bash", "-c",
            "if [ -x \"$1/LaunchFileManager.sh\" ]; then setsid -f \"$1/LaunchFileManager.sh\" \"\" \"\" \"$2\" >/dev/null 2>&1 & fi; "
            + "setsid -f xdg-open \"$2\" >/dev/null 2>&1 &",
            "_", backend.scriptsDir, target
        ];
        actionProcess.running = true;
    }

    onQueryChanged: {
        if (mode === "files") {
            if (query.trim().length >= 2) {
                deepSearchTimer.restart();
            } else {
                deepSearchTimer.stop();
                deepFileResults = [];
            }
        }
    }

    onModeChanged: {
        if (mode === "files" && dirEntries.length === 0) {
            refreshDirectory();
        } else if (mode === "window") {
            refreshWindows();
        } else if (mode === "term" && allBinaries.length === 0) {
            scanPathProcess.running = true;
        }
    }

    function recordAppUse(appId) {
        if (!appId) return;
        var rawId = String(appId).trim();
        var stem = rawId.endsWith(".desktop") ? rawId.slice(0, -8) : rawId;
        var next = Object.assign({}, mruApps);
        var prev = next[rawId] || next[stem] || next[stem + ".desktop"] || { count: 0, lastUsed: 0 };
        var updated = {
            count: (Number(prev.count) || 0) + 1,
            lastUsed: Date.now()
        };
        next[stem] = updated;
        next[stem + ".desktop"] = updated;
        if (rawId !== stem && rawId !== stem + ".desktop") {
            next[rawId] = updated;
        }
        mruApps = next;
        persistState();
    }

    function recordCommandUse(cmd) {
        if (!cmd) return;
        var next = Object.assign({}, mruCommands);
        var prev = next[cmd] || { count: 0, lastUsed: 0 };
        next[cmd] = {
            count: (Number(prev.count) || 0) + 1,
            lastUsed: Date.now()
        };
        mruCommands = next;
        persistState();
    }

    // Returns true if the launcher should close after activating the item,
    // or false if it should remain open (e.g. navigating into a directory).
    function activateItem(entry, forceTerminal) {
        if (!entry) return false;

        if (entry.kind === "app") {
            recordAppUse(entry.id || entry.name);
            var execCmd = (entry.execString || "").replace(/%[fFuUdDnNickvm]/g, "").trim();
            if (execCmd === "foot" || execCmd === "footclient") {
                actionProcess.command = [
                    "bash", "-c",
                    "term_script=\"$1/LaunchTerminal.sh\"; "
                    + "if [ -x \"$term_script\" ]; then "
                    + "  setsid -f \"$term_script\" \"$2\" >/dev/null 2>&1 & "
                    + "else "
                    + "  setsid -f bash -lc \"$2\" >/dev/null 2>&1 & "
                    + "fi",
                    "_", backend.scriptsDir, execCmd
                ];
                actionProcess.running = true;
                return true;
            }
            if (execCmd === "foot --server") {
                actionProcess.command = [
                    "bash", "-c",
                    "if [ -x \"$1/FootServer.sh\" ]; then "
                    + "  setsid -f \"$1/FootServer.sh\" start >/dev/null 2>&1 & "
                    + "else "
                    + "  setsid -f foot --server >/dev/null 2>&1 & "
                    + "fi",
                    "_", backend.scriptsDir
                ];
                actionProcess.running = true;
                return true;
            }
            if (entry.desktopEntry && typeof entry.desktopEntry.execute === "function" && !forceTerminal) {
                entry.desktopEntry.execute();
                return true;
            }
            if (execCmd !== "") {
                executeCommandString(execCmd, Boolean(entry.runInTerminal || forceTerminal));
            }
            return true;
        }

        if (entry.kind === "file") {
            if (entry.isParent) {
                navigateUp();
                return false;
            }
            if (entry.isDir) {
                navigateTo(entry.path);
                return false;
            }
            actionProcess.command = [
                "bash", "-c",
                "setsid -f xdg-open \"$1\" >/dev/null 2>&1 &",
                "_", entry.path
            ];
            actionProcess.running = true;
            return true;
        }

        if (entry.kind === "term") {
            var cmdToRun = entry.command || entry.name;
            if (!cmdToRun || cmdToRun.trim() === "") return false;
            recordCommandUse(cmdToRun.trim());
            executeCommandString(cmdToRun.trim(), Boolean(forceTerminal || runInTerminal));
            return true;
        }

        if (entry.kind === "window") {
            focusWindow(entry);
            return true;
        }

        return true;
    }

    function executeCommandString(cmdStr, inTerminal) {
        if (!cmdStr) return;
        if (inTerminal) {
            actionProcess.command = [
                "bash", "-c",
                "term_script=\"$1/LaunchTerminal.sh\"; "
                + "if [ -x \"$term_script\" ]; then "
                + "  setsid -f \"$term_script\" \"${TERMINAL:-kitty}\" \"$2\" >/dev/null 2>&1 & "
                + "elif command -v kitty >/dev/null 2>&1; then "
                + "  setsid -f kitty -e bash -lc \"$2\" >/dev/null 2>&1 & "
                + "elif command -v alacritty >/dev/null 2>&1; then "
                + "  setsid -f alacritty -e bash -lc \"$2\" >/dev/null 2>&1 & "
                + "else "
                + "  setsid -f bash -lc \"$2\" >/dev/null 2>&1 & "
                + "fi",
                "_", backend.scriptsDir, cmdStr
            ];
        } else {
            actionProcess.command = [
                "bash", "-c",
                "setsid -f bash -lc \"$1\" >/dev/null 2>&1 &",
                "_", cmdStr
            ];
        }
        actionProcess.running = true;
    }

    function focusWindow(winEntry) {
        if (!winEntry || !winEntry.address) return;
        var addr = String(winEntry.address);
        if (!addr.startsWith("0x")) addr = "0x" + addr;
        actionProcess.command = [
            "bash", "-c",
            "addr=\"$1\"; "
            + "reply=\"$(hyprctl eval \"hl.dispatch(hl.dsp.focus({ window = 'address:$addr' }))\" 2>/dev/null || true)\"; "
            + "if [ \"$reply\" != \"ok\" ]; then "
            + "  hyprctl dispatch \"hl.dsp.focus({ window = 'address:$addr' })\" >/dev/null 2>&1 "
            + "    || hyprctl dispatch focuswindow \"address:$addr\" >/dev/null 2>&1 || true; "
            + "fi; "
            + "hyprctl eval \"hl.dispatch(hl.dsp.window.alter_zorder({ mode = 'top' }))\" >/dev/null 2>&1 || true",
            "_", addr
        ];
        actionProcess.running = true;
    }

    // --------------------------------------------------- STATE PERSISTENCE --
    function loadStateText(text) {
        if (!text || text.trim() === "") return;
        var data = null;
        try {
            data = JSON.parse(text);
        } catch (e) {
            return;
        }
        if (!data) return;
        if (theme && (data.theme === "catppuccin" || data.theme === "wallust")) {
            theme.mode = data.theme;
            theme.rebuild();
        }
        if (data.mruApps && typeof data.mruApps === "object") {
            backend.mruApps = data.mruApps;
        }
        if (data.mruCommands && typeof data.mruCommands === "object") {
            backend.mruCommands = data.mruCommands;
        }
        backend.stateLoaded = true;
    }

    function persistState() {
        var payload = JSON.stringify({
            theme: theme ? theme.mode : "wallust",
            mruApps: backend.mruApps,
            mruCommands: backend.mruCommands
        });
        stateWriterProcess.command = [
            "bash", "-c",
            "mkdir -p \"$(dirname \"$2\")\" && printf '%s\\n' \"$1\" > \"$2\"",
            "_", payload, backend.stateFile
        ];
        stateWriterProcess.running = true;
    }

    Component.onCompleted: {
        loadStateProcess.running = true;
        refreshAll();
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!event || !event.name) return;
            if (event.name === "openwindow" || event.name === "closewindow" || event.name === "windowtitlev2" || event.name === "movewindowv2") {
                if (backend.mode === "window") backend.refreshWindows();
            }
        }
    }

    Timer {
        id: deepSearchTimer
        interval: 140
        repeat: false
        onTriggered: {
            var q = backend.query.trim();
            if (backend.mode !== "files" || q.length < 2) return;
            searchFilesProcess.command = [
                "python3", "-c",
                "import os, sys, json\n"
                + "root_dir = os.path.abspath(os.path.expanduser(sys.argv[1]))\n"
                + "query = sys.argv[2].lower().strip()\n"
                + "show_hidden = sys.argv[3] == '1'\n"
                + "tokens = [t for t in query.split() if t]\n"
                + "out = []\n"
                + "max_depth = 3\n"
                + "base_depth = root_dir.rstrip(os.sep).count(os.sep)\n"
                + "for dirpath, dirnames, filenames in os.walk(root_dir):\n"
                + "    depth = dirpath.rstrip(os.sep).count(os.sep) - base_depth\n"
                + "    if not show_hidden:\n"
                + "        dirnames[:] = [d for d in dirnames if not d.startswith('.')]\n"
                + "    if depth >= max_depth:\n"
                + "        dirnames[:] = []\n"
                + "    if depth >= 1:\n"
                + "        for d in dirnames:\n"
                + "            low = d.lower()\n"
                + "            if all(t in low for t in tokens):\n"
                + "                full = os.path.join(dirpath, d)\n"
                + "                rel = os.path.relpath(full, root_dir)\n"
                + "                out.append({'kind': 'file', 'name': d, 'path': full, 'isDir': True, 'isParent': False, 'subtitle': rel, 'icon': 'folder'})\n"
                + "                if len(out) >= 60: break\n"
                + "    if depth >= 1:\n"
                + "        for f in filenames:\n"
                + "            if not show_hidden and f.startswith('.'): continue\n"
                + "            low = f.lower()\n"
                + "            if all(t in low for t in tokens):\n"
                + "                full = os.path.join(dirpath, f)\n"
                + "                rel = os.path.relpath(full, root_dir)\n"
                + "                out.append({'kind': 'file', 'name': f, 'path': full, 'isDir': False, 'isParent': False, 'subtitle': rel, 'icon': 'text-x-generic'})\n"
                + "                if len(out) >= 60: break\n"
                + "    if len(out) >= 60: break\n"
                + "print(json.dumps(out))\n",
                backend.currentDir,
                q,
                backend.showHiddenFiles ? "1" : "0"
            ];
            searchFilesProcess.running = true;
        }
    }

    // ------------------------------------------------------------ PROCESSES --
    Process {
        id: loadStateProcess
        command: ["bash", "-c", "cat \"$1\" 2>/dev/null || true", "_", backend.stateFile]
        stdout: StdioCollector {
            id: loadStateStdout
            onStreamFinished: {
                var txt = loadStateStdout.text.trim();
                if (txt !== "") {
                    backend.loadStateText(txt);
                } else {
                    seedRofiMruProcess.running = true;
                }
            }
        }
    }

    Process {
        id: stateWriterProcess
    }

    Process {
        id: actionProcess
    }

    Process {
        id: wallpaperProcess
        command: [
            "bash", "-c",
            "cfg=\"${XDG_CONFIG_HOME:-$HOME/.config}\"; "
            + "if [ -x \"$cfg/hypr/scripts/RofiFocusedWallpaperLink.sh\" ]; then "
            + "  \"$cfg/hypr/scripts/RofiFocusedWallpaperLink.sh\" >/dev/null 2>&1 || true; "
            + "fi; "
            + "for p in \"$cfg/hypr/rofi/.current_wallpaper_focused\" \"$cfg/hypr/rofi/.current_wallpaper\" \"$cfg/hypr/wallpaper_effects/.wallpaper_current\"; do "
            + "  if [ -L \"$p\" ]; then r=\"$(readlink -f \"$p\" 2>/dev/null || true)\"; [ -n \"$r\" ] && [ -f \"$r\" ] && { printf '%s\\n' \"$r\"; exit 0; }; fi; "
            + "  if [ -f \"$p\" ]; then printf '%s\\n' \"$p\"; exit 0; fi; "
            + "done; "
            + "if [ -x \"$cfg/hypr/scripts/QsWallpaper.sh\" ]; then "
            + "  r=\"$(\"$cfg/hypr/scripts/QsWallpaper.sh\" current 2>/dev/null || true)\"; "
            + "  [ -n \"$r\" ] && [ -f \"$r\" ] && { printf '%s\\n' \"$r\"; exit 0; }; "
            + "fi; "
            + "exit 0"
        ]
        stdout: StdioCollector {
            id: wallpaperStdout
            onStreamFinished: {
                var path = wallpaperStdout.text.trim();
                if (path !== "") {
                    backend.wallpaperPath = path;
                    backend.wallpaperRevision = backend.wallpaperRevision + 1;
                }
            }
        }
    }

    Process {
        id: listDirProcess
        stdout: StdioCollector {
            id: listDirStdout
            onStreamFinished: {
                try {
                    var res = JSON.parse(listDirStdout.text.trim());
                    if (res && res.entries) {
                        backend.currentDir = res.dir || backend.currentDir;
                        backend.dirEntries = res.entries;
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: searchFilesProcess
        stdout: StdioCollector {
            id: searchFilesStdout
            onStreamFinished: {
                try {
                    var res = JSON.parse(searchFilesStdout.text.trim());
                    if (Array.isArray(res)) {
                        backend.deepFileResults = res;
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: scanPathProcess
        command: [
            "python3", "-c",
            "import os, json\n"
            + "seen = set()\n"
            + "bins = []\n"
            + "for d in os.environ.get('PATH', '').split(os.pathsep):\n"
            + "    if not d or not os.path.isdir(d): continue\n"
            + "    try:\n"
            + "        with os.scandir(d) as it:\n"
            + "            for e in it:\n"
            + "                if e.name in seen or e.name.startswith('.'): continue\n"
            + "                try:\n"
            + "                    if e.is_file(follow_symlinks=True) and os.access(e.path, os.X_OK):\n"
            + "                        seen.add(e.name)\n"
            + "                        bins.append(e.name)\n"
            + "                except Exception:\n"
            + "                    pass\n"
            + "    except Exception:\n"
            + "        pass\n"
            + "bins.sort(key=lambda s: s.lower())\n"
            + "print(json.dumps(bins))\n"
        ]
        stdout: StdioCollector {
            id: scanPathStdout
            onStreamFinished: {
                try {
                    var list = JSON.parse(scanPathStdout.text.trim());
                    if (Array.isArray(list)) {
                        backend.allBinaries = list;
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: windowsProcess
        command: [
            "python3", "-c",
            "import subprocess, json\n"
            + "try:\n"
            + "    raw = subprocess.check_output(['hyprctl', 'clients', '-j'], stderr=subprocess.DEVNULL, timeout=2)\n"
            + "    clients = json.loads(raw.decode('utf-8', errors='replace'))\n"
            + "except Exception:\n"
            + "    clients = []\n"
            + "out = []\n"
            + "for c in clients:\n"
            + "    if not c.get('mapped', True) or c.get('hidden', False):\n"
            + "        continue\n"
            + "    addr = c.get('address', '')\n"
            + "    cls = c.get('class') or c.get('initialClass') or ''\n"
            + "    title = c.get('title') or c.get('initialTitle') or cls or 'Window'\n"
            + "    ws = c.get('workspace') or {}\n"
            + "    ws_name = str(ws.get('name') or ws.get('id') or '')\n"
            + "    if ws_name.startswith('special:'):\n"
            + "        ws_label = 'Scratchpad'\n"
            + "    elif ws_name:\n"
            + "        ws_label = f'WS {ws_name}'\n"
            + "    else:\n"
            + "        ws_label = 'Window'\n"
            + "    sub = f'{ws_label} · {cls}' if cls else ws_label\n"
            + "    out.append({\n"
            + "        'address': addr,\n"
            + "        'name': title,\n"
            + "        'appClass': cls,\n"
            + "        'workspaceName': ws_name,\n"
            + "        'subtitle': sub,\n"
            + "        'focusHistoryID': int(c.get('focusHistoryID', 999))\n"
            + "    })\n"
            + "out.sort(key=lambda w: (w['focusHistoryID'], w['name'].lower()))\n"
            + "print(json.dumps(out))\n"
        ]
        stdout: StdioCollector {
            id: windowsStdout
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(windowsStdout.text.trim());
                    if (Array.isArray(parsed)) {
                        var formatted = [];
                        for (var i = 0; i < parsed.length; i++) {
                            var w = parsed[i];
                            formatted.push({
                                kind: "window",
                                id: w.address,
                                address: w.address,
                                name: w.name,
                                subtitle: w.subtitle,
                                appClass: w.appClass,
                                workspaceName: w.workspaceName,
                                icon: backend.guessWindowIcon(w.appClass),
                                isRecent: w.focusHistoryID === 0
                            });
                        }
                        backend.openWindows = formatted;
                    }
                } catch (e) {}
            }
        }
    }

    // Seed MRU from ~/.cache/rofi3.druncache if our mruApps map is still empty
    Process {
        id: seedRofiMruProcess
        command: [
            "python3", "-c",
            "import os, json\n"
            + "cache_file = os.path.expanduser('~/.cache/rofi3.druncache')\n"
            + "out = {}\n"
            + "if os.path.isfile(cache_file):\n"
            + "    try:\n"
            + "        with open(cache_file, 'r', encoding='utf-8', errors='ignore') as f:\n"
            + "            lines = [l.strip() for l in f if l.strip()]\n"
            + "        total = len(lines)\n"
            + "        for idx, line in enumerate(lines):\n"
            + "            parts = line.split(' ', 1)\n"
            + "            cnt = int(parts[0]) if len(parts) == 2 and parts[0].isdigit() else 1\n"
            + "            if cnt <= 0:\n"
            + "                continue\n"
            + "            desktop_id = parts[1] if len(parts) == 2 else parts[0]\n"
            + "            stem = desktop_id[:-8] if desktop_id.endswith('.desktop') else desktop_id\n"
            + "            ts = (total - idx) * 1000\n"
            + "            out[desktop_id] = {'count': cnt, 'lastUsed': ts}\n"
            + "            out[stem] = {'count': cnt, 'lastUsed': ts}\n"
            + "    except Exception:\n"
            + "        pass\n"
            + "print(json.dumps(out))\n"
        ]
        stdout: StdioCollector {
            id: seedRofiStdout
            onStreamFinished: {
                if (Object.keys(backend.mruApps).length > 0) return;
                try {
                    var seeded = JSON.parse(seedRofiStdout.text.trim());
                    if (seeded && Object.keys(seeded).length > 0) {
                        backend.mruApps = seeded;
                    }
                } catch (e) {}
            }
        }
    }

    // Fallback .desktop scanner if DesktopEntries singleton is unavailable
    Process {
        id: scanDesktopAppsProcess
        command: [
            "python3", "-c",
            "import os, glob, configparser, json\n"
            + "dirs = [\n"
            + "    os.path.expanduser('~/.local/share/applications'),\n"
            + "    os.path.expanduser('~/.local/share/flatpak/exports/share/applications'),\n"
            + "    '/var/lib/flatpak/exports/share/applications',\n"
            + "    '/usr/local/share/applications',\n"
            + "    '/usr/share/applications',\n"
            + "    '/run/current-system/sw/share/applications',\n"
            + "    os.path.expanduser('~/.nix-profile/share/applications')\n"
            + "]\n"
            + "seen = set()\n"
            + "apps = []\n"
            + "for d in dirs:\n"
            + "    if not os.path.isdir(d): continue\n"
            + "    for path in sorted(glob.glob(os.path.join(d, '*.desktop'))):\n"
            + "        fid = os.path.basename(path)\n"
            + "        if fid in seen: continue\n"
            + "        cp = configparser.ConfigParser(interpolation=None)\n"
            + "        try:\n"
            + "            cp.read(path, encoding='utf-8')\n"
            + "            if 'Desktop Entry' not in cp: continue\n"
            + "            sec = cp['Desktop Entry']\n"
            + "            if sec.get('NoDisplay', 'false').lower() == 'true': continue\n"
            + "            if sec.get('Hidden', 'false').lower() == 'true': continue\n"
            + "            if sec.get('Type', 'Application') != 'Application': continue\n"
            + "            name = sec.get('Name', '').strip()\n"
            + "            if not name: continue\n"
            + "            seen.add(fid)\n"
            + "            apps.append({\n"
            + "                'id': fid[:-8] if fid.endswith('.desktop') else fid,\n"
            + "                'name': name,\n"
            + "                'genericName': sec.get('GenericName', '').strip(),\n"
            + "                'comment': sec.get('Comment', '').strip(),\n"
            + "                'keywords': sec.get('Keywords', '').strip(),\n"
            + "                'icon': sec.get('Icon', 'application-x-executable').strip(),\n"
            + "                'exec': sec.get('Exec', '').strip(),\n"
            + "                'terminal': sec.get('Terminal', 'false').lower() == 'true'\n"
            + "            })\n"
            + "        except Exception:\n"
            + "            pass\n"
            + "print(json.dumps(apps))\n"
        ]
        stdout: StdioCollector {
            id: scanDesktopStdout
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(scanDesktopStdout.text.trim());
                    if (Array.isArray(parsed)) {
                        backend.fallbackDesktopApps = parsed;
                    }
                } catch (e) {}
            }
        }
    }
}
