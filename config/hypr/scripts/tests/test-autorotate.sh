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
#   The two write paths are simulated too: 0.57 (eval, only `ok` counts) and the pre-0.57
#   `keyword` fallback, plus a docked external monitor that must keep its orientation.
# No `set -e`: the assertion helpers return non-zero on failure.
set -uo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"
ROT="$HERE/../AutoRotate.py"
TOGGLE="$HERE/../AutoRotateToggle.sh"
UNIT="$HERE/../../../systemd/user/autorotate.service"
WORK="$(mktemp -d)"; trap 'rm -rf -- "$WORK"' EXIT

if ! command -v python3 >/dev/null 2>&1; then
  printf 'python3 not found, skipping\n'
  summary "test-autorotate"
  exit 0
fi

# --- fakes -------------------------------------------------------------------------------------
mkdir -p "$WORK/bin" "$WORK/bin-legacy" "$WORK/state" "$WORK/config/autorotate" "$WORK/iio/dev0" "$WORK/dmi"
touch "$WORK/config/autorotate/enabled"
for a in x y z; do echo 0 >"$WORK/iio/dev0/in_accel_${a}_raw"; done; echo 1 >"$WORK/iio/dev0/in_accel_scale"
cat >"$WORK/monitors.default.json" <<'JSON'
[{"name":"eDP-1","width":1920,"height":1080,"refreshRate":60.001,"scale":1,"x":0,"y":0,"transform":0,"availableModes":["1920x1080@60.00Hz"]}]
JSON
cat >"$WORK/monitors.dual.json" <<'JSON'
[{"name":"eDP-1","width":1920,"height":1080,"refreshRate":60.001,"scale":1,"x":0,"y":0,"transform":0,"availableModes":["1920x1080@60.00Hz"]},{"name":"DP-2","width":2560,"height":1440,"refreshRate":143.999,"scale":1,"x":1920,"y":0,"transform":0,"availableModes":["2560x1440@143.99Hz"]}]
JSON
cp "$WORK/monitors.default.json" "$WORK/monitors.json"
cat >"$WORK/devices.json" <<'JSON'
{"touch":[{"name":"finger"}],"tablets":[{"name":"pen"},{"name":"pen-pad"}]}
JSON
export WORK
# Hyprland with a Lua config: `eval` is the write path; `keyword` is rejected, as on 0.57.
cat >"$WORK/bin/hyprctl" <<'SH'
#!/bin/sh
case "$1" in
  keyword) printf 'unknown request\n';;
  monitors) cat "$WORK/monitors.json";;
  devices) cat "$WORK/devices.json";;
  eval)
    if [ "$2" = "return 0" ]; then printf 'ok\n'; exit 0; fi                # the write-path probe
    printf '%s\n' "$2" >> "$WORK/calls"
    case "$2" in *hl.monitor*) printf '%s' "$2" | grep -o 'transform = [0-9]' | grep -o '[0-9]' > "$WORK/tf";; esac
    if [ -f "$WORK/eval.reject" ]; then printf 'error: rejected\n'; else printf 'ok\n'; fi
    ;;
esac
SH
# A pre-0.57 build: no working `eval`, the old `keyword` writes are the only way in.
cat >"$WORK/bin-legacy/hyprctl" <<'SH'
#!/bin/sh
case "$1" in
  eval) printf 'unknown request\n';;
  monitors) cat "$WORK/monitors.json";;
  devices) cat "$WORK/devices.json";;
  keyword) printf '%s\n' "$*" >> "$WORK/legacy-calls"; printf 'ok\n';;
esac
SH
chmod +x "$WORK/bin/hyprctl" "$WORK/bin-legacy/hyprctl"
cat >"$WORK/bin/notify-send" <<'SH'
#!/bin/sh
printf '%s\n' "$*" >>"$WORK/notify"
SH
cat >"$WORK/bin/pkill" <<'SH'
#!/bin/sh
printf '%s\n' "$*" >>"$WORK/pkill"
SH
chmod +x "$WORK/bin/notify-send" "$WORK/bin/pkill"
pose() { printf '%s' "$1" >"$WORK/iio/dev0/in_accel_x_raw"; printf '%s' "$2" >"$WORK/iio/dev0/in_accel_y_raw"; printf '%s' "$3" >"$WORK/iio/dev0/in_accel_z_raw"; }
rot() {   # the daemon against the fakes, for $TMO seconds
  XDG_CONFIG_HOME="$WORK/config" XDG_STATE_HOME="$WORK/state" HYPRLAND_INSTANCE_SIGNATURE=test AUTOROTATE_ALWAYS=1 \
    AUTOROTATE_RETRY="${AUTOROTATE_RETRY:-5}" AUTOROTATE_IIO_GLOB="${AUTOROTATE_IIO_GLOB:-$WORK/iio/dev*}" PATH="$WORK/bin:$PATH" \
    timeout "${TMO:-6}" python3 -I "$ROT"
}
rotlegacy() {   # the same daemon against a build that only knows `keyword`
  XDG_CONFIG_HOME="$WORK/config" XDG_STATE_HOME="$WORK/state" HYPRLAND_INSTANCE_SIGNATURE=test AUTOROTATE_ALWAYS=1 \
    AUTOROTATE_IIO_GLOB="$WORK/iio/dev*" PATH="$WORK/bin-legacy:$PATH" timeout "${TMO:-3}" python3 -I "$ROT"
}
transforms() { grep -o 'hl.monitor.*transform = [0-9]' "$WORK/calls" 2>/dev/null | grep -o '[0-9]$' | tr -d '\n'; }
reset() { rm -f "$WORK/calls" "$WORK/tf" "$WORK/legacy-calls" "$WORK/state/autorotate/off"; cp "$WORK/monitors.default.json" "$WORK/monitors.json"; pose 0 -9 -2; }

# --- orientation ---------------------------------------------------------------------------------
it "screen follows the sensor: left, (small tilt and face-up ignored), right, flipped, normal"
reset
( sleep 0.7; pose 9 -1 -2; sleep 0.7; pose 7 -6 -2; sleep 0.7; pose 0 0 -10; sleep 0.7; pose -9 1 -2; sleep 0.7; pose 0 9 -2; sleep 0.7; pose 0 -9 -2; sleep 0.7 ) &
TMO=6 rot; wait
[[ "$(transforms)" == 1320 ]] && pass_msg || fail "transforms were '$(transforms)', expected 1320"

it "touch and pen turn with the screen, the pen pad does not"
assert_contains "$WORK/calls" 'hl.device({ name = "finger", transform = 1 })' \
  && assert_contains "$WORK/calls" 'hl.device({ name = "pen", transform = 3 })' \
  && assert_not_contains "$WORK/calls" 'pen-pad' && pass_msg

it "rotating from a rotated state never asks for a bogus mode"
assert_not_contains "$WORK/calls" '1080x1920' && assert_contains "$WORK/calls" 'mode = "1920x1080@60.001"' && pass_msg

it "a sensor that only exposes already-scaled input channels is read too"
mkdir -p "$WORK/ii2/dev0"
for a in x y z; do echo 0 >"$WORK/ii2/dev0/in_accel_${a}_input"; done
pose2() { printf '%s' "$1" >"$WORK/ii2/dev0/in_accel_x_input"; printf '%s' "$2" >"$WORK/ii2/dev0/in_accel_y_input"; printf '%s' "$3" >"$WORK/ii2/dev0/in_accel_z_input"; }
reset; pose2 0 -9.81 -2
( sleep 0.7; pose2 9.81 -0.1 -2; sleep 1.2 ) &
AUTOROTATE_IIO_GLOB="$WORK/ii2/dev*" TMO=3 rot; wait
[[ "$(transforms)" == 1 ]] && pass_msg || fail "input-only sensor produced '$(transforms)', expected 1"

it "the generated Lua calls parse"
if ! command -v luac >/dev/null 2>&1; then
  pass_msg
else
  ok=1
  while IFS= read -r code; do
    printf 'local hl\n%s\n' "$code" >"$WORK/check.lua"
    luac -p "$WORK/check.lua" >/dev/null 2>&1 || ok=0
  done < <(grep -oE 'hl\.(monitor|device)\(.*\)' "$WORK/calls" 2>/dev/null)
  (( ok )) && [[ -s $WORK/calls ]] && pass_msg || fail "a generated Lua call does not parse"
fi

it "a docked convertible rotates its internal panel, not the external monitor"
reset; cp "$WORK/monitors.dual.json" "$WORK/monitors.json"
( sleep 0.7; pose 9 -1 -2; sleep 1.2 ) &
TMO=3 rot; wait
assert_contains "$WORK/calls" 'output = "eDP-1"' \
  && assert_not_contains "$WORK/calls" 'output = "DP-2"' && pass_msg

it "a pre-Lua build is driven through hyprctl keyword"
reset
( sleep 0.7; pose 9 -1 -2; sleep 1.2 ) &
TMO=3 rotlegacy; wait
assert_contains "$WORK/legacy-calls" 'monitor eDP-1,1920x1080@60.001,0x0,1,transform,1' \
  && assert_contains "$WORK/legacy-calls" 'device[finger]:transform 1' \
  && assert_contains "$WORK/legacy-calls" 'device[pen]:transform 1' \
  && assert_not_contains "$WORK/legacy-calls" 'pen-pad' && pass_msg

it "a rejected write is retried, never counted as applied"
reset; : >"$WORK/eval.reject"
( sleep 0.7; pose 9 -1 -2; sleep 1.6 ) &
TMO=3 AUTOROTATE_RETRY=0.2 rot; wait
rm -f "$WORK/eval.reject"
n="$(grep -c 'hl.monitor' "$WORK/calls" 2>/dev/null || true)"
(( n >= 2 )) && pass_msg || fail "the rejected rotation was attempted ${n:-0} time(s)"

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

it "prompt: a Lenovo Yoga is asked with Yes as the default (Enter, no terminal, n)"
dmi LENOVO "Yoga 9 15IMH5"
ok=1
AUTOROTATE="" EXPRESS_MODE=0 RUN_MODE="" ask prompt_autorotate "$WORK/log" <<<""
enabled || { ok=0; fail "Enter on a Yoga did not enable it"; }
AUTOROTATE="" EXPRESS_MODE=0 RUN_MODE="" ask prompt_autorotate "$WORK/log" </dev/null
enabled || { ok=0; fail "no terminal on a Yoga did not enable it"; }
AUTOROTATE="" EXPRESS_MODE=0 RUN_MODE="" ask prompt_autorotate "$WORK/log" <<<"n"
if enabled || [[ -s "$WORK/svc" ]]; then ok=0; fail "n on a Yoga still enabled it"; fi
(( ok )) && pass_msg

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

it "prompt: --no-autorotate on an upgrade disables an existing unit"
dmi LENOVO "Yoga 9 15IMH5"
AUTOROTATE=0 EXPRESS_MODE=0 RUN_MODE=upgrade ask prompt_autorotate "$WORK/log" </dev/null
assert_contains "$WORK/svc" 'disable --now autorotate.service' && pass_msg || fail "--no-autorotate left the unit enabled"

it "on/off/toggle succeed; only status puts the state in its exit code"
mkdir -p "$WORK/cli-state"
cli() { XDG_CONFIG_HOME="$WORK/config" XDG_STATE_HOME="$WORK/cli-state" python3 -I "$ROT" "$@"; }
cli off >/dev/null; s1=$?
cli status >/dev/null; s2=$?
cli on >/dev/null; s3=$?
cli status >/dev/null; s4=$?
[[ $s1 -eq 0 && $s2 -eq 1 && $s3 -eq 0 && $s4 -eq 0 ]] && pass_msg \
  || fail "exit codes off=$s1 off-status=$s2 on=$s3 on-status=$s4, expected 0 1 0 0"

# --- Waybar toggle and keybind -------------------------------------------------------------------
it "waybar module and keybind point at the toggle script"
assert_contains "$HERE/../../waybar/ModulesCustom" '"custom/autorotate"' \
  && assert_contains "$HERE/../../waybar/ModulesGroups" '"custom/autorotate"' \
  && assert_contains "$HERE/../../configs/system_keybinds.lua" 'AutoRotateToggle.sh toggle' \
  && [[ -x "$TOGGLE" ]] && pass_msg || fail "waybar module or keybind is not wired"

TOGGLE_CFG="$WORK/toggle"
mkdir -p "$TOGGLE_CFG/hypr/scripts" "$TOGGLE_CFG/autorotate" "$WORK/tstate"
cp "$ROT" "$TOGGLE_CFG/hypr/scripts/"
tog() { XDG_CONFIG_HOME="$TOGGLE_CFG" XDG_STATE_HOME="$WORK/tstate" PATH="$WORK/bin:$PATH" "$TOGGLE" "$@"; }

it "toggle: hidden until the opt-in exists, then on/off and RTMIN+10"
rm -f "$TOGGLE_CFG/autorotate/enabled"
ok=1
[[ "$(tog status)" == *'"text":""'* ]] || { ok=0; fail "status without the opt-in was not empty"; }
touch "$TOGGLE_CFG/autorotate/enabled"
[[ "$(tog status)" == *'"class":"on"'* ]] || { ok=0; fail "fresh status was not on"; }
: >"$WORK/pkill"; : >"$WORK/notify"
tog off
[[ "$(tog status)" == *'"class":"off"'* ]] || { ok=0; fail "off did not stick"; }
grep -q -- '-RTMIN+10 waybar' "$WORK/pkill" || { ok=0; fail "off did not signal Waybar"; }
[[ -s "$WORK/notify" ]] || { ok=0; fail "off did not notify"; }
tog toggle
[[ "$(tog status)" == *'"class":"on"'* ]] || { ok=0; fail "toggle did not resume it"; }
(( ok )) && pass_msg

it "toggle: refuses to switch when not opted in"
rm -f "$TOGGLE_CFG/autorotate/enabled"; : >"$WORK/notify"; : >"$WORK/pkill"
tog toggle && fail "toggle succeeded without the opt-in"
grep -q 'Not enabled' "$WORK/notify" && [[ ! -s "$WORK/pkill" ]] && pass_msg || fail "no notification, or Waybar was signalled"

# --- diagnostics -----------------------------------------------------------------------------------
# The suite runs the diagnostics too, so the diagnostics must not run the suite
# back. Setting this here covers every run, including the one this suite starts.
export AUTOROTATE_DIAGS_SELFTEST=0

it "diags: writes a dated log under Documents and covers every triage section"
DIAG_HOME="$WORK/diag-home"
rm -rf "$DIAG_HOME"; mkdir -p "$DIAG_HOME"
AUTOROTATE_DIAGS_SELFTEST=0 HOME="$DIAG_HOME" XDG_CONFIG_HOME="$WORK/config" XDG_STATE_HOME="$WORK/state" \
  PATH="$WORK/bin:$PATH" bash "$HERE/../AutoRotate-diags.sh" >/dev/null 2>&1
# ~/Documents does not exist in a fresh HOME: the run has to create it.
diag_log=$(find "$DIAG_HOME/Documents" -maxdepth 1 -name 'AutoRotate-*.log' 2>/dev/null | head -n 1)
if [ ! -f "$diag_log" ]; then
  fail "no ~/Documents/AutoRotate-*.log was written"
else
  ok=1
  for want in 'auto-rotation diagnostics' '===== Auto-rotation state' \
              '===== Accelerometer and tablet switch' '===== Summary' '===== Done' \
              'write path:' 'opt-in ' 'eDP-1'; do
    grep -qF -- "$want" "$diag_log" || { ok=0; fail "the log is missing '$want'"; }
  done
  (( ok )) && pass_msg
fi

it "diags: --help explains itself and an unknown option is refused"
help_out=$(bash "$HERE/../AutoRotate-diags.sh" --help 2>&1); s1=$?
bash "$HERE/../AutoRotate-diags.sh" --nonsense >/dev/null 2>&1; s2=$?
[[ $s1 -eq 0 && $help_out == *"Usage:"* && $s2 -eq 2 ]] && pass_msg \
  || fail "--help exited $s1 (expected 0), unknown option exited $s2 (expected 2)"

it "diags: --rotate-test turns the panel and puts it back"
reset
DIAG_HOME2="$WORK/diag-home-rotate"
rm -rf "$DIAG_HOME2"; mkdir -p "$DIAG_HOME2"
AUTOROTATE_DIAGS_SELFTEST=0 AUTOROTATE_DIAGS_ROTATE_PAUSE=0 HOME="$DIAG_HOME2" \
  XDG_CONFIG_HOME="$WORK/config" XDG_STATE_HOME="$WORK/state" PATH="$WORK/bin:$PATH" \
  bash "$HERE/../AutoRotate-diags.sh" --rotate-test >/dev/null 2>&1
rot_log=$(find "$DIAG_HOME2/Documents" -maxdepth 1 -name 'AutoRotate-*.log' 2>/dev/null | head -n 1)
ok=1
[ -f "$rot_log" ] || { ok=0; fail "no log was written"; }
for want in 'transform 0: ok' 'transform 1: ok' 'transform 2: ok' 'transform 3: ok' 'restore: ok'; do
  grep -qF -- "$want" "$rot_log" 2>/dev/null || { ok=0; fail "the rotate test log is missing '$want'"; }
done
# Four turns plus the restore, all through AutoRotate's own write path.
n=$(grep -c 'hl.monitor' "$WORK/calls" 2>/dev/null || true)
(( n >= 5 )) || { ok=0; fail "the panel was written ${n:-0} time(s), expected at least 5"; }
(( ok )) && pass_msg

it "diags: --sample records the sensor and reports the per-sector math"
reset; pose 0 -9 -2
DIAG_HOME3="$WORK/diag-home-sample"
rm -rf "$DIAG_HOME3"; mkdir -p "$DIAG_HOME3"
AUTOROTATE_DIAGS_SELFTEST=0 AUTOROTATE_IIO_GLOB="$WORK/iio/dev*" HOME="$DIAG_HOME3" \
  XDG_CONFIG_HOME="$WORK/config" XDG_STATE_HOME="$WORK/state" PATH="$WORK/bin:$PATH" \
  bash "$HERE/../AutoRotate-diags.sh" --sample 1 >/dev/null 2>&1
s_log=$(find "$DIAG_HOME3/Documents" -maxdepth 1 -name 'AutoRotate-*.log' 2>/dev/null | head -n 1)
ok=1
[ -f "$s_log" ] || { ok=0; fail "no log was written"; }
for want in 'sensor: ' 'mount matrix:' 'samples: ' 'sector counts:' 'per sector:' 'CENTRE '; do
  grep -qF -- "$want" "$s_log" 2>/dev/null || { ok=0; fail "the sample log is missing '$want'"; }
done
# The fake sensor has to be the one read, not whatever the host exposes.
grep -qF 'no accelerometer that this user can read' "$s_log" 2>/dev/null \
  && { ok=0; fail "the fake sensor was not used"; }
(( ok )) && pass_msg

it "proxy fallback: a missing stdbuf is reported, not raised"
# A PATH with the fakes and nothing else, so `stdbuf` is genuinely absent while
# `hyprctl` and `monitor-sensor` are found. AUTOROTATE_USE_PROXY forces the fallback.
mkdir -p "$WORK/bin-nostdbuf"
ln -sf "$(command -v python3)" "$WORK/bin-nostdbuf/python3"
cp "$WORK/bin/hyprctl" "$WORK/bin-nostdbuf/hyprctl"
cat >"$WORK/bin-nostdbuf/monitor-sensor" <<'SH'
#!/bin/sh
sleep 5
SH
chmod +x "$WORK/bin-nostdbuf/monitor-sensor" "$WORK/bin-nostdbuf/hyprctl"
tmo=$(command -v timeout)
proxy_err=$(XDG_CONFIG_HOME="$WORK/config" XDG_STATE_HOME="$WORK/state" HYPRLAND_INSTANCE_SIGNATURE=test \
  AUTOROTATE_USE_PROXY=1 AUTOROTATE_IIO_GLOB="$WORK/no-such-dir/dev*" PATH="$WORK/bin-nostdbuf" \
  "$tmo" 20 python3 -I "$ROT" 2>&1 >/dev/null); st=$?
[[ $st -eq 0 && $proxy_err == *"stdbuf is not installed"* ]] && pass_msg \
  || fail "proxy fallback exited $st with '$proxy_err', expected a stdbuf message and 0"

summary "test-autorotate"
