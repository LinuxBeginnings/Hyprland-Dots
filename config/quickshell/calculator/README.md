# Calculator

A Quickshell calculator applet with four modes and two themes.

```
┌─ Calculator ──── [System|Catppuccin]  󰅖 ─┐
│ [Standard] [Scientific] [Programmer] [Units] │
│ ┌──────────────────────────────────────────┐ │
│ │                                     0    │ │
│ └──────────────────────────────────────────┘ │
│ [AC]  [±]  [%]  [÷]                          │
│ [7]   [8]  [9]  [×]                          │
│ [4]   [5]  [6]  [−]                          │
│ [1]   [2]  [3]  [+]                          │
│ [   0    ]  [.]  [=]                         │
└──────────────────────────────────────────────┘
```

## Modes

- **Standard** - digits, `+ - × ÷`, percent, `±`, `AC`, backspace and `=`.
- **Scientific** - standard keypad plus `sin`, `cos`, `tan`, `ln`, `log`,
  `√`, `x²`, `xʸ`, `1/x`, `abs`, `π`, `e`, parentheses, `n!` and a `DEG`/`RAD`
  switch.
- **Programmer** - HEX / DEC / OCT / BIN entry and a live readout in all four
  bases, bitwise `AND`, `OR`, `XOR`, `NOT`, shifts `<<` / `>>` and integer
  arithmetic. Hex digits are disabled outside HEX.
- **Units** - unit conversions: length (km / miles, m / ft, ...), mass
  (kg / lb), speed (km/h ↔ mph, m/s, knots), temperature (°C ↔ °F ↔ K),
  volume, area, data and time. Pick a category, cycle the From and To units
  with `◀` / `▶`, or press `⇄` to swap. The result updates as you type.

The keyboard works in every mode: digits and operators, Enter for `=`,
Backspace to delete, Delete to clear, Esc to close. In Scientific mode `D`
toggles DEG/RAD. In Programmer mode `a`-`f` type hex digits.

## Themes

The header has a slide switch with two choices:

- **System** (left, default) - follows wallust, so it matches the wallpaper
  like the rest of the dots:
  `~/.config/hypr/waybar/wallust/colors-waybar.css`, with
  `~/.config/quickshell/qml_color.json` as fallback and built-in dark defaults
  last.
- **Catppuccin** (right) - Catppuccin Mocha dark palette, independent of the
  wallpaper.

The choice is saved in `~/.config/quickshell/calculator-state.json` and
restored on the next start.

## Usage

`copy.sh` installs this directory as `~/.config/quickshell/calculator`.

```bash
quickshell -p ~/.config/quickshell/calculator
~/.config/hypr/scripts/QsCalculator.sh toggle
```

To bind it, add this to `hypr/UserConfigs/user_keybinds.lua`:

```lua
bind("SUPER", "C", exec_cmd("$HOME/.config/hypr/scripts/QsCalculator.sh toggle"),
  { description = "Calculator" })
```

## Files

| File | Purpose |
| --- | --- |
| `shell.qml` | entry point, IPC handler, theme state persistence |
| `Panel.qml` | layer-shell window, header, theme switch, mode tabs |
| `StandardView.qml` | standard keypad |
| `ScientificView.qml` | scientific functions and keypad |
| `ProgrammerView.qml` | base display, bitwise keys, integer keypad |
| `ConverterView.qml` | category/unit selectors and live conversion |
| `ExpressionCore.qml` | shared expression state and key handling |
| `Theme.qml` | wallust palette parsing and Catppuccin roles |
| `CalcButton.qml` | one calculator button |
| `math.js` | tokenizer, expression parser, number formatting |
| `units.js` | conversion tables |
