#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   Exercises the drag arithmetic behind the Control Center's Waybar module
#   rows.
#
#   The pointer gesture itself needs a real pointer, so what is pinned here is
#   the part that turns drag travel into a drop index: the clamping at either
#   end of a column, the rounding at the halfway mark, and the signal a
#   completed drag emits. `ModuleRow.qml` keeps that arithmetic in `applyDrag`,
#   `beginDrag` and `endDrag` precisely so it can be driven without a pointer.
#
#   The driver is a throwaway Quickshell shell that imports the component from
#   this checkout and reports one line per probe.

set -uo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"

# Relative on purpose: this resolves both in a checkout (config/hypr/scripts/
# tests -> config/quickshell/control-center) and in an installed copy
# (~/.config/hypr/scripts/tests -> ~/.config/quickshell/control-center).
CONTROL_CENTER="$(cd -- "$HERE/../../../quickshell/control-center" 2>/dev/null && pwd || true)"

if ! command -v qs >/dev/null 2>&1; then
  printf 'test-waybar-drag-reorder: 0 run, 0 failed (qs not installed, skipped)\n'
  exit 0
fi
if [ -z "$CONTROL_CENTER" ] || [ ! -d "$CONTROL_CENTER" ]; then
  printf 'test-waybar-drag-reorder: 0 run, 0 failed (control-center not found, skipped)\n'
  exit 0
fi

WORK="$(mktemp -d)"; trap 'rm -rf -- "$WORK"' EXIT
# An absolute import URL is rejected by the QML engine, so the tree is copied
# next to the driver and imported by relative path.
cp -r "$CONTROL_CENTER" "$WORK/cc"

REPORT="$WORK/report.txt"

cat >"$WORK/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Io
import "cc/components" as CC

ShellRoot {
    id: root

    property string report: ""
    property string lastSignal: "none"
    property int step: 0

    QtObject {
        id: fakeTheme
        property color accent: "#cba6f7"
        property color muted: "#888888"
        property color text: "#ffffff"
        property color surface: "#1c1c20"
        property color surfaceAlt: "#222228"
        property color hover: "#2a2a32"
        property color border: "#303036"
        property color bad: "#f38ba8"
        property color info: "#89b4fa"
        property string fontFamily: "sans-serif"
        property string iconFont: "sans-serif"
    }

    // Row 1 of 5, so there is room to drag in both directions.
    CC.ModuleRow {
        id: row
        modelData: "clock"
        index: 1
        total: 5
        theme: fakeTheme
        columnId: "left"
        onReorderRequested: function(from, to) { root.lastSignal = from + "->" + to; }
    }

    Process {
        id: logger
    }

    function probe(travel) {
        root.report += "apply " + travel
                     + " target=" + row.targetIndex
                     + " offset=" + row.dragOffset + "\n";
    }

    function advance() {
        var s = root.step++;

        if (s === 0) {
            row.applyDrag(0);
            root.probe(0);
        } else if (s === 1) {
            row.applyDrag(44);
            root.probe(44);
        } else if (s === 2) {
            row.applyDrag(200);
            root.probe(200);
        } else if (s === 3) {
            row.applyDrag(-200);
            root.probe(-200);
        } else if (s === 4) {
            row.applyDrag(22);
            root.probe(22);
        } else if (s === 5) {
            row.applyDrag(-22);
            root.probe(-22);
        } else if (s === 6) {
            row.beginDrag();
            row.applyDrag(90);
            row.endDrag();
            root.report += "drag 90 signal=" + root.lastSignal
                         + " dragging=" + row.dragging + "\n";
        } else if (s === 7) {
            root.lastSignal = "none";
            row.beginDrag();
            row.applyDrag(44);
            row.applyDrag(0);
            row.endDrag();
            root.report += "drag back signal=" + root.lastSignal + "\n";
        } else if (s === 8) {
            root.lastSignal = "none";
            row.endDrag();
            root.report += "end without begin signal=" + root.lastSignal + "\n";
        } else if (s === 9) {
            logger.command = ["sh", "-c",
                "printf '%s' '" + root.report + "' > "
                + Quickshell.env("KOOLDOTS_DRAG_REPORT")];
            logger.running = true;
        } else if (s === 10) {
            Qt.quit();
        }
    }

    Timer {
        running: true
        interval: 150
        repeat: true
        onTriggered: root.advance()
    }
}
QML

KOOLDOTS_DRAG_REPORT="$REPORT" timeout 30 qs -p "$WORK" >"$WORK/qs.log" 2>&1 || true
LOG_HINT="no report from the driver; qs log: $(tail -n 3 "$WORK/qs.log" 2>/dev/null | tr '\n' ' ')"

# --- the driver itself --------------------------------------------------------
it "the drag driver runs and reports its probes"
assert_contains "$REPORT" 'apply 0 target=1 offset=0' "$LOG_HINT" && pass_msg

# --- clamping -----------------------------------------------------------------
it "clamps a drag at the bottom of the column"
# index 1 of 5: the last slot is (4 - 1) * 44 = 132 pixels away.
assert_contains "$REPORT" 'apply 200 target=4 offset=132' \
  "downward travel past the end was not clamped" && pass_msg

it "clamps a drag at the top of the column"
# index 1: the first slot is 1 * 44 = 44 pixels away.
assert_contains "$REPORT" 'apply -200 target=0 offset=-44' \
  "upward travel past the start was not clamped" && pass_msg

# --- rounding -----------------------------------------------------------------
it "rounds a drag to the nearest row"
assert_contains "$REPORT" 'apply 44 target=2 offset=44' "one row down did not land one slot down"
assert_contains "$REPORT" 'apply 22 target=2 offset=22' "half a row down did not round to one slot"
assert_contains "$REPORT" 'apply -22 target=1 offset=-22' "half a row up did not round back" && pass_msg

# --- the drop -----------------------------------------------------------------
it "emits the drop index when a drag ends"
# 90 pixels is two rows, so the row leaves slot 1 for slot 3.
assert_contains "$REPORT" 'drag 90 signal=1->3 dragging=false' \
  "a completed drag did not emit its drop index" && pass_msg

it "emits nothing when a drag ends where it started"
assert_contains "$REPORT" 'drag back signal=none' \
  "a drag that returned to its slot should be a no-op" && pass_msg

it "emits nothing when no drag was started"
assert_contains "$REPORT" 'end without begin signal=none' \
  "endDrag without beginDrag should be a no-op" && pass_msg

# --- cleanup ------------------------------------------------------------------
it "leaves no driver process behind"
if pgrep -f "$WORK" >/dev/null 2>&1; then
  fail "a process from this run is still running: $(pgrep -af "$WORK" | tr '\n' ';')"
else
  pass_msg
fi

summary "test-waybar-drag-reorder"
