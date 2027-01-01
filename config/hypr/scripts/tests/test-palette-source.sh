#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   Tests the resolution order in WallustConfig.sh.
#
#   wallust is the default and butterpal is opt-in. butterpal is not installed
#   by default, so resolving to it whenever it happens to be on PATH made the
#   source depend on the machine rather than on the choice.
#
#   Each case runs in its own bash with its own environment and prints the
#   resolved palette_source, so nothing leaks between them.
# No `set -e`: the assertion helpers return non-zero on failure, and exiting on
# the first one would hide every later check in the run.
set -uo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"

CONFIG="$SCRIPT_DIR/WallustConfig.sh"
WORK="$(mktemp -d)"
trap 'rm -rf -- "$WORK"' EXIT

for choice in wallust butterpal; do
  mkdir -p "$WORK/state-$choice/hypr"
  printf '%s\n' "$choice" >"$WORK/state-$choice/hypr/palette_source"
done
mkdir -p "$WORK/emptybin"
# A fake butterpal, so a case that resolves to it does not depend on whether the
# host has butterpal installed. The resolver only checks that it is on PATH, and
# the extraction itself is not what this suite is about.
mkdir -p "$WORK/bin"
printf '#!/usr/bin/env bash\nexit 0\n' >"$WORK/bin/butterpal"
chmod +x "$WORK/bin/butterpal"

# check <label> <expected> <command...>
check() {
  local label="$1" expected="$2"
  shift 2
  local got
  # $BASH, not /bin/bash: one case runs with a stripped PATH, and NixOS has
  # no /bin/bash at all. The absolute path of the bash already running this
  # test works either way.
  got="$("$@" "$BASH" -c ". '$CONFIG' >/dev/null 2>&1; printf '%s' \"\$palette_source\"")"
  assert_eq "$label" "$expected" "$got"
}

check "no environment, no state file" wallust \
  env -u KOOLDOTS_PALETTE_SOURCE XDG_STATE_HOME="$WORK/state-none"
check "state file says wallust" wallust \
  env -u KOOLDOTS_PALETTE_SOURCE XDG_STATE_HOME="$WORK/state-wallust"
check "state file says butterpal" butterpal \
  env -u KOOLDOTS_PALETTE_SOURCE PATH="$WORK/bin:$PATH" XDG_STATE_HOME="$WORK/state-butterpal"
check "the environment beats the state file" butterpal \
  env KOOLDOTS_PALETTE_SOURCE=butterpal PATH="$WORK/bin:$PATH" XDG_STATE_HOME="$WORK/state-wallust"
check "an unrecognised value falls back" wallust \
  env KOOLDOTS_PALETTE_SOURCE=nonsense XDG_STATE_HOME="$WORK/state-none"
check "butterpal chosen but not on PATH" wallust \
  env -u KOOLDOTS_PALETTE_SOURCE PATH="$WORK/emptybin" XDG_STATE_HOME="$WORK/state-butterpal"

WALLUST_DIR="$SCRIPT_DIR/../wallust"
if command -v python3 >/dev/null 2>&1 && [ -d "$WALLUST_DIR" ]; then
  it "wallust TOML configs parse cleanly and v3/v4 templates match"
  if WALLUST_DIR="$WALLUST_DIR" python3 - <<'PY'; then
import os, re, sys, tomllib

wallust_dir = os.environ["WALLUST_DIR"]
templates_dir = os.path.join(wallust_dir, "templates")

parsed = {}
for name in ("wallust.toml", "wallust-v4.toml", "wallust-kitty.toml", "wallust-kitty-v4.toml"):
    path = os.path.join(wallust_dir, name)
    with open(path, "rb") as f:
        parsed[name] = tomllib.load(f)

v3_tpl = parsed["wallust.toml"].get("templates", {})
v4_tpl = parsed["wallust-v4.toml"].get("templates", {})
if v3_tpl != v4_tpl:
    print(f"Mismatch between wallust.toml and wallust-v4.toml templates: {set(v3_tpl) ^ set(v4_tpl)}", file=sys.stderr)
    for k in sorted(set(v3_tpl) | set(v4_tpl)):
        if v3_tpl.get(k) != v4_tpl.get(k):
            print(f"  {k}: v3={v3_tpl.get(k)} vs v4={v4_tpl.get(k)}", file=sys.stderr)
    sys.exit(1)

if "superfile" not in v3_tpl or v3_tpl["superfile"].get("template") != "colors-superfile.toml":
    print("superfile template missing or misconfigured", file=sys.stderr)
    sys.exit(1)

for key, entry in v3_tpl.items():
    tpl_file = os.path.join(templates_dir, entry["template"])
    if not os.path.isfile(tpl_file):
        print(f"Missing template file for {key}: {tpl_file}", file=sys.stderr)
        sys.exit(1)
    if tpl_file.endswith(".toml"):
        with open(tpl_file, "r", encoding="utf-8") as f:
            rendered = re.sub(r"\{\{[^}]+\}\}", "#112233", f.read())
        tomllib.loads(rendered)

superfile_cfg = os.path.join(wallust_dir, "..", "..", "superfile", "config.toml")
if os.path.isfile(superfile_cfg):
    with open(superfile_cfg, "rb") as f:
        sf = tomllib.load(f)
    if sf.get("theme") != "wallust":
        print(f"Expected superfile config.toml theme='wallust', got {sf.get('theme')!r}", file=sys.stderr)
        sys.exit(1)
PY
    pass_msg
  else
    fail "wallust TOML validation failed"
  fi
fi

summary "test-palette-source"
