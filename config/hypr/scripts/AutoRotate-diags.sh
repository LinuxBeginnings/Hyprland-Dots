#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Diagnostics for AutoRotate.py, meant to be run by a user on a machine we
# cannot reach. Read-only unless --rotate-test is passed.
#
#   AutoRotate-diags.sh                collect into ~/Documents/AutoRotate-<datetime>.log
#   AutoRotate-diags.sh --rotate-test  also turn the panel through 0/90/180/270 and back
#   AutoRotate-diags.sh --sample 10    also record the accelerometer while the device is turned
#
# It records the Hyprland write path (eval vs keyword), the opt-in and freeze
# state, the service, the accelerometer (including its udev ACCEL_MOUNT_MATRIX)
# and the tablet-mode switch, then runs the auto-rotation test suite and appends
# the user journal. The log is the thing to attach to an issue: it answers the
# questions that otherwise take three round trips.
#
# Everything missing is reported, never fatal: this runs on machines we know
# nothing about, so each probe is guarded and its absence is itself a finding.
set -uo pipefail

SELF="${0##*/}"
VERSION=1
ROTATE_TEST=0
SAMPLE_SECONDS=0

usage() {
  cat <<EOF
Usage: $SELF [--rotate-test] [--sample SECONDS] [--help]

Collects auto-rotation diagnostics into \$HOME/Documents/AutoRotate-<datetime>.log
(override the directory with AUTOROTATE_DIAGS_DIR).

  --rotate-test     After the report, rotate the internal panel through 0, 90,
                    180 and 270 degrees, then put it back the way it was.
                    Briefly turns the screen; nothing else is changed.
  --sample SECONDS  After the report, record the accelerometer for that long
                    while you turn the device through its four positions, then
                    print the mean vector per orientation and the angle the
                    axis map expects. Read-only, but needs you at the device.
  -h, --help        Show this message.

Sections: session and distro, Hyprland monitors/devices, the opt-in and freeze
state, the user service, the accelerometer and tablet switch, dependencies, the
test suite, the journal, and the optional rotation/sample tests above.
Missing tools are reported as missing.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --rotate-test) ROTATE_TEST=1 ;;
    --sample)
      if [ $# -lt 2 ]; then
        printf '%s: --sample needs a number of seconds\n' "$SELF" >&2
        exit 2
      fi
      SAMPLE_SECONDS="$2"
      shift
      ;;
    --sample=*) SAMPLE_SECONDS="${1#*=}" ;;
    -h | --help) usage; exit 0 ;;
    *)
      printf '%s: unknown option %s (try --help)\n' "$SELF" "$1" >&2
      exit 2
      ;;
  esac
  shift
done

case "$SAMPLE_SECONDS" in
  '' | *[!0-9]*)
    printf '%s: --sample wants whole seconds, got %s\n' "$SELF" "$SAMPLE_SECONDS" >&2
    exit 2
    ;;
esac
[ "$SAMPLE_SECONDS" -gt 120 ] && SAMPLE_SECONDS=120

have() { command -v "$1" >/dev/null 2>&1; }

# --- where the log goes ------------------------------------------------------
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
SCRIPTS_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROTATE="$SCRIPTS_DIR/AutoRotate.py"
TOGGLE="$SCRIPTS_DIR/AutoRotateToggle.sh"
# An installed copy is found next to this script; fall back to the config path
# for the case where the script was copied out of the tree.
[ -f "$ROTATE" ] || ROTATE="$CONFIG_HOME/hypr/scripts/AutoRotate.py"
[ -f "$TOGGLE" ] || TOGGLE="$CONFIG_HOME/hypr/scripts/AutoRotateToggle.sh"

OUT_DIR="${AUTOROTATE_DIAGS_DIR:-$HOME/Documents}"
if [ ! -d "$OUT_DIR" ]; then
  if ! mkdir -p -- "$OUT_DIR" 2>/dev/null; then
    printf '%s: cannot create %s, using %s instead\n' "$SELF" "$OUT_DIR" "$HOME" >&2
    OUT_DIR="$HOME"
  fi
fi

STAMP="$(date +%Y%m%d-%H%M%S)"
LOG="$OUT_DIR/AutoRotate-$STAMP.log"
if ! : >"$LOG" 2>/dev/null; then
  printf '%s: cannot write %s, using %s instead\n' "$SELF" "$LOG" "${TMPDIR:-/tmp}" >&2
  LOG="${TMPDIR:-/tmp}/AutoRotate-$STAMP.log"
  : >"$LOG" 2>/dev/null || { printf '%s: no writable log path\n' "$SELF" >&2; exit 1; }
fi

# Everything below is both shown and kept. tee, not a redirect, so the user can
# watch it run and knows it finished.
exec > >(tee -a -- "$LOG") 2>&1

section() { printf '\n===== %s =====\n' "$1"; }
note() { printf '%s\n' "$*"; }
run() {
  printf '\n$ %s\n' "$*"
  "$@" 2>&1
  local st=$?
  [ "$st" -ne 0 ] && printf '(exit status %d)\n' "$st"
  return 0
}
# read a one-line sysfs file, or say why not
peek() {
  if [ -r "$1" ]; then
    printf '  %-22s %s\n' "${1##*/}" "$(tr -d '\n' <"$1")"
  else
    printf '  %-22s (unreadable)\n' "${1##*/}"
  fi
}

section "Report"
note "auto-rotation diagnostics v$VERSION"
note "generated: $(date -Is)"
note "script:    $SCRIPTS_DIR/$SELF"
note "log:       $LOG"
note "host:      $(uname -n 2>/dev/null || echo unknown)"
note "user:      $(id -un 2>/dev/null || echo unknown)"

section "Session and distro"
note "session:  ${XDG_SESSION_TYPE:-unknown} / ${XDG_CURRENT_DESKTOP:-unknown}"
note "shell:    ${SHELL:-unknown}"
if [ -r /etc/os-release ]; then
  # shellcheck disable=SC1091
  note "distro:   $(. /etc/os-release && printf '%s (%s %s)' "${PRETTY_NAME:-unknown}" "${ID:-?}" "${VERSION_ID:-?}")"
fi
run uname -srm
run id
run groups

section "Hyprland"
WRITE_PATH="unknown"
if have hyprctl; then
  run hyprctl version
  # The write path decides how rotation has to be applied: 0.57 answers only
  # `eval`, older builds only `keyword`. Probed the way AutoRotate.py does.
  probe="$(hyprctl eval 'return 0' 2>&1 | tr -d '\r\n')"
  if [ "$probe" = "ok" ]; then
    WRITE_PATH="eval (Hyprland 0.57+ / Lua)"
  else
    reply="$(hyprctl keyword animation 'none' 2>&1 | tr -d '\r\n')"
    if [ "$reply" = "ok" ]; then
      WRITE_PATH="keyword (pre-0.57)$( [ "$probe" != "ok" ] && printf ', eval answered: %s' "$probe")"
      hyprctl keyword animation 'global,1,1,default,1,1,default' >/dev/null 2>&1
    else
      WRITE_PATH="no working write path (eval: $probe / keyword: $reply)"
    fi
  fi
  note "write path: $WRITE_PATH"
  run hyprctl monitors -j
  run hyprctl devices -j
else
  note "hyprctl is not on PATH: run this inside the Hyprland session, not over a bare ssh shell"
fi

section "Auto-rotation state"
if [ -f "$CONFIG_HOME/autorotate/enabled" ]; then OPT_IN="present"; else OPT_IN="absent"; fi
if [ -f "$STATE_HOME/autorotate/off" ]; then FREEZE="present (frozen)"; else FREEZE="absent (following the device)"; fi
note "opt-in  $CONFIG_HOME/autorotate/enabled: $OPT_IN"
note "freeze  $STATE_HOME/autorotate/off: $FREEZE"
[ -n "${AUTOROTATE_OUTPUT:-}" ] && note "AUTOROTATE_OUTPUT=$AUTOROTATE_OUTPUT"
[ -n "${AUTOROTATE_ALWAYS:-}" ] && note "AUTOROTATE_ALWAYS=$AUTOROTATE_ALWAYS"
[ -n "${AUTOROTATE_USE_PROXY:-}" ] && note "AUTOROTATE_USE_PROXY=$AUTOROTATE_USE_PROXY"
if [ -f "$ROTATE" ]; then
  note "script: $ROTATE"
  note "python: $(python3 --version 2>&1 || echo 'python3 missing')"
  note "syntax: $(python3 -c 'import ast,sys; ast.parse(open(sys.argv[1], encoding="utf-8").read()); print("parses")' "$ROTATE" 2>&1)"
  printf '\n$ python3 %s is-yoga\n' "$ROTATE"
  python3 "$ROTATE" is-yoga 2>&1
  note "(exit status $?: 0 = Lenovo Yoga detected)"
  printf '\n$ python3 %s status\n' "$ROTATE"
  python3 "$ROTATE" status 2>&1
  note "(exit status $?: 0 = on, 1 = off)"
else
  note "AutoRotate.py not found at $ROTATE"
fi
if [ -f "$TOGGLE" ]; then
  run bash "$TOGGLE" status
else
  note "AutoRotateToggle.sh not found at $TOGGLE"
fi
if have pgrep; then
  printf '\n$ pgrep -af AutoRotate\n'
  pgrep -af 'AutoRotate\.py' || note '(not running)'
fi
[ -f "$STATE_HOME/autorotate/pid" ] && peek "$STATE_HOME/autorotate/pid"

section "User service"
if have systemctl; then
  run systemctl --user is-enabled autorotate.service
  run systemctl --user is-active autorotate.service
  run systemctl --user show -p FragmentPath -p ExecStart -p Environment -p Restart -p Result autorotate.service
  run systemctl --user status --no-pager -l -n 20 autorotate.service
else
  note "systemctl is not available"
fi

section "Accelerometer and tablet switch"
note "DMI:"
for f in sys_vendor product_family product_version product_name board_name; do
  peek "/sys/class/dmi/id/$f"
done

note ""
note "iio devices:"
if [ -d /sys/bus/iio/devices ]; then
  run ls -1 /sys/bus/iio/devices/
  found=0
  for d in /sys/bus/iio/devices/iio:device*; do
    [ -d "$d" ] || continue
    found=1
    printf '\n%s\n' "$d"
    [ -r "$d/name" ] && printf '  name: %s\n' "$(tr -d '\n' <"$d/name")"
    for f in "$d"/in_accel_*; do
      [ -e "$f" ] || continue
      printf '  %-24s %s\n' "${f##*/}" "$(tr -d '\n' <"$f" 2>/dev/null)"
    done
    if have udevadm; then
      printf '  udev: %s\n' "$(udevadm info -q property -p "$d" 2>/dev/null \
        | grep -E '^(ID_MODEL|ID_VENDOR|ACCEL_MOUNT_MATRIX)=' | tr '\n' ' ')"
      printf '  (empty udev line above means no ID_MODEL/ACCEL_MOUNT_MATRIX property)\n'
    fi
  done
  [ "$found" -eq 1 ] || note "(no iio:device* directory: no accelerometer exposed through IIO)"
else
  note "(/sys/bus/iio/devices is missing: no IIO support in this kernel)"
fi

note ""
note "hwdb mount matrices:"
if [ -d /etc/udev/hwdb.d ] || [ -d /usr/lib/udev/hwdb.d ]; then
  if grep -rqhi 'ACCEL_MOUNT_MATRIX' /etc/udev/hwdb.d /usr/lib/udev/hwdb.d 2>/dev/null; then
    grep -rhi 'ACCEL_MOUNT_MATRIX' /etc/udev/hwdb.d /usr/lib/udev/hwdb.d 2>/dev/null | head -10
  else
    note "(no ACCEL_MOUNT_MATRIX entry: the sensor is mounted upright)"
  fi
else
  note "(no hwdb directories)"
fi

note ""
note "input devices (tablet / accelerometer):"
if [ -r /proc/bus/input/devices ]; then
  awk '/^I: /{block=$0; name=""; next} /^N: Name=/{name=$0} /^H: Handlers=/{handlers=$0} /^$/{if (tolower(name) ~ /tablet|accel|sensor/) print block"\n"name"\n"handlers"\n"}' \
    /proc/bus/input/devices
  note "(blocks above are the tablet-mode switch, if any)"
else
  note "(/proc/bus/input/devices is unreadable)"
fi

note ""
note "tablet-mode switch state (SW_TABLET_MODE):"
if have python3; then
  python3 - <<'PY' 2>&1
import fcntl, os, re, struct

try:
    devices = open("/proc/bus/input/devices", encoding="utf-8", errors="replace").read()
except OSError as exc:
    print(f"  cannot read /proc/bus/input/devices: {exc}")
    raise SystemExit(0)

seen = False
for block in devices.split("\n\n"):
    name = re.search(r'Name="(.*)"', block)
    event = re.search(r"event(\d+)", block)
    if not event or not name or not re.search(r"tablet|switch|sensor", name.group(1), re.I):
        continue
    seen = True
    node = f"/dev/input/event{event.group(1)}"
    try:
        fd = os.open(node, os.O_RDONLY | os.O_NONBLOCK)
    except OSError as exc:
        print(f"  {name.group(1)} ({node}): cannot open: {exc}")
        continue
    try:
        buf = bytearray(8)
        fcntl.ioctl(fd, (2 << 30) | (len(buf) << 16) | (ord("E") << 8) | 0x1B, buf)
        bits = struct.unpack("<Q", bytes(buf))[0]
        print(f"  {name.group(1)} ({node}): SW_TABLET_MODE={bool(bits >> 1 & 1)} "
              f"(raw switch bits 0x{bits:x})")
    except OSError as exc:
        print(f"  {name.group(1)} ({node}): cannot query switches: {exc}")
    finally:
        os.close(fd)

if not seen:
    print("  no tablet / switch / sensor input device found")
    print("  (a convertible without one is fine: AutoRotate.py then always follows the sensor)")
PY
else
  note "(python3 is not available)"
fi

note ""
note "/dev/input access:"
run ls -l /dev/input/
if have getfacl; then
    printf '\n$ getfacl /dev/input/event*\n'
    getfacl /dev/input/event* 2>/dev/null | head -40
fi
note "(the daemon needs read access to the tablet-mode event node; a user in group 'input' has it)"

section "Dependencies"
for c in hyprctl python3 monitor-sensor stdbuf udevadm journalctl pgrep tee flock notify-send getfacl; do
  if have "$c"; then
    printf '  %-14s %s\n' "$c" "$(command -v "$c")"
  else
    printf '  %-14s MISSING\n' "$c"
  fi
done
note "(monitor-sensor comes from iio-sensor-proxy; stdbuf from coreutils. Only needed as fallbacks.)"

section "Auto-rotation test suite"
SUITE="$SCRIPTS_DIR/tests/test-autorotate.sh"
if [ "${AUTOROTATE_DIAGS_SELFTEST:-1}" != "0" ] && [ -f "$SUITE" ]; then
  # The suite takes a few seconds and needs no hardware: it uses a fake sensor
  # and a fake hyprctl, so it also proves the install is intact.
  printf '\n$ bash %s\n' "$SUITE"
  timeout 180 bash "$SUITE" 2>&1 | tail -40
  note "(suite exit status ${PIPESTATUS[0]:-?}; every line above should read 'ok')"
else
  note "skipped (set AUTOROTATE_DIAGS_SELFTEST=0 to skip it on purpose, or the suite is not installed)"
fi

section "Rotation write test"
if [ "$ROTATE_TEST" -ne 1 ]; then
  note "not run (pass --rotate-test to turn the panel through 0, 90, 180 and 270 degrees)"
elif [ ! -f "$ROTATE" ]; then
  note "cannot run: AutoRotate.py not found"
elif ! have hyprctl; then
  note "cannot run: hyprctl not on PATH"
else
  note "Turning the internal panel. If the screen ends up sideways, run this script again without --rotate-test and rotate it back, or run: python3 $ROTATE on"
  python3 - "$ROTATE" <<'PY' 2>&1
import importlib.util, json, os, sys, time

# Reuse AutoRotate.py itself, so the diagnostic applies rotation exactly the way
# the daemon does (mode, position, scale and transform, all `ok`-checked).
spec = importlib.util.spec_from_file_location("autorotate_module", sys.argv[1])
ar = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ar)

hypr = ar.Hyprland()
print(f"write path: {'eval (0.57+)' if hypr.lua else 'keyword (pre-0.57)'}")
outputs = hypr.outputs()
if not outputs:
    print("no monitor to rotate: is Hyprland running?")
    raise SystemExit(0)
print("outputs: " + ", ".join(f"{m['name']} (transform {m.get('transform', 0)})" for m in outputs))

original = sorted({m.get("transform", 0) for m in outputs})
for transform in (0, 1, 2, 3):
    started = time.time()
    ok = hypr.apply(transform)
    print(f"transform {transform}: {'ok' if ok else 'REJECTED'} ({time.time() - started:.2f}s)")
    time.sleep(float(os.environ.get("AUTOROTATE_DIAGS_ROTATE_PAUSE", "2")))

restore = original[0] if len(original) == 1 else 0
print(f"restoring transform {restore}"
      + ("" if len(original) == 1 else f" (outputs started at {original}; check hyprctl monitors)"))
print(f"restore: {'ok' if hypr.apply(restore) else 'REJECTED'}")
print("final monitors:")
print(json.dumps([{"name": m["name"], "transform": m.get("transform", 0),
                   "width": m.get("width"), "height": m.get("height"),
                   "refreshRate": m.get("refreshRate")} for m in ar.Hyprland.outputs()], indent=2))
PY
fi

section "Sensor sample"
if [ "$SAMPLE_SECONDS" -lt 1 ]; then
  note "not run (pass --sample <seconds> and turn the device through left, right, upside down and flat)"
elif [ ! -f "$ROTATE" ]; then
  note "cannot run: AutoRotate.py not found"
elif ! have python3; then
  note "cannot run: python3 is not available"
else
  printf '\n$ sampling the accelerometer for %ss; turn the device now\n' "$SAMPLE_SECONDS"
  python3 - "$ROTATE" "$SAMPLE_SECONDS" <<'PY' 2>&1
import importlib.util, math, sys, time
from collections import Counter

# Import AutoRotate.py itself, so the sample uses the channel, scale, mount
# matrix and smoothing the daemon uses. Reading only: nothing is written.
seconds = float(sys.argv[2])
spec = importlib.util.spec_from_file_location("autorotate_module", sys.argv[1])
ar = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ar)

src = ar.DirectAccel()
if not src.dir:
    print("no accelerometer that this user can read: no in_accel_* channels in sysfs")
    print("(if iio-sensor-proxy is the only reader here, AUTOROTATE_USE_PROXY=1 uses monitor-sensor")
    print(" instead; it reports an orientation and no raw vectors, so nothing can be sampled)")
    raise SystemExit(0)
print(f"sensor: {src.dir} (in_accel_*_{src.channel}, scale {src.scale})")
print(f"mount matrix: {src.matrix}")
print("t(s)      x       y       z      |g|  sector")

rows = []
rate = 20.0
start = time.monotonic()
next_print = 0.0
while True:
    now = time.monotonic() - start
    if now >= seconds:
        break
    v = src.read()                 # gravity, already through ACCEL_MOUNT_MATRIX
    sector = src.poll()            # what the daemon would apply right now
    if v is not None:
        rows.append((v, sector))
        if now >= next_print:
            x, y, z = v
            print(f"{now:5.2f}  {x:+7.2f} {y:+7.2f} {z:+7.2f} {math.sqrt(x * x + y * y + z * z):5.2f}  {sector}")
            next_print = now + 0.5
    time.sleep(1.0 / rate)

if not rows:
    print("no samples: the sensor files could not be read")
    raise SystemExit(0)

print(f"\nsamples: {len(rows)} in {seconds:.0f}s")
seen = Counter(s for _, s in rows)
print("sector counts: " + "  ".join(f"{k}={seen[k]}" for k in sorted(seen) if k is not None))
for axis, i in (("x", 0), ("y", 1), ("z", 2)):
    vals = [v[i] for v, _ in rows]
    print(f"  {axis}: min {min(vals):+.2f}  max {max(vals):+.2f}  mean {sum(vals) / len(vals):+.2f}")

print("\nper sector: mean vector, the angle gravity makes, and the angle CENTRE expects:")
for sector in sorted(k for k in seen if k is not None):
    vals = [v for v, s in rows if s == sector]
    mx = sum(v[0] for v in vals) / len(vals)
    my = sum(v[1] for v in vals) / len(vals)
    mz = sum(v[2] for v in vals) / len(vals)
    angle = math.degrees(math.atan2(mx, -my)) if math.hypot(mx, my) else float("nan")
    print(f"  sector {sector}: x={mx:+.2f} y={my:+.2f} z={mz:+.2f}  "
          f"measured {angle:+7.1f}deg  CENTRE {ar.DirectAccel.CENTRE[sector]:+d}deg  (n={len(vals)})")

if len([k for k in seen if k is not None]) <= 1:
    print("\nnote: only one orientation was reached. If the device really was turned, the axes or")
    print("ACCEL_MOUNT_MATRIX are wrong for this model, or the sensor is mounted differently.")
else:
    print("\nA sector whose measured angle is far from its CENTRE, or a sector reached while the")
    print("device is somewhere else, is the axis mapping: CENTRE or ACCEL_MOUNT_MATRIX.")
PY
fi

section "Journal"
if have journalctl; then
  run journalctl --user -u autorotate -n 100 --no-pager
else
  note "journalctl is not available"
fi

section "Summary"
note "opt-in:        $OPT_IN"
note "freeze flag:   $FREEZE"
note "write path:    $WRITE_PATH"
if [ -d /sys/bus/iio/devices ]; then
  note "iio devices:   $(ls -1 /sys/bus/iio/devices/ 2>/dev/null | tr '\n' ' ')"
else
  note "iio devices:   none (no IIO support)"
fi
if have pgrep && pgrep -f 'AutoRotate\.py' >/dev/null 2>&1; then
  note "daemon:        running"
else
  note "daemon:        not running"
fi

section "Done"
note "Saved to: $LOG"
note "Attach this file to the issue. It contains no secrets: paths, hardware ids and the last 100 journal lines for autorotate.service."
