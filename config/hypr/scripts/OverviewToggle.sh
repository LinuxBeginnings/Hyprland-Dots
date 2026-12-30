#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Overview toggle wrapper - starts and controls the Quickshell overview

set -euo pipefail

QS_OVERVIEW_DIR="${XDG_CONFIG_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}}/quickshell/overview"
QS_TEXTINPUT_LOG_RULE="qt.qpa.wayland.textinput.warning=false"

# Start and control Quickshell when installed and configured
if command -v qs >/dev/null 2>&1 && [ -d "$QS_OVERVIEW_DIR" ]; then
  # Try Quickshell via IPC (works if QS is running and listening)
  if pgrep -x qs >/dev/null 2>&1; then
    if qs ipc -c overview call overview toggle >/dev/null 2>&1; then
      exit 0
    fi
  fi

  # If QS isn't running, try starting it and retry once
  qs --log-rules "$QS_TEXTINPUT_LOG_RULE" -c overview >/dev/null 2>&1 &
  sleep 0.6
  if qs ipc -c overview call overview toggle >/dev/null 2>&1; then
    exit 0
  fi
fi

# If we get here, Quickshell overview is not available
notify-send "Overview" "Quickshell overview is not available" -u low 2>/dev/null || true
exit 1
