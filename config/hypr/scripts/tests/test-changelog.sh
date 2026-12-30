#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Purpose:
#   `CHANGELOG.md` is the short log: one line per change, then at most an
#   Issue or PR link and a contributor credit. `docs/Detailed.Changelog.md` is
#   the long log: the same changes with the detail behind each line, which is
#   what this repository used to keep in `CHANGELOG.md` alone.
#
#   What is checked here is that the short log stays short, that no reference
#   was dropped on the way in, and that both files carry the same versions.
#   Both files are repo-only, so an installed copy reports one clean check.
# No `set -e`: the assertion helpers return non-zero on failure, and exiting on
# the first one would hide every later check in the run.
set -uo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib_test.sh
source "$HERE/lib_test.sh"

ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd)"
SHORT="$ROOT/CHANGELOG.md"
LONG="$ROOT/docs/Detailed.Changelog.md"
# The guideline is ~80 characters so a pasted line does not wrap. The bound is
# looser here because the file reference pushes many otherwise short summaries
# past it, and rewriting those summaries would change text that is not about the
# shape.
MAX_LINE=120

if [ ! -f "$SHORT" ] || [ ! -f "$LONG" ]; then
  it "the changelogs are not present here (repo-only test)"
  pass_msg
  summary "test-changelog"
  exit 0
fi

# --- both files carry the same versions -------------------------------------
it "every version in the short log is in the detailed log"
missing=""
while IFS= read -r heading; do
  [ -n "$heading" ] || continue
  grep -qF -- "$heading" "$LONG" || missing="$missing $heading"
done < <(grep -E '^## v' "$SHORT")
if [ -z "$missing" ]; then pass_msg; else fail "not in $LONG:$missing"; fi

it "the versions are in the same order in both files"
short_versions="$(grep -E '^## v' "$SHORT" | tr '\n' '|')"
long_versions="$(grep -E '^## v' "$LONG" | tr '\n' '|')"
if [ "$short_versions" = "$long_versions" ]; then pass_msg
else fail "the version order differs between the two files"; fi

# --- every reference survives the condensation ------------------------------
it "every Issue and PR link in the short log is in the detailed log"
missing=""
while IFS= read -r url; do
  [ -n "$url" ] || continue
  grep -qF -- "$url" "$LONG" || missing="$missing $url"
done < <(grep -oE 'https://github\.com/LinuxBeginnings/Hyprland-Dots/(issues|pull)/[0-9]+' "$SHORT" | sort -u)
if [ -z "$missing" ]; then pass_msg; else fail "not in $LONG:$missing"; fi

# --- the short log stays short ----------------------------------------------
it "no nested bullet is anything but a reference or a credit"
# A nested bullet is allowed when it names an issue or a PR, or when it credits
# someone. Anything else is the explanatory detail this file is meant to keep
# out, so it belongs in docs/Detailed.Changelog.md.
REFS='^[0-9]+:  - (Issue: |PR: |Thanks|Thank |Credit|Adapted from|Based on|Code provided|Found by|Taken from|User |Thx )'
bad="$(grep -nE '^  - ' "$SHORT" | grep -vE "$REFS" | grep -v 'http' || true)"
if [ -z "$bad" ]; then pass_msg; else fail "detail left in the short log:$(printf '\n%s' "$bad")"; fi

it "no line in the short log is longer than $MAX_LINE characters"
longest="$(awk -v max=0 '
  { if (length($0) > max) { max = length($0); line = NR } }
  END { printf "%d %d", max, line }
' "$SHORT")"
if [ "${longest%% *}" -le "$MAX_LINE" ]; then pass_msg
else fail "line ${longest##* } is ${longest%% *} characters"; fi

it "the short log points at the detailed log"
assert_contains "$SHORT" 'docs/Detailed.Changelog.md' "no pointer to the detailed log"

summary "test-changelog"
