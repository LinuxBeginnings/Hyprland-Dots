#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# This script starts the first available Polkit agent from a list of possible locations
# Avoid duplicate agents (common with UWSM/session autostart)
if pgrep -u "$UID" -f 'xfce-polkit|polkit-gnome-authentication-agent-1|polkit-kde-authentication-agent-1|polkit-mate-authentication-agent-1|mate-polkit|hyprpolkitagent' >/dev/null 2>&1; then
  echo "Polkit agent already running. Skipping start."
  exit 0
fi

# On NixOS, delegate to Polkit-NixOS.sh which locates agents in the /nix/store
if grep -qi '^ID=nixos' /etc/os-release 2>/dev/null; then
  if [ -x "$(dirname "$0")/Polkit-NixOS.sh" ]; then
    exec "$(dirname "$0")/Polkit-NixOS.sh"
  fi
fi

# If hyprpolkitagent is managed as a user service, defer to systemd.
# This avoids race conditions where both this script and systemd start an
# agent at the same time, which can trigger "authentication agent already exists"
# DBus registration errors on first login.
if command -v systemctl >/dev/null 2>&1; then
  if systemctl --user list-unit-files 2>/dev/null | grep -q '^hyprpolkitagent\.service'; then
    systemctl --user start hyprpolkitagent.service >/dev/null 2>&1 || true
    exit 0
  fi
fi

# Ensure Qt apps default to Wayland in a Wayland session
if [ -n "${WAYLAND_DISPLAY:-}" ] && [ -z "${QT_QPA_PLATFORM:-}" ]; then
  export QT_QPA_PLATFORM=wayland
fi

# Avoid KDE polkit agent crashing if the Kvantum style plugin is missing
if [ -z "${QT_QUICK_CONTROLS_STYLE:-}" ]; then
  export QT_QUICK_CONTROLS_STYLE=Basic
fi

# Check if kvantum is specified globally but the style plugin is missing
if [[ "${QT_STYLE_OVERRIDE:-}" == "kvantum" ]] || [[ "${QT_STYLE_OVERRIDE:-}" == "kvantum-dark" ]]; then
  # Check common Qt5/Qt6 style plugin directories for libkvantum.so
  has_kvantum=0
  for d in \
    /usr/lib/qt6/plugins/styles \
    /usr/lib64/qt6/plugins/styles \
    /usr/lib/*-linux-gnu/qt6/plugins/styles \
    /usr/lib/qt5/plugins/styles \
    /usr/lib64/qt5/plugins/styles \
    /usr/lib/*-linux-gnu/qt5/plugins/styles \
    /usr/lib/qt/plugins/styles \
    /usr/lib64/qt/plugins/styles \
    /usr/share/qt6/plugins/styles \
    /usr/share/qt5/plugins/styles; do
    if [ -f "$d/libkvantum.so" ]; then
      has_kvantum=1
      break
    fi
  done
  if [ "$has_kvantum" -eq 0 ]; then
    echo "Kvantum style plugin not found. Overriding QT_STYLE_OVERRIDE for Polkit to prevent crash."
    export QT_STYLE_OVERRIDE=Fusion
  fi
fi

# List of potential Polkit agent file paths (preferred order)
polkit=(
  "/usr/libexec/hyprpolkitagent"
  "/usr/lib/hyprpolkitagent"
  "/usr/lib/hyprpolkitagent/hyprpolkitagent"
  "/usr/bin/xfce-polkit"
  "/usr/lib/xfce4/polkit-agent/xfce-polkit"
  "/usr/libexec/xfce-polkit"
  "/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1"
  "/usr/lib/polkit-gnome-authentication-agent-1"
  "/usr/libexec/polkit-gnome-authentication-agent-1"
  "/usr/libexec/polkit-mate-authentication-agent-1"
  "/usr/lib/polkit-mate/polkit-mate-authentication-agent-1"
  "/usr/bin/polkit-mate-authentication-agent-1"
  "/usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1"
  "/usr/lib/polkit-kde-authentication-agent-1"
  "/usr/libexec/polkit-kde-authentication-agent-1"
)

executed=false

# Loop through the list of paths
for file in "${polkit[@]}"; do
  if [ -e "$file" ] && [ ! -d "$file" ]; then
    echo "Found: $file — executing..."
    exec "$file"
    executed=true
    break
  fi
done

# Fallback message if nothing executed
if [ "$executed" == false ]; then
  echo "No valid Polkit agent found. Please install one."
fi
