# How to fix the fullscreen video delay (2K and above)

On a 2K or larger display, opening a video fullscreen can leave the screen blank
for five seconds or more before the picture appears. Nothing has crashed and the
video plays normally afterwards - the display is renegotiating its picture mode,
and Hyprland is what asks it to.

Two Hyprland options drive that, and turning them off is the workaround this
guide is about. Each one costs a feature, so neither ships enabled. This is an
opt-in fix, not a default.

---

## Option 1 (suggested): the toggle script

`scripts/Toggle-FullScreen-delay.sh` applies the workaround to the running
session and reports what it did. Nothing to edit.

```bash
~/.config/hypr/scripts/Toggle-FullScreen-delay.sh
```

With no argument it reports the current state. It takes one:

| Action | Effect |
|---|---|
| `on` | Stop monitor profile and auto-HDR switching |
| `off` | Restore both (the shipped defaults) |
| `toggle` | Switch to the other state |
| `status` | Report the current state, change nothing |

```bash
# Turn the workaround on
~/.config/hypr/scripts/Toggle-FullScreen-delay.sh on

# Check it, then watch a video fullscreen
~/.config/hypr/scripts/Toggle-FullScreen-delay.sh status
```

You can bind it, or run it from the Control Center's script launcher. Bind it to
a free combination in `~/.config/hypr/UserConfigs/user_keybinds.lua` if you want
it on a key:

```lua
bind(
  "SUPER SHIFT",
  "V",
  exec_cmd("$HOME/.config/hypr/scripts/Toggle-FullScreen-delay.sh toggle"),
  { description = "Fullscreen video delay workaround" }
)
```

**This is runtime only.** A config reload puts both options back to whatever the
config says - and `LuaConfigWatch.sh` reloads whenever you save a `.lua` file -
as does a reboot. If the script fixes the delay for you, continue to Option 2 so
it survives.

---

## Option 2: make it permanent

The same settings are in `~/.config/hypr/UserConfigs/user_settings.lua` as a
commented-out block. Uncomment it to make the workaround part of your config.

Open the file:

```bash
nano ~/.config/hypr/UserConfigs/user_settings.lua
```

Find the block near the end, headed `Fullscreen video blanks the screen for a
few seconds (2K and above)`, and remove the `--` from these six lines:

```lua
-- hl.config({
--   render = {
--     send_content_type = false,
--     cm_auto_hdr = 0,
--   },
-- })
```

so that it reads:

```lua
hl.config({
  render = {
    send_content_type = false,
    cm_auto_hdr = 0,
  },
})
```

Save, then reload:

```bash
hyprctl reload
```

Check it took:

```bash
~/.config/hypr/scripts/Toggle-FullScreen-delay.sh status
```

That should answer `fullscreen-delay workaround: on`.

### On an HDR display, set only one of the two

`cm_auto_hdr` is what an HDR display wants. If you watch HDR content, leave it
alone and set only `send_content_type` - it is the narrower of the two, because
it stops the profile switch without giving up HDR mode:

```lua
hl.config({
  render = {
    send_content_type = false,
  },
})
```

---

## Why the command you may have found does not work

A common suggestion is a batch like this:

```bash
hyprctl --batch "keyword render:direct_scanout 0; keyword render:cm_fs_passthrough 0; keyword render:cm_auto_hdr 0; keyword misc:vrr 0"
```

It does nothing, for two separate reasons.

**1. `hyprctl keyword` is gone in Hyprland 0.57.** The write path was dropped
along with the hyprlang parser. The command still exits **0**, so it reads as a
success, but the reply is `unknown request`:

```console
$ hyprctl keyword render:cm_auto_hdr 0
unknown request
$ echo $?
0
```

Only the exact reply `ok` counts as a successful write. On 0.57 and newer the
write is `hyprctl eval`, which runs the string in Hyprland's Lua state:

```bash
hyprctl eval 'hl.config({ render = { cm_auto_hdr = 0 } })'
```

That is what the toggle script does, and why it reads the values back afterwards
rather than trusting the exit status.

**2. Three of those four settings do nothing anyway.** Checked against the
options Hyprland 0.57.2 actually reports:

| Setting | Status on 0.57.2 |
|---|---|
| `render:direct_scanout 0` | Already the default (`default=0`) |
| `misc:vrr 0` | Already the default (`default=0`) |
| `render:cm_fs_passthrough 0` | No such option |
| `render:cm_auto_hdr 0` | Real change (`default=1`) |

So even applied correctly, only one of the four would have taken effect. To see
this on your own machine:

```bash
hyprctl getoption render:direct_scanout
hyprctl getoption misc:vrr
hyprctl getoption render:cm_fs_passthrough
```

---

## Who should not use this

Both options cost a feature, which is why neither is a shipped default.

- `render:cm_auto_hdr = 0` stops Hyprland switching into HDR mode for a
  fullscreen HDR app. If you have an HDR display and watch HDR content, this is
  the wrong trade. Its own description is *"Auto-switch to hdr mode when
  fullscreen app is in hdr"*.
- `render:send_content_type = false` stops the monitor being told what is on
  screen, which is what lets it switch its own profile - a TV or monitor moving
  to a movie or game picture mode. Description: *"Report content type to allow
  monitor profile autoswitch"*.

Neither can be scoped to "HDR displays only": Hyprland exposes no per-monitor
HDR-capability flag. `hyprctl monitors -j` reports `colorManagementPreset`,
`sdrBrightness`, `sdrMaxLuminance`, `sdrMinLuminance`, `sdrSaturation` and
`currentFormat`, but nothing that says whether the panel can do HDR. So this has
to be your explicit choice.

If you are not seeing the delay, there is nothing to fix - leave it off.

---

## Reverting

Runtime, back to the shipped defaults:

```bash
~/.config/hypr/scripts/Toggle-FullScreen-delay.sh off
```

Permanently: re-comment the block in `UserConfigs/user_settings.lua` and
`hyprctl reload`.

---

## Verifying

```bash
# The two options this workaround changes
hyprctl getoption render:send_content_type   # false when on
hyprctl getoption render:cm_auto_hdr         # 0 when on

# What the script thinks
~/.config/hypr/scripts/Toggle-FullScreen-delay.sh status
```

If `status` reports `partial`, one of the two took and the other did not - most
likely the config sets one of them and the runtime write was overwritten by a
reload. Uncomment the block to make both agree.

## Notes

- The delay is the display renegotiating its picture mode, so it scales with
  resolution and with the display. It is most visible at 2K and above.
- This is a workaround, not a driver fix. If the blank remains with both options
  off, the picture mode switch is happening outside Hyprland's control - check
  the monitor's own settings for a "video" or "auto" picture mode.
