#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Opt-in fix for the fullscreen-video blank on 2K+ displays.
#
#   Toggle-FullScreen-delay.sh [on|off|toggle|status]
#
# Opening a video fullscreen could blank the display for several seconds while
# the monitor renegotiated its picture mode. Two Hyprland options ask it to:
#
#   render:send_content_type   reports what is on screen, so the monitor can
#                              switch its own profile
#   render:cm_auto_hdr         switches into HDR mode for a fullscreen HDR app
#
# Turning both off is what this script does. Each one costs a feature, which is
# why it is opt-in rather than a shipped default: cm_auto_hdr is exactly what an
# HDR display wants, and send_content_type is what a monitor's profile
# autoswitch uses. On an HDR display, prefer `send_content_type` alone - it is
# the narrower of the two, stopping the profile switch without giving up HDR.
#
# This changes the running session only. A config reload returns both to their
# configured value - and LuaConfigWatch.sh reloads whenever a .lua file is
# saved - as does a reboot. To keep it, uncomment the block in
# UserConfigs/user_settings.lua. See docs/HOWTO-fix-fullscreen-delay.md.
#
# Writing config at runtime:
#   Hyprland 0.57 dropped `hyprctl keyword`, but it still answers
#   `unknown request` while exiting 0, so a refused write reads as success.
#   `hyprctl eval` runs the string in Hyprland's Lua state and answers exactly
#   `ok`, which is the only reply counted as a success here. 0.56 and older have
#   no `eval` write path, so `keyword` is used there.

set -uo pipefail

OPT_CONTENT_TYPE='render:send_content_type'
OPT_AUTO_HDR='render:cm_auto_hdr'

# The workaround values, and the shipped defaults that restore the features.
ON_CONTENT_TYPE='false'
ON_AUTO_HDR='0'
OFF_CONTENT_TYPE='true'
OFF_AUTO_HDR='1'

usage() {
    printf 'usage: %s [on|off|toggle|status]\n' "$(basename "$0")"
    printf '  on      stop monitor profile and auto-HDR switching\n'
    printf '  off     restore both (the shipped defaults)\n'
    printf '  toggle  switch to the other state\n'
    printf '  status  report the current state (default)\n'
}

notify() {
    command -v notify-send >/dev/null 2>&1 || return 0
    notify-send -a KoolDots "$1" "$2" >/dev/null 2>&1 || true
}

# A boolean option answers `bool: <value>`; an integer one answers
# `int: <value>`. Matching the type prefix keeps the trailing `set:` line out.
read_bool() {
    hyprctl getoption "$1" 2>/dev/null | sed -n 's/^bool:[[:space:]]*//p'
}

read_int() {
    hyprctl getoption "$1" 2>/dev/null | sed -n 's/^int:[[:space:]]*//p'
}

# write_lua <lua-expression> -> 0 only when Hyprland answered `ok`.
write_lua() {
    local reply
    reply="$(hyprctl eval "$1" 2>/dev/null | tr -d '\r\n')"
    [ "$reply" = "ok" ]
}

# apply_state <content_type> <auto_hdr>
#
# Returns 0 only when the values read back match what was asked for. Exit status
# is deliberately not trusted on its own: `keyword` exits 0 even when it refuses
# the write, which is how this workaround silently did nothing before.
apply_state() {
    local want_ct="$1" want_hdr="$2" now_ct now_hdr

    if ! write_lua "hl.config({ render = { send_content_type = ${want_ct}, cm_auto_hdr = ${want_hdr} } })"; then
        # Older than 0.57, where `keyword` is the only write path.
        hyprctl keyword "$OPT_CONTENT_TYPE" "$want_ct" >/dev/null 2>&1 || true
        hyprctl keyword "$OPT_AUTO_HDR" "$want_hdr" >/dev/null 2>&1 || true
    fi

    now_ct="$(read_bool "$OPT_CONTENT_TYPE")"
    now_hdr="$(read_int "$OPT_AUTO_HDR")"
    [ "$now_ct" = "$want_ct" ] && [ "$now_hdr" = "$want_hdr" ]
}

# current_state -> on | off | partial
current_state() {
    local ct hdr
    ct="$(read_bool "$OPT_CONTENT_TYPE")"
    hdr="$(read_int "$OPT_AUTO_HDR")"
    if [ "$ct" = "$ON_CONTENT_TYPE" ] && [ "$hdr" = "$ON_AUTO_HDR" ]; then
        printf 'on'
    elif [ "$ct" = "$OFF_CONTENT_TYPE" ] && [ "$hdr" = "$OFF_AUTO_HDR" ]; then
        printf 'off'
    else
        printf 'partial'
    fi
}

report() {
    printf '  %s = %s\n' "$OPT_CONTENT_TYPE" "$(read_bool "$OPT_CONTENT_TYPE")"
    printf '  %s = %s\n' "$OPT_AUTO_HDR" "$(read_int "$OPT_AUTO_HDR")"
}

main() {
    if ! command -v hyprctl >/dev/null 2>&1; then
        printf 'hyprctl is not available; nothing to change.\n' >&2
        exit 1
    fi

    local action="${1:-status}"
    case "$action" in
    on | off | toggle | status) ;;
    -h | --help)
        usage
        exit 0
        ;;
    *)
        printf 'unknown action: %s\n' "$action" >&2
        usage >&2
        exit 1
        ;;
    esac

    local state
    state="$(current_state)"

    if [ "$action" = "status" ]; then
        printf 'fullscreen-delay workaround: %s\n' "$state"
        report
        if [ "$state" = "on" ]; then
            printf '\nThis is runtime only. Uncomment the block in\n'
            printf 'UserConfigs/user_settings.lua to keep it across a reload.\n'
        fi
        return 0
    fi

    if [ "$action" = "toggle" ]; then
        if [ "$state" = "on" ]; then
            action="off"
        else
            action="on"
        fi
    fi

    local want_ct want_hdr
    if [ "$action" = "on" ]; then
        want_ct="$ON_CONTENT_TYPE"
        want_hdr="$ON_AUTO_HDR"
    else
        want_ct="$OFF_CONTENT_TYPE"
        want_hdr="$OFF_AUTO_HDR"
    fi

    if ! apply_state "$want_ct" "$want_hdr"; then
        printf 'could not change %s / %s\n' "$OPT_CONTENT_TYPE" "$OPT_AUTO_HDR" >&2
        notify 'Fullscreen delay' 'Could not change the render options'
        exit 1
    fi

    printf 'fullscreen-delay workaround: %s\n' "$action"
    report

    if [ "$action" = "on" ]; then
        notify 'Fullscreen delay' 'Profile and auto-HDR switching off for this session'
        printf '\nRuntime only. Uncomment the block in UserConfigs/user_settings.lua\n'
        printf 'to keep it across a reload and a reboot.\n'
    else
        notify 'Fullscreen delay' 'Profile and auto-HDR switching restored'
    fi
}

main "$@"
