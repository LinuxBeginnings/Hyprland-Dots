# Screen auto-rotation for convertibles and tablets

A convertible can be used as a laptop or held like a tablet. In tablet mode the
screen has to turn with the device, and the touchscreen and pen have to turn with
it, or taps land somewhere other than where you touch.

`AutoRotate.py` does that on Hyprland. It is **opt-in**: a desktop or an ordinary
laptop never runs it.

## What it does

- Rotates the internal panel, the touchscreen and the pen together.
- On a laptop with a tablet-mode switch (Lenovo Yoga and similar) it rotates only
  in tablet and tent mode. Tilting an ordinary laptop never turns the desktop.
- Leaves an external monitor alone when one is attached.
- Reads the accelerometer directly from `sysfs`, so rotation starts without the
  wait `iio-sensor-proxy` takes for the device to hold still. The proxy is the
  fallback, not a dependency.
- Exits at once on a machine with no accelerometer.

## Enabling it

The installer asks. On a Lenovo Yoga the question defaults to **Yes**; everywhere
else it defaults to **No**. It can be answered up front:

```bash
./copy.sh --autorotate        # enable without asking
./copy.sh --no-autorotate     # do not enable, and do not ask
```

`--no-autorotate` on an upgrade also disables a service that an earlier install
enabled.

To enable it by hand on an installed system:

```bash
python3 ~/.config/hypr/scripts/AutoRotate.py enable
systemctl --user daemon-reload
systemctl --user enable --now autorotate.service
```

The unit starts at login and finds the running Hyprland itself. To turn it off
again:

```bash
systemctl --user disable --now autorotate.service
python3 ~/.config/hypr/scripts/AutoRotate.py disable
```

## Freezing and resuming

Freezing keeps the daemon running and leaves the screen as it is; resuming makes
it catch up to however the device is held now.

| Where | Action |
|---|---|
| Waybar | Click the rotate icon in the laptop group |
| Keybind | `SUPER ALT T` |
| Script | `~/.config/hypr/scripts/AutoRotateToggle.sh toggle` |
| CLI | `~/.config/hypr/scripts/AutoRotate.py on`, `off`, `toggle`, `status` |

The Waybar module stays hidden until the feature is enabled on that computer, and
the Control Center's **Toggles** page has the same switch.

`AutoRotate.py status` prints `on` or `off` and exits 0 for on, 1 for off. The
`on`, `off` and `toggle` commands exit 0 when they succeed.

## Settings

Set these in the environment of the service, for example with
`systemctl --user edit autorotate.service`:

| Variable | Effect |
|---|---|
| `AUTOROTATE_ALWAYS=1` | Ignore the tablet-mode switch and always follow the sensor |
| `AUTOROTATE_OUTPUT=eDP-1,DP-2` | Rotate these outputs instead of the internal panel |
| `AUTOROTATE_USE_PROXY=1` | Always use `iio-sensor-proxy` instead of reading `sysfs` |
| `AUTOROTATE_RETRY=5` | Seconds to wait before retrying a write Hyprland rejected |

## Troubleshooting

```bash
# Is it switched on, and what does it think the state is?
~/.config/hypr/scripts/AutoRotate.py status; echo "exit: $?"

# Is the service running, and what did it say?
systemctl --user status autorotate
journalctl --user -u autorotate -n 50
```

- **Nothing rotates:** check that the opt-in file exists,
  `ls ~/.config/autorotate/enabled`, and that the service is active.
- **No icon in Waybar:** the module is hidden until the opt-in exists. Reload the
  bar after enabling.
- **Rotation happens in laptop mode:** the tablet-mode switch could not be read.
  The user needs access to `/dev/input/event*` (usually the `input` group, or the
  logind ACL for the active session). Check with
  `libinput debug-events` whether `SW_TABLET_MODE` changes when you fold the
  device.
- **Nothing rotates on a tablet without a switch:** set `AUTOROTATE_ALWAYS=1`.
- **It rotates the wrong way:** the axis mapping is wrong for that model. Note the
  values in `/sys/bus/iio/devices/iio:device*/in_accel_*` and the
  `ACCEL_MOUNT_MATRIX` property (`udevadm info -q property -p /sys/bus/iio/devices/iio:device0`),
  and open an issue with them.
- **An external monitor turned too:** it should not; check `AUTOROTATE_OUTPUT`.
  Only the internal panel is rotated by default.

**Reporting a problem:** run `~/.config/hypr/scripts/AutoRotate-diags.sh`. It
writes `~/Documents/AutoRotate-<datetime>.log` with the accelerometer, the
tablet-mode switch, the service state and the test suite, and `--rotate-test`
turns the panel through 0/90/180/270 and back so a wrong direction is visible in
the log. Attach that file to the issue.

**Reading the sample.** `--sample` prints one row per orientation it saw.
`measured` is the angle gravity makes in the screen plane and `CENTRE` is what
`AutoRotate.py` expects for that orientation (`0deg`, `90deg`, `180deg`,
`-90deg`); on a healthy machine they agree within a few degrees. A large gap
means the axis mapping is wrong for that model, and only one orientation being
reached while the device really was turned means the mount matrix is.

The accelerometer must be readable by the user. If it is not, install
`iio-sensor-proxy` and set `AUTOROTATE_USE_PROXY=1`; the daemon then uses
`monitor-sensor` instead of `sysfs`.
