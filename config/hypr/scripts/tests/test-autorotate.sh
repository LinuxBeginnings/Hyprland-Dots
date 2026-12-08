#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   Tests for AutoRotate.py and its optional service. A fake accelerometer (a sysfs-like
#   directory) and a fake hyprctl stand in for the hardware and the session, so nothing here
#   rotates a real screen: the screen follows the sensor, small tilts and a face-up device are
#   ignored, a frozen screen catches up when rotation resumes, the daemon needs the opt-in, and
#   copy.sh's prompt enables it on a Lenovo Yoga and asks (default No) everywhere else.
# No `set -e`: the assertion helpers return non-zero on failure.
set -uo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"
ROT="$HERE/../AutoRotate.py"
UNIT="$HERE/../../../systemd/user/autorotate.service"
WORK="$(mktemp -d)"; trap 'rm -rf -- "$WORK"' EXIT

if ! command -v python3 >/dev/null 2>&1; then
  printf 'python3 not found, skipping\n'
  summary "test-autorotate"
  exit 0
fi

# --- fakes -------------------------------------------------------------------------------------
mkdir -p "$WORK/bin" "$WORK/state" "$WORK/config/autorotate" "$WORK/iio/dev0" "$WORK/dmi"
touch "$WORK/config/autorotate/enabled"
for a in x y z; do echo 0 >"$WORK/iio/dev0/in_accel_${a}_raw"; done; echo 1 >"$WORK/iio/dev0/in_accel_scale"
# Hyprland with a Lua config: `keyword` is "unknown request"; the monitor remembers the transform it was given
cat >"$WORK/bin/hyprctl" <<SH
#!/bin/sh
case "\$1" in
  keyword) echo "unknown request";;
  monitors) echo "[{\\"name\\":\\"eDP-1\\",\\"width\\":1920,\\"height\\":1080,\\"refreshRate\\":60.001,\\"scale\\":1,\\"x\\":0,\\"y\\":0,\\"transform\\":\$(cat $WORK/tf 2>/dev/null || echo 0),\\"availableModes\\":[\\"1920x1080@60.00Hz\\"]}]";;
  devices) echo '{"touch":[{"name":"finger"}],"tablets":[{"name":"pen"},{"name":"pen-pad"}]}';;
  eval) echo "\$2" >> $WORK/calls; case "\$2" in *hl.monitor*) echo "\$2" | grep -o "transform=[0-9]" | cut -d= -f2 > $WORK/tf;; esac; echo ok;;
esac
SH
chmod +x "$WORK/bin/hyprctl"
pose() { printf '%s' "$1" >"$WORK/iio/dev0/in_accel_x_raw"; printf '%s' "$2" >"$WORK/iio/dev0/in_accel_y_raw"; printf '%s' "$3" >"$WORK/iio/dev0/in_accel_z_raw"; }
rot() {   # the daemon against the fakes, for $TMO seconds
  XDG_CONFIG_HOME="$WORK/config" XDG_STATE_HOME="$WORK/state" HYPRLAND_INSTANCE_SIGNATURE=test AUTOROTATE_ALWAYS=1 \
    AUTOROTATE_IIO_GLOB="$WORK/iio/dev*" PATH="$WORK/bin:$PATH" timeout "${TMO:-6}" python3 -I "$ROT" "$@"
}
transforms() { grep -o 'hl.monitor.*transform=[0-9]' "$WORK/calls" 2>/dev/null | grep -o '[0-9]$' | tr -d '\n'; }
reset() { rm -f "$WORK/calls" "$WORK/tf" "$WORK/state/autorotate/off"; pose 0 -9 -2; }

# --- orientation ---------------------------------------------------------------------------------
it "screen follows the sensor: left, (small tilt and face-up ignored), right, flipped, normal"
reset
( sleep 0.7; pose 9 -1 -2; sleep 0.7; pose 7 -6 -2; sleep 0.7; pose 0 0 -10; sleep 0.7; pose -9 1 -2; sleep 0.7; pose 0 9 -2; sleep 0.7; pose 0 -9 -2; sleep 0.7 ) &
TMO=6 rot; wait
[[ "$(transforms)" == 1320 ]] && pass_msg || fail "transforms were '$(transforms)', expected 1320"

it "touch and pen turn with the screen, the pen pad does not"
assert_contains "$WORK/calls" 'hl.device({name="finger", transform=1})' \
  && assert_contains "$WORK/calls" 'hl.device({name="pen", transform=3})' \
  && assert_not_contains "$WORK/calls" 'pen-pad' && pass_msg

it "rotating from a rotated state never asks for a bogus mode"
assert_not_contains "$WORK/calls" '1080x1920' && assert_contains "$WORK/calls" 'mode="1920x1080@60.001"' && pass_msg

it "rotation switched off, the device turned, switched on again: it catches up"
reset
( sleep 0.7; pose 9 -1 -2; sleep 1.2; mkdir -p "$WORK/state/autorotate"; touch "$WORK/state/autorotate/off"; sleep 0.5; pose -9 1 -2; sleep 1.5; rm -f "$WORK/state/autorotate/off"; sleep 1.5 ) &
TMO=6 rot; wait
[[ "$(transforms)" == 13 ]] && pass_msg || fail "transforms were '$(transforms)', expected 13 (left, then right after switching on)"

# --- opt-in and Yoga detection -----------------------------------------------------------------------
it "without the opt-in the daemon does nothing"
reset; rm -f "$WORK/config/autorotate/enabled"
TMO=3 rot
[[ ! -e "$WORK/calls" ]] && pass_msg || fail "rotated without ~/.config/autorotate/enabled"
touch "$WORK/config/autorotate/enabled"

dmi() { printf '%s' "$1" >"$WORK/dmi/sys_vendor"; printf '%s' "$2" >"$WORK/dmi/product_family"; : >"$WORK/dmi/product_name"; : >"$WORK/dmi/product_version"; }
yoga() { AUTOROTATE_DMI_DIR="$WORK/dmi" XDG_CONFIG_HOME="$WORK/config" python3 -I "$ROT" is-yoga; }
it "is-yoga: Lenovo Yoga and ThinkPad X1 Yoga yes, ThinkPad T14 and other vendors no"
dmi LENOVO "Yoga 9 15IMH5";          y1=$?; yoga && y1=ok
dmi LENOVO "ThinkPad X1 Yoga Gen 6"; yoga && y2=ok
dmi LENOVO "ThinkPad T14";           yoga && n1=wrong
dmi HP "Yoga-like";                  yoga && n2=wrong
[[ ${y1:-} == ok && ${y2:-} == ok && -z ${n1:-} && -z ${n2:-} ]] && pass_msg || fail "detection wrong: y1=${y1:-} y2=${y2:-} n1=${n1:-} n2=${n2:-}"

# --- the service and copy.sh's prompt ------------------------------------------------------------
it "service unit points at a script that ships"
assert_contains "$UNIT" 'ExecStart=/usr/bin/env python3 %E/hypr/scripts/AutoRotate.py' && [[ -f "$ROT" ]] && pass_msg || fail "unit and script do not match"

mkdir -p "$WORK/cfg/systemd/user" "$WORK/cfg/hypr/scripts"
printf '#!/usr/bin/env bash\necho "$*" >> "%s/svc"\n' "$WORK" >"$WORK/bin/systemctl"; chmod +x "$WORK/bin/systemctl"
cp "$UNIT" "$WORK/cfg/systemd/user/"; cp "$ROT" "$WORK/cfg/hypr/scripts/"
# shellcheck source=../../../../scripts/lib_prompts.sh
source "$HERE/../../../../scripts/lib_prompts.sh"
ask() { : >"$WORK/svc"; rm -rf "$WORK/cfg/autorotate"; PATH="$WORK/bin:$PATH" XDG_CONFIG_HOME="$WORK/cfg" AUTOROTATE_DMI_DIR="$WORK/dmi" "$@" 2>/dev/null; }
enabled() { grep -q 'enable --now autorotate.service' "$WORK/svc" && [[ -e "$WORK/cfg/autorotate/enabled" ]]; }

it "prompt: a Lenovo Yoga is enabled without asking"
dmi LENOVO "Yoga 9 15IMH5"; AUTOROTATE="" EXPRESS_MODE=0 RUN_MODE="" ask prompt_autorotate "$WORK/log" </dev/null
enabled && pass_msg || fail "not enabled on a Yoga"

it "prompt: any other computer defaults to No (Enter, no terminal, n)"
dmi LENOVO "ThinkPad T14"
AUTOROTATE="" EXPRESS_MODE=0 RUN_MODE="" ask prompt_autorotate "$WORK/log" <<<""
! enabled && [[ ! -s "$WORK/svc" ]] || fail "enabled on Enter"
AUTOROTATE="" EXPRESS_MODE=0 RUN_MODE="" ask prompt_autorotate "$WORK/log" </dev/null
[[ ! -s "$WORK/svc" ]] || fail "enabled without an answer"
AUTOROTATE="" EXPRESS_MODE=0 RUN_MODE="" ask prompt_autorotate "$WORK/log" <<<"n"
[[ ! -s "$WORK/svc" ]] && pass_msg || fail "enabled on n"

it "prompt: answering y on another computer enables it"
dmi LENOVO "ThinkPad T14"; AUTOROTATE="" EXPRESS_MODE=0 RUN_MODE="" ask prompt_autorotate "$WORK/log" <<<"y"
enabled && pass_msg || fail "y did not enable it"

it "prompt: --autorotate enables, --no-autorotate skips even on a Yoga"
dmi LENOVO "ThinkPad T14"; AUTOROTATE=1 EXPRESS_MODE=0 RUN_MODE="" ask prompt_autorotate "$WORK/log" </dev/null
enabled || fail "--autorotate did not enable it"
dmi LENOVO "Yoga 9 15IMH5"; AUTOROTATE=0 EXPRESS_MODE=0 RUN_MODE="" ask prompt_autorotate "$WORK/log" </dev/null
[[ ! -s "$WORK/svc" ]] && pass_msg || fail "--no-autorotate still enabled it"

it "prompt: express and upgrade modes leave it alone"
dmi LENOVO "Yoga 9 15IMH5"
AUTOROTATE="" EXPRESS_MODE=1 RUN_MODE="express" ask prompt_autorotate "$WORK/log" </dev/null
[[ ! -s "$WORK/svc" ]] || fail "express mode touched systemd"
AUTOROTATE="" EXPRESS_MODE=0 RUN_MODE="upgrade" ask prompt_autorotate "$WORK/log" </dev/null
[[ ! -s "$WORK/svc" ]] && pass_msg || fail "upgrade mode touched systemd"

summary "test-autorotate"
