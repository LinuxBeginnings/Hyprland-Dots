#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Opt-in fix for the fullscreen-video blank on 2K+ displays.
#
#   Toggle-FullScreen-delay.sh [enable|disable|status] [-h|--help]
#
# Opening a video fullscreen could blank the display for several seconds while
# the monitor renegotiated its picture mode. Two Hyprland options ask it to:
#
#   render:send_content_type   reports what is on screen, so the monitor can
#                              switch its own profile
#   render:cm_auto_hdr         switches into HDR mode for a fullscreen HDR app
#
# This writes both into UserConfigs/user_settings.lua as a managed block, so the
# choice survives a reload and a reboot, then reloads Hyprland. Enabling
# uncomments the shipped block if it is there and appends one if it is not;
# disabling comments it back out. That is the direction to go when the hardware
# changes - a new HDR display wants `cm_auto_hdr` back.
#
# The block is delimited by sentinels so it can be found again:
#
#   -- kooldots: fullscreen-delay begin
#   ...
#   -- kooldots: fullscreen-delay end
#
# Everything between them is replaced on every run, so editing inside them by
# hand is not preserved. Editing the options anywhere else in the file is fine,
# and is not touched.
#
# Each option costs a feature, which is why the block ships commented out:
# cm_auto_hdr is exactly what an HDR display wants, and send_content_type is what
# a monitor's profile autoswitch uses. On an HDR display, prefer
# `send_content_type` alone - it is the narrower of the two. Edit the managed
# block after enabling if that is your case.
#
# See docs/HOWTO-fix-fullscreen-delay.md.

set -uo pipefail

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
# Overridable so the tests can point at a sandbox.
TARGET="${KOOLDOTS_FULLSCREEN_DELAY_FILE:-$CONFIG_HOME/hypr/UserConfigs/user_settings.lua}"
BACKUP="$TARGET.fullscreen-delay.bak"

BEGIN_MARK='-- kooldots: fullscreen-delay begin'
END_MARK='-- kooldots: fullscreen-delay end'

OPT_CONTENT_TYPE='render:send_content_type'
OPT_AUTO_HDR='render:cm_auto_hdr'

usage() {
    printf 'usage: %s [enable|disable|status] [-h|--help]\n' "$(basename "$0")"
    printf '\n'
    printf '  enable (default)  uncomment or add the workaround in\n'
    printf '                    UserConfigs/user_settings.lua, then reload\n'
    printf '  disable           comment the workaround back out, then reload\n'
    printf '  status            report the config and the running state\n'
    printf '  -h, --help        this text\n'
    printf '\n'
    printf 'Turning it off is the move after a hardware change: an HDR display\n'
    printf 'wants render.cm_auto_hdr back.\n'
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

# --- the managed block ------------------------------------------------------

block_enabled() {
    cat <<'LUA'
-- kooldots: fullscreen-delay begin
hl.config({
  render = {
    send_content_type = false,
    cm_auto_hdr = 0,
  },
})
-- kooldots: fullscreen-delay end
LUA
}

block_disabled() {
    cat <<'LUA'
-- kooldots: fullscreen-delay begin
-- hl.config({
--   render = {
--     send_content_type = false,
--     cm_auto_hdr = 0,
--   },
-- })
-- kooldots: fullscreen-delay end
LUA
}

block_is_enabled() {
    local line
    while IFS= read -r line; do
        if [ "$line" = "$BEGIN_MARK" ]; then
            # The next non-empty line is the block's first real line.
            while IFS= read -r line; do
                [ -n "$line" ] || continue
                case "$line" in
                '--'*) return 1 ;;
                *) return 0 ;;
                esac
            done
            return 1
        fi
    done <"$TARGET"
    return 2
}

# set_block enabled|disabled
#
# Rewrites the region between the sentinels, or appends the block when the file
# has no sentinels yet. Returns 2 when there is nothing to disable.
set_block() {
    local mode="$1" tmp block_file line skipping=0 replaced=0

    tmp="$(mktemp "${TMPDIR:-/tmp}/kooldots-fsdelay.XXXXXX")" || return 1
    block_file="$(mktemp "${TMPDIR:-/tmp}/kooldots-fsdelay-block.XXXXXX")" || {
        rm -f "$tmp"
        return 1
    }

    if [ "$mode" = "enabled" ]; then
        block_enabled >"$block_file"
    else
        block_disabled >"$block_file"
    fi

    while IFS= read -r line || [ -n "$line" ]; do
        if [ "$line" = "$BEGIN_MARK" ]; then
            cat "$block_file" >>"$tmp"
            skipping=1
            replaced=1
            continue
        fi
        if [ "$skipping" = 1 ]; then
            [ "$line" = "$END_MARK" ] && skipping=0
            continue
        fi
        printf '%s\n' "$line" >>"$tmp"
    done <"$TARGET"

    if [ "$replaced" = 0 ]; then
        if [ "$mode" != "enabled" ]; then
            rm -f "$tmp" "$block_file"
            return 2
        fi
        printf '\n' >>"$tmp"
        cat "$block_file" >>"$tmp"
    fi

    rm -f "$block_file"
    # Rewrite in place so the inode and permissions are kept.
    cat "$tmp" >"$TARGET"
    rm -f "$tmp"
    return 0
}

# One backup, taken before the first edit. A later run must not overwrite it
# with an already-modified file.
backup_once() {
    [ -f "$BACKUP" ] && return 0
    cp "$TARGET" "$BACKUP" 2>/dev/null || true
}

# Refuse to leave the config unparseable. Returns 1 when it will not load.
config_parses() {
    command -v luac >/dev/null 2>&1 || return 0
    luac -p "$TARGET" >/dev/null 2>&1
}

reload_hyprland() {
    command -v hyprctl >/dev/null 2>&1 || return 0
    hyprctl reload >/dev/null 2>&1 || true
}

report_runtime() {
    if ! command -v hyprctl >/dev/null 2>&1; then
        return 0
    fi
    printf '  running: %s = %s, %s = %s\n' \
        "$OPT_CONTENT_TYPE" "$(read_bool "$OPT_CONTENT_TYPE")" \
        "$OPT_AUTO_HDR" "$(read_int "$OPT_AUTO_HDR")"
}

main() {
    local action="enable" arg
    for arg in "$@"; do
        case "$arg" in
        enable | --enable | on) action="enable" ;;
        disable | --disable | off) action="disable" ;;
        status | --status) action="status" ;;
        -h | --help)
            usage
            exit 0
            ;;
        *)
            printf 'unknown argument: %s\n' "$arg" >&2
            usage >&2
            exit 1
            ;;
        esac
    done

    if [ "$action" = "status" ]; then
        printf 'fullscreen-delay workaround in %s\n' "$TARGET"
        if [ ! -f "$TARGET" ]; then
            printf '  config: file not found\n'
            report_runtime
            return 1
        fi
        local state
        if block_is_enabled; then
            state="enabled"
        else
            state="disabled"
        fi
        printf '  config: %s\n' "$state"
        report_runtime
        return 0
    fi

    if [ ! -f "$TARGET" ]; then
        printf 'cannot edit %s: file not found\n' "$TARGET" >&2
        exit 1
    fi

    backup_once

    local want
    if [ "$action" = "enable" ]; then
        want="enabled"
    else
        want="disabled"
    fi

    set_block "$want"
    local rc=$?
    if [ "$rc" = 2 ]; then
        printf 'no managed block in %s; nothing to disable\n' "$TARGET"
        return 0
    elif [ "$rc" != 0 ]; then
        printf 'could not update %s\n' "$TARGET" >&2
        exit 1
    fi

    if ! config_parses; then
        printf 'the edited file does not parse; restoring %s\n' "$BACKUP" >&2
        [ -f "$BACKUP" ] && cp "$BACKUP" "$TARGET" 2>/dev/null
        notify 'Fullscreen delay' 'Edit would not parse; config restored'
        exit 1
    fi

    printf 'fullscreen-delay workaround: %s\n' "$want"
    printf '  edited: %s\n' "$TARGET"
    reload_hyprland
    report_runtime

    if [ "$want" = "enabled" ]; then
        notify 'Fullscreen delay' 'Profile and auto-HDR switching off'
        printf '\nReloaded. Watch a video fullscreen to check the delay is gone.\n'
    else
        notify 'Fullscreen delay' 'Profile and auto-HDR switching restored'
        printf '\nReloaded. Undo with the backup at %s if needed.\n' "$BACKUP"
    fi
}

main "$@"
