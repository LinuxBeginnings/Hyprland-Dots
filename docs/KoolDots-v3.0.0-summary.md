# 💫 KoolDots v3.0.0 Release Summary

> **A transformative major release introducing the native Quickshell GUI ecosystem, interactive Waybar layout & font editors, convertible auto-rotation, container & network management, and full Hyprland 0.57 Lua configuration.**

---

## 🌟 Overview

**KoolDots v3.0.0** is the largest feature and architectural milestone in the project's history. It completes the full transition to **Hyprland 0.57's native Lua configuration API** (`hl.config()`, `hl.get_config()`, and `hl.dsp.*`), moves away from legacy `.conf` files, and establishes a unified, responsive **Quickshell desktop applet suite** powered by dynamic live Wallust theming.

```
  ╦╔═┌─┐┌─┐╦    ╔╦╗┌─┐┌┬┐┌─┐
  ╠╩╗│ ││ │║     ║║│ │ │ └─┐  v3.0.0 (2026)
  ╩ ╩└─┘└─┘╩═╝  ═╩╝└─┘ ┴ └─┘  Hyprland 0.57+ Lua Ecosystem
```

---

## 🚀 Key Highlights & Functional Updates

### 🎛️ KoolDots Control Center
* **Native Quickshell GUI Application** (`SUPER + SHIFT + E` / `KoolControlCenter.sh`): A centralized, multi-tab settings suite replacing the classic Rofi menu with instant pre-flight syntax checks (`luac`), duplicate keybind collision detection, and automated backup/revert history.
* **Unified Dashboard**: Fast management shortcuts for Keybinds, Window & Layer Rules, System Settings, Quick Toggles, Startup Applications, Display Layouts, and Screen Lock Theming.
* **Environmental Variable Editor**: Inspect, add, comment out, and manage live `hl.env()` variables across `user_env.lua` and `system_env.lua`.

### 📊 Waybar Visual Layout Arranger & Editor
* **3-Column Visual Arranger**: Real-time interactive module reordering (`modules-left`, `modules-center`, `modules-right`) with drag-and-drop support, directional shifts (`←`/`→`), and in-editor module inspection (`$EDITOR`).
* **Automated Cloned Presets**: Safe editing workflow that protects system defaults by cloning to `[Custom-#]-<name>`, keeping user configurations grouped at the top of the menu.
* **Layout Management**: Inline renaming and non-destructive deletion with automatic symlink preservation.

### 🔤 Waybar Global Font & Scaling Modifier
* **Interactive Live-Preview Applet** (`WaybarFont.sh`): Dynamic font family selector and real-time font size scaler adjusting typography and bar dimensions across all Waybar themes simultaneously.

### 📱 Convertible Screen Auto-Rotation
* **2-in-1 Tablet & Convertible Automation**: Automatic screen, touchscreen, and stylus orientation tracking via `iio-sensor-proxy` / raw accelerometer sysfs drivers.
* **Hardware Controls**: Dedicated Waybar toggle button, quick shortcut (`SUPER + ALT + T`), and bundled diagnostic logging tool (`AutoRotate-diags.sh`).

### 🌐 Quickshell Network & Bluetooth Panel
* **Unified Status & Connection Applet**: Drop-down panel featuring dedicated tabs for:
  - 󰌘 **Ethernet**: Multi-NIC alias and IP overview with unmanaged interface fallback.
  - 󰤨 **Wi-Fi**: Live signal strength graphs, network scanning, and password authentication.
  - 󰂯 **Bluetooth**: Device list with battery indicators, connect/disconnect, and **dedicated Un-pair (`󰌹`) and Remove (`󰆴`) actions** to resolve pairing key desyncs after dual-booting with Windows.
  - 󰖂 **Tailscale**: Peer status explorer, exit node switcher, SSH terminal launcher, and configuration import/export.
  - 󰏗 **Docker & Podman**: Container lifecycle management (Start, Stop, Restart, live logs stream via `$EDITOR`/`lnav`, and interactive shell).

### 🧮 Quickshell Calculator Applet
* **Multi-Engine Desktop Calculator** (`SUPER + ALT + C` / `QsCalculator.sh`): Built from a custom tokenizer and recursive-descent parser (no `eval`) featuring:
  - **Standard & Scientific**: Trigonometry, logarithms, powers, roots, and factorials with `DEG`/`RAD` switching.
  - **Programmer Mode**: Instant HEX, DEC, OCT, and BIN readouts with bitwise operations (`AND`, `OR`, `XOR`, `NOT`, bit shifts).
  - **Unit Converter**: Length, mass, speed, temperature, volume, area, and digital storage conversions.
  - **Theme Slider**: Seamlessly toggle between System Wallust (wallpaper-adaptive) and Catppuccin Mocha dark palettes.

### 🖼️ Quickshell Wallpaper Carousel & Multi-Target Selector
* **Frameless Portrait Deck** (`SUPER + W` / `QsWallpaper.sh`): Centered carousel of portrait cards with real-time text filtering, fullscreen preview (`Ctrl + P`), and trash bin management (`Ctrl + D`).
* **Multi-Target Screen Theming**: Direct shortcuts and dedicated target modes for:
  - **SDDM Login Screen** (`Ctrl + S` / `select-sddm`): Set display manager background.
  - **Hyprlock Screen** (`Ctrl + H` / `select-hyprlock`): Set lockscreen background.
  - **Wlogout Power Menu** (`Ctrl + W` / `select-wlogout`): Set power menu wallpaper.

### 󰐥 Quickshell Wlogout Theme Presets Applet
* **Visual Theme Selector** (`SUPER + CTRL + W` / `QsWlogoutTheme.sh`): Native Quickshell menu presenting rich preset cards (`Default`, `Sekiro`, `Silvia`, `Kurenai`, `Fuji`, `Hadi493`, and `BlueBerries`) with instant preview (`Ctrl + P`), configuration backups (`Ctrl + B`), and full keyboard navigation, while preserving `RofiWlogoutTheme.sh --rofi` as a reliable fallback.

### 🌦️ Quickshell Weather Applet
* **Location-Aware Weather Widget**: Multi-city forecast deck backed by Open-Meteo and Nominatim geocoding, matching Waybar's `custom/qs-weather` module across all styles.

### ⌨️ Quickshell Keybinds Viewer & Layout Tracker
* **Visual Keycap Overlay** (`SUPER + SHIFT + K`): Searchable visual overlay listing every active Hyprland chord and dispatcher directly from `keybind_index.lua`.
* **Per-Window Keyboard Layout Tracker** (`Tak0-Layout-Tracker.py`): Background daemon that remembers and restores keyboard layouts per application based on window focus events.

### ⚙️ Hyprland 0.57 Lua Architecture
* **Full Lua Compositor Core**: Configures exclusively via `hl.config()` and `hl.dsp.*` loaded from `hyprland.lua`.
* **Blur Variants**: Dedicated shortcut (`SUPER + ALT + SHIFT + O`) cycling through 11 blur algorithms (`kawase`, `frost`, `ripple`, `drops`, `water`, `fluid_jar`, `prism`, etc.).
* **Window Wobble**: Live window physics toggle (`SUPER + SHIFT + X`) with adjustable spring mesh, stiffness, and damping.

### 🎨 Expanded Theming & Media Optimization
* **Butterpal Integration**: High-fidelity palette extraction engine alongside Wallust.
* **Btop Theming**: Automated wallpaper palette generation for `btop` system monitor.
* **Fullscreen Blanking Fix**: Opt-in toggle script (`Toggle-FullScreen-delay.sh`) and patch eliminating multi-second compositor blanking delays when toggling fullscreen video.
* **Repository Target Isolation**: `copy.sh` now applies all hardware and user customizations strictly to `${XDG_CONFIG_HOME:-$HOME/.config}/hypr/`, leaving the Git checkout 100% clean.

---

## 🛠️ Bug Fixes Summary

Over **72 targeted bug fixes** landed in v3.0.0, addressing critical areas across the ecosystem:

* 📊 **Waybar**: Fixed bar truncation, duplicate instances on laptop login bursts, stale Wallust CSS imports, module column migration in the editor, and non-blocking lifecycle management in `WaybarStartup.sh`.
* 🌐 **Network & Bluetooth**: Fixed unmanaged NIC filtering, container log viewer z-ordering, missing `nmcli` fallbacks, and Bluetooth re-pairing failures via BlueZ key purging.
* 📋 **Clipboard & Screenshots**: Resolved image copy regressions in `ClipboardWatcher.sh`, added explicit `image/png` types, and fixed `ALT + DEL` history wipe for rofi `libxkbcommon` 1.8.
* 🖥️ **Displays & Monitors**: Fixed `nwg-displays` v0.5.0+ VRR import issues, high-refresh-rate mode resets on HDMI, and display profile newer-file detection in `MonitorWatcher.sh`.
* ❄️ **NixOS & Distros**: Eliminated hardcoded `/bin/true` and `/usr/bin` paths in test suites, repaired `copy.sh` on read-only Home Manager profiles, and resolved distribution logo matching in `fastfetch` and Control Center.

---

## 📈 Git Activity Summary (November – December 2026)

| Metric | Total / Aggregate |
| :--- | :--- |
| **Total Commits** | **141** |
| **Unique Files Changed** | **406 files** |
| **Net Lines Changed** | **+49,770 / -4,703** (+45,067 net) |
| **Aggregate Commit Touchpoints** | **970 file modifications** |
| **Aggregate Line Churn** | **46,522 insertions (+) / 8,696 deletions (-)** |

### 📅 Monthly Breakdown

#### 🍂 November 2026
* **Commits**: `96`
* **File Touch Points**: `640`
* **Insertions**: `30,978`
* **Deletions**: `3,996`
* **Primary Focus**: Control Center architecture, Quickshell network, weather, and wallpaper applets, Waybar font scaler engine, and per-window layout tracker.

#### ❄️ December 2026 (to date)
* **Commits**: `45`
* **File Touch Points**: `330`
* **Insertions**: `15,544`
* **Deletions**: `4,700`
* **Primary Focus**: Convertible screen auto-rotation, Waybar visual module arranger, Quickshell calculator applet, Quickshell Wlogout theme applet, SDDM/Hyprlock carousel integration, Bluetooth unpair/remove diagnostics, and installer repository cleanliness.

---

## 📚 Documentation & Reference

* **Control Center Architecture Guide**: [`docs/KoolDots-Control-Center.md`](KoolDots-Control-Center.md)
* **English User Guide**: [`docs/KoolDots-UserGuide.md`](KoolDots-UserGuide.md)
* **Spanish User Guide**: [`docs/KoolDots-UserGuide.es.md`](KoolDots-UserGuide.es.md)
* **Default Keybindings Catalog**: [`docs/Keybinds.md`](Keybinds.md)
* **Complete Technical Changelog**: [`docs/Detailed.Changelog.md`](Detailed.Changelog.md)
