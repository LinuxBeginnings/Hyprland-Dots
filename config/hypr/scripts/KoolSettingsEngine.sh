#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Unified settings backend engine for KoolDots Control Center.
# Manages UserConfigs files, validation, backup/revert, error logging, and Hyprland reloads.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="${KOOLDOTS_SCRIPTS_DIR:-$SCRIPT_DIR}"
# Companion parser/renderer. Keeps the Lua-table work in one place and needs
# only python3, which the engine already depends on.
ENGINE_PY="${KOOLDOTS_ENGINE_PY:-$SCRIPT_DIR/KoolSettingsEngine.py}"

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
HYPR_DIR="${KOOLDOTS_HYPR_DIR:-$CONFIG_HOME/hypr}"
USER_CONFIGS="${KOOLDOTS_USER_CONFIGS:-$HYPR_DIR/UserConfigs}"
SYSTEM_CONFIGS="${KOOLDOTS_SYSTEM_CONFIGS:-$HYPR_DIR/configs}"
WAYBAR_DIR="${KOOLDOTS_WAYBAR_DIR:-$HYPR_DIR/waybar}"
WAYBAR_CONFIGS="${KOOLDOTS_WAYBAR_CONFIGS:-$WAYBAR_DIR/configs}"
ANIMATIONS_DIR="${KOOLDOTS_ANIMATIONS_DIR:-$HYPR_DIR/animations}"

# Fallback to repo directories if running uninstalled from a repository checkout
if [[ ! -d "$USER_CONFIGS" && -d "$SCRIPT_DIR/../UserConfigs" ]]; then
  USER_CONFIGS="$(cd "$SCRIPT_DIR/../UserConfigs" && pwd)"
fi
if [[ ! -d "$SYSTEM_CONFIGS" && -d "$SCRIPT_DIR/../configs" ]]; then
  SYSTEM_CONFIGS="$(cd "$SCRIPT_DIR/../configs" && pwd)"
fi
if [[ ! -d "$WAYBAR_CONFIGS" && -d "$SCRIPT_DIR/../waybar/configs" ]]; then
  WAYBAR_CONFIGS="$(cd "$SCRIPT_DIR/../waybar/configs" && pwd)"
fi
if [[ ! -d "$WAYBAR_DIR" && -d "$SCRIPT_DIR/../waybar" ]]; then
  WAYBAR_DIR="$(cd "$SCRIPT_DIR/../waybar" && pwd)"
fi
if [[ ! -d "$ANIMATIONS_DIR" && -d "$SCRIPT_DIR/../animations" ]]; then
  ANIMATIONS_DIR="$(cd "$SCRIPT_DIR/../animations" && pwd)"
fi
if [[ ! -d "$HYPR_DIR" && -d "$SCRIPT_DIR/.." ]]; then
  HYPR_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
fi

BACKUP_DIR="${KOOLDOTS_BACKUP_DIR:-${STATE_HOME}/hypr/backups}"
ERROR_LOG="${KOOLDOTS_ERROR_LOG:-${STATE_HOME}/hypr/kooldots-settings-errors.log}"

mkdir -p "$BACKUP_DIR" "$(dirname "$ERROR_LOG")"

# ------------------------------------------------------------------------------
# Logging & Error Handling
# ------------------------------------------------------------------------------
log_error() {
  local target_file="${1:-unknown}"
  local step="${2:-validation}"
  local error_msg="${3:-unknown error}"
  local snippet="${4:-}"
  local timestamp
  timestamp="$(date '+%Y-%m-%d %H:%M:%S')"

  {
    echo "================================================================================"
    echo "TIMESTAMP: $timestamp"
    echo "FILE:      $target_file"
    echo "STEP:      $step"
    echo "ERROR:     $error_msg"
    if [[ -n "$snippet" ]]; then
      echo "SNIPPET:"
      echo "$snippet"
    fi
    echo "ENVIRONMENT: KoolDots (Hyprland 0.57+)"
    echo "================================================================================"
  } >> "$ERROR_LOG"
}

copy_latest_error() {
  if [[ ! -f "$ERROR_LOG" || ! -s "$ERROR_LOG" ]]; then
    echo "No errors recorded in error log." >&2
    return 1
  fi

  # Extract the last error block
  local last_entry
  last_entry=$(awk '/^===/{block=""; next} {block = block "\n" $0} END {print block}' "$ERROR_LOG")
  if [[ -z "$last_entry" ]]; then
    last_entry="$(tail -n 30 "$ERROR_LOG")"
  fi

  if command -v wl-copy >/dev/null 2>&1; then
    printf '%s\n' "$last_entry" | wl-copy
    printf '{"copied": true, "message": "Latest error copied to clipboard"}\n'
  else
    printf '%s\n' "$last_entry"
  fi
}

# ------------------------------------------------------------------------------
# Backup & Revert Operations
# ------------------------------------------------------------------------------
create_backup() {
  local target_file="$1"
  [[ -f "$target_file" ]] || return 0

  local base_name
  base_name="$(basename "$target_file")"
  local timestamp
  timestamp="$(date '+%Y%m%d-%H%M%S')"

  mkdir -p "$BACKUP_DIR"
  cp -f "$target_file" "${BACKUP_DIR}/${base_name}.${timestamp}.bak"
  cp -f "$target_file" "${target_file}.bak"
}

revert_file() {
  local target_file="$1"
  local base_name
  base_name="$(basename "$target_file")"

  # Find newest backup in BACKUP_DIR, or fallback to .bak
  local newest_backup=""
  if [[ -d "$BACKUP_DIR" ]]; then
    newest_backup=$(find "$BACKUP_DIR" -maxdepth 1 -name "${base_name}.*.bak" 2>/dev/null | sort -r | head -n 1)
  fi

  if [[ -z "$newest_backup" && -f "${target_file}.bak" ]]; then
    newest_backup="${target_file}.bak"
  fi

  if [[ -n "$newest_backup" && -f "$newest_backup" ]]; then
    cp -f "$newest_backup" "$target_file"
    if [[ "$base_name" == "user_animations.lua" ]]; then
      rm -f "$USER_CONFIGS/.current_animation"
    fi
    reload_hyprland
    printf '{"reverted": true, "file": "%s", "source": "%s"}\n' "$target_file" "$newest_backup"
    return 0
  else
    log_error "$target_file" "revert" "No backup file found to restore from"
    printf '{"reverted": false, "error": "No backup found"}\n'
    return 1
  fi
}

reload_hyprland() {
  if command -v hyprctl >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || true
  fi
}

# ------------------------------------------------------------------------------
# Pre-Flight Validation
# ------------------------------------------------------------------------------
validate_lua_syntax() {
  local file_or_snippet="$1"
  local is_file=0
  local tmp_file=""

  if [[ -f "$file_or_snippet" ]]; then
    is_file=1
    tmp_file="$file_or_snippet"
  else
    tmp_file=$(mktemp --suffix=.lua)
    printf '%s\n' "$file_or_snippet" > "$tmp_file"
  fi

  local err_out=""
  if command -v luac >/dev/null 2>&1; then
    if err_out=$(luac -p "$tmp_file" 2>&1); then
      [[ $is_file -eq 0 ]] && rm -f "$tmp_file"
      return 0
    else
      [[ $is_file -eq 0 ]] && rm -f "$tmp_file"
      log_error "$file_or_snippet" "lua_syntax" "$err_out"
      printf '%s\n' "$err_out"
      return 1
    fi
  else
    # Fallback to python luaparser if luac is absent
    [[ $is_file -eq 0 ]] && rm -f "$tmp_file"
    return 0
  fi
}

# ------------------------------------------------------------------------------
# Command: get-system-info
# ------------------------------------------------------------------------------
# System info, including the distro identity the Home screen logo is chosen
# from. The parsing lives in the Python companion so the distro-to-glyph map
# is defined in exactly one place.
get_system_info() {
  if [ ! -f "$ENGINE_PY" ]; then
    printf '{"dots_version": "unknown", "hyprland_version": "unknown", "distro": "Linux", "distro_id": "unknown", "distro_icon": "", "kernel": "unknown", "session_type": "wayland", "signature": "default"}\n'
    return 0
  fi
  run_engine_py info
}

# ------------------------------------------------------------------------------
# Command: list-keybinds
# ------------------------------------------------------------------------------
list_keybinds() {
  local user_file="$USER_CONFIGS/user_keybinds.lua"
  local sys_file="$SYSTEM_CONFIGS/system_keybinds.lua"
  local cache_file="${XDG_RUNTIME_DIR:-/tmp}/kooldots-keybinds.txt"

  python3 - "$user_file" "$sys_file" "$cache_file" << 'EOF'
import sys, os, re, json

user_path = sys.argv[1]
sys_path = sys.argv[2]
cache_path = sys.argv[3]

binds = []
seen_chords = set()

# Helper to normalize chord
def norm_chord(mods, key):
    m = mods.strip().upper()
    k = key.strip()
    if m:
        parts = re.split(r'\s+', m)
        return "+".join(parts) + "+" + k
    return k

# 1. Parse user_keybinds.lua
if os.path.isfile(user_path):
    with open(user_path, 'r', encoding='utf-8') as f:
        content = f.read()

    # Find unbind calls
    for m in re.finditer(r'unbind\s*\(\s*["\']([^"\']*)["\']\s*,\s*["\']([^"\']*)["\']\s*\)', content):
        chord = norm_chord(m.group(1), m.group(2))
        binds.append({
            'chord': chord,
            'mods': m.group(1).strip().upper(),
            'key': m.group(2).strip(),
            'action_type': 'unbind',
            'action': 'unbound',
            'description': 'Explicitly unbound in UserConfigs',
            'source': 'user',
            'active': False,
            'is_unbind': True
        })
        seen_chords.add(chord)

    # Find bind calls: bind("MODS", "KEY", action, { description = "..." })
    bind_pattern = re.compile(
        r'bind\s*\(\s*["\']([^"\']*)["\']\s*,\s*["\']([^"\']*)["\']\s*,\s*([^,]+?)(?:,\s*\{([^}]*)\})?\s*\)',
        re.DOTALL
    )
    for m in bind_pattern.finditer(content):
        mods = m.group(1).strip().upper()
        key = m.group(2).strip()
        action_raw = m.group(3).strip()
        opts_raw = m.group(4) or ""

        desc = ""
        dm = re.search(r'description\s*=\s*["\']([^"\']+)["\']', opts_raw)
        if dm:
            desc = dm.group(1)

        action_type = "exec" if "exec_cmd" in action_raw else ("dispatch" if "dispatch" in action_raw else "custom")
        chord = norm_chord(mods, key)

        binds.append({
            'chord': chord,
            'mods': mods,
            'key': key,
            'action_type': action_type,
            'action': action_raw,
            'description': desc,
            'source': 'user',
            'active': True,
            'is_unbind': False
        })
        seen_chords.add(chord)

# 2. Parse system_keybinds.lua or live cache for system binds
if os.path.isfile(sys_path):
    with open(sys_path, 'r', encoding='utf-8') as f:
        sys_content = f.read()

    bind_pattern = re.compile(
        r'bind\s*\(\s*["\']([^"\']*)["\']\s*,\s*["\']([^"\']*)["\']\s*,\s*([^,]+?)(?:,\s*\{([^}]*)\})?\s*\)',
        re.DOTALL
    )
    for m in bind_pattern.finditer(sys_content):
        mods = m.group(1).strip().upper()
        key = m.group(2).strip()
        chord = norm_chord(mods, key)

        if chord in seen_chords:
            continue

        action_raw = m.group(3).strip()
        opts_raw = m.group(4) or ""
        desc = ""
        dm = re.search(r'description\s*=\s*["\']([^"\']+)["\']', opts_raw)
        if dm:
            desc = dm.group(1)

        action_type = "exec" if "exec_cmd" in action_raw else ("dispatch" if "dispatch" in action_raw else "custom")

        binds.append({
            'chord': chord,
            'mods': mods,
            'key': key,
            'action_type': action_type,
            'action': action_raw,
            'description': desc,
            'source': 'system',
            'active': True,
            'is_unbind': False
        })
        seen_chords.add(chord)

print(json.dumps(binds))
EOF
}

# ------------------------------------------------------------------------------
# Command: validate-keybinds
# ------------------------------------------------------------------------------
validate_keybinds() {
  local user_file="$USER_CONFIGS/user_keybinds.lua"
  if [[ ! -f "$user_file" ]]; then
    printf '{"valid": true}\n'
    return 0
  fi

  local err_out=""
  if ! err_out=$(luac -p "$user_file" 2>&1); then
    log_error "$user_file" "syntax" "$err_out"
    python3 - "$err_out" << 'EOF'
import sys, json
err = sys.argv[1] if len(sys.argv) > 1 else "Syntax error"
print(json.dumps({'valid': False, 'error': err.strip(), 'type': 'syntax'}))
EOF
    return 1
  fi

  # Check duplicate active chords
  local dup_json
  dup_json=$(python3 - "$user_file" << 'EOF'
import sys, re, json

with open(sys.argv[1], 'r', encoding='utf-8') as f:
    text = f.read()

chords = {}
duplicates = []

for m in re.finditer(r'bind\s*\(\s*["\']([^"\']*)["\']\s*,\s*["\']([^"\']*)["\']', text):
    mods = m.group(1).strip().upper()
    key = m.group(2).strip()
    chord = (mods + "+" if mods else "") + key
    if chord in chords:
        duplicates.append(chord)
    chords[chord] = True

if duplicates:
    print(json.dumps({'valid': False, 'error': f"Duplicate key combinations defined: {', '.join(duplicates)}", 'type': 'duplicate'}))
else:
    print(json.dumps({'valid': True}))
EOF
)
  printf '%s\n' "$dup_json"
}

# ------------------------------------------------------------------------------
# Command: apply-keybind
# ------------------------------------------------------------------------------
apply_keybind() {
  local mods="${1:-}"
  local key="${2:-}"
  local action_type="${3:-exec}"
  local action_val="${4:-}"
  local desc="${5:-}"
  local orig_mods="${6:-}"
  local orig_key="${7:-}"

  local user_file="$USER_CONFIGS/user_keybinds.lua"
  [[ -f "$user_file" ]] || return 1

  # Construct Lua bind statement
  local bind_call=""
  local clean_desc
  clean_desc=$(printf '%s' "$desc" | tr -d '"')

  if [[ "$action_type" == "dispatch" ]]; then
    bind_call="bind(\"$mods\", \"$key\", dispatch(\"$action_val\"), { description = \"$clean_desc\" })"
  elif [[ "$action_type" == "exec" ]]; then
    bind_call="bind(\"$mods\", \"$key\", exec_cmd(\"$action_val\"), { description = \"$clean_desc\" })"
  else
    bind_call="bind(\"$mods\", \"$key\", $action_val, { description = \"$clean_desc\" })"
  fi

  create_backup "$user_file"

  # If remapping from an original chord, add unbind
  local unbind_call=""
  if [[ -n "$orig_key" && ( "$orig_mods" != "$mods" || "$orig_key" != "$key" ) ]]; then
    unbind_call="unbind(\"$orig_mods\", \"$orig_key\")\n"
  fi

  # Append to user_keybinds.lua
  printf "\n%b%s\n" "$unbind_call" "$bind_call" >> "$user_file"

  # Validate
  local val_res
  val_res=$(validate_keybinds)
  if [[ "$val_res" == *'"valid": false'* || "$val_res" == *'"valid":false'* ]]; then
    revert_file "$user_file"
    printf '%s\n' "$val_res"
    return 1
  fi

  reload_hyprland
  printf '{"applied": true, "chord": "%s+%s"}\n' "$mods" "$key"
}
# ------------------------------------------------------------------------------
# Command: list-window-rules & layer-rules
# ------------------------------------------------------------------------------
list_window_rules() {
  local user_file="$USER_CONFIGS/user_window_rules.lua"
  local sys_file="$HYPR_DIR/lua/window_rules.lua"
  if [[ ! -f "$sys_file" && -f "$SCRIPT_DIR/../lua/window_rules.lua" ]]; then
    sys_file="$SCRIPT_DIR/../lua/window_rules.lua"
  fi

  local user_layer_file="$USER_CONFIGS/user_layer_rules.lua"
  local sys_layer_file="$HYPR_DIR/lua/layer_rules.lua"
  if [[ ! -f "$sys_layer_file" && -f "$SCRIPT_DIR/../lua/layer_rules.lua" ]]; then
    sys_layer_file="$SCRIPT_DIR/../lua/layer_rules.lua"
  fi

  python3 - "$user_file" "$sys_file" "$user_layer_file" "$sys_layer_file" << 'EOF'
import sys, os, re, json

user_path = sys.argv[1]
sys_path = sys.argv[2]
user_layer_path = sys.argv[3]
sys_layer_path = sys.argv[4]

rules = []

def parse_window_rules_file(path, source_tag):
    if not os.path.isfile(path):
        return []
    with open(path, 'r', encoding='utf-8') as f:
        text = f.read()

    results = []
    # Match apply_window_rule({ ... })
    pattern = re.compile(r'apply_window_rule\s*\(\s*\{([^}]+(?:\{[^}]*\}[^}]+)*)\}\s*\)', re.DOTALL)
    for m in pattern.finditer(text):
        body = m.group(1)
        name_m = re.search(r'name\s*=\s*["\']([^"\']+)["\']', body)
        name = name_m.group(1) if name_m else "unnamed_rule"

        # match criteria
        match_obj = {}
        match_block = re.search(r'match\s*=\s*\{([^}]+)\}', body)
        if match_block:
            mb = match_block.group(1)
            for k in ['class', 'title', 'initial_class', 'initial_title', 'tag']:
                km = re.search(rf'{k}\s*=\\s*["\']([^"\']+)["\']', mb)
                if km:
                    match_obj[k] = km.group(1)

        # actions
        actions = {}
        for prop in ['float', 'center', 'pin', 'no_blur', 'no_initial_focus']:
            if re.search(rf'\b{prop}\s*=\s*true', body):
                actions[prop] = True
            elif re.search(rf'\b{prop}\s*=\s*false', body):
                actions[prop] = False

        for prop in ['size', 'move', 'workspace', 'opacity', 'tag', 'idle_inhibit']:
            pm = re.search(rf'\b{prop}\s*=\s*["\']([^"\']+)["\']', body)
            if pm:
                actions[prop] = pm.group(1)

        results.append({
            'name': name,
            'rule_type': 'window',
            'source': source_tag,
            'enabled': True,
            'match': match_obj,
            'actions': actions,
            'raw': m.group(0)
        })
    return results

def parse_layer_rules_file(path, source_tag):
    if not os.path.isfile(path):
        return []
    with open(path, 'r', encoding='utf-8') as f:
        text = f.read()

    results = []
    # Match apply_layer_rule({ ... })
    pattern = re.compile(r'apply_layer_rule\s*\(\s*\{([^}]+(?:\{[^}]*\}[^}]+)*)\}\s*\)', re.DOTALL)
    for m in pattern.finditer(text):
        body = m.group(1)
        name_m = re.search(r'name\s*=\s*["\']([^"\']+)["\']', body)
        name = name_m.group(1) if name_m else "unnamed_layer_rule"

        match_obj = {}
        match_block = re.search(r'match\s*=\s*\{([^}]+)\}', body)
        if match_block:
            mb = match_block.group(1)
            km = re.search(r'namespace\s*=\s*["\']([^"\']+)["\']', mb)
            if km:
                match_obj['namespace'] = km.group(1)

        actions = {}
        for prop in ['blur', 'dim_around', 'xray', 'no_anim']:
            if re.search(rf'\b{prop}\s*=\s*true', body):
                actions[prop] = True
            elif re.search(rf'\b{prop}\s*=\s*false', body):
                actions[prop] = False

        for prop in ['ignore_alpha', 'animation']:
            pm = re.search(rf'\b{prop}\s*=\s*([0-9.]+|["\'][^"\']+["\'])', body)
            if pm:
                val = pm.group(1).strip('"\'')
                actions[prop] = val

        results.append({
            'name': name,
            'rule_type': 'layer',
            'source': source_tag,
            'enabled': True,
            'match': match_obj,
            'actions': actions,
            'raw': m.group(0)
        })
    return results

rules.extend(parse_window_rules_file(user_path, 'user'))
rules.extend(parse_window_rules_file(sys_path, 'system'))
rules.extend(parse_layer_rules_file(user_layer_path, 'user'))
rules.extend(parse_layer_rules_file(sys_layer_path, 'system'))

print(json.dumps(rules))
EOF
}

# ------------------------------------------------------------------------------
# Command: apply-window-rule & apply-layer-rule
# ------------------------------------------------------------------------------
apply_window_rule() {
  local name="$1"
  local match_json="$2"
  local actions_json="$3"

  local user_file="$USER_CONFIGS/user_window_rules.lua"
  [[ -f "$user_file" ]] || return 1

  create_backup "$user_file"

  # Generate Lua rule with Python
  local lua_rule
  lua_rule=$(python3 - "$name" "$match_json" "$actions_json" << 'EOF'
import sys, json

name = sys.argv[1]
match_data = json.loads(sys.argv[2])
actions_data = json.loads(sys.argv[3])

lines = []
lines.append("apply_window_rule({")
lines.append(f'  name = "{name}",')
lines.append("  match = {")
for k, v in match_data.items():
    if v:
        lines.append(f'    {k} = "{v}",')
lines.append("  },")

for k, v in actions_data.items():
    if isinstance(v, bool):
        lines.append(f"  {k} = {'true' if v else 'false'},")
    elif v:
        lines.append(f'  {k} = "{v}",')

lines.append("})")
print("\n".join(lines))
EOF
)

  printf "\n%s\n" "$lua_rule" >> "$user_file"

  # Validate
  if ! validate_lua_syntax "$user_file" >/dev/null 2>&1; then
    revert_file "$user_file"
    printf '{"applied": false, "error": "Lua syntax validation failed"}\n'
    return 1
  fi

  reload_hyprland
  printf '{"applied": true, "name": "%s", "rule_type": "window"}\n' "$name"
}

apply_layer_rule() {
  local name="$1"
  local match_json="$2"
  local actions_json="$3"

  local user_file="$USER_CONFIGS/user_layer_rules.lua"
  [[ -f "$user_file" ]] || return 1

  create_backup "$user_file"

  local lua_rule
  lua_rule=$(python3 - "$name" "$match_json" "$actions_json" << 'EOF'
import sys, json

name = sys.argv[1]
match_data = json.loads(sys.argv[2])
actions_data = json.loads(sys.argv[3])

lines = []
lines.append("apply_layer_rule({")
lines.append(f'  name = "{name}",')
lines.append("  match = {")
ns = match_data.get("namespace", "")
if ns:
    lines.append(f'    namespace = "{ns}",')
lines.append("  },")

for k, v in actions_data.items():
    if isinstance(v, bool):
        lines.append(f"  {k} = {'true' if v else 'false'},")
    elif v:
        if k == "ignore_alpha":
            lines.append(f"  {k} = {v},")
        else:
            lines.append(f'  {k} = "{v}",')

lines.append("})")
print("\n".join(lines))
EOF
)

  printf "\n%s\n" "$lua_rule" >> "$user_file"

  if ! validate_lua_syntax "$user_file" >/dev/null 2>&1; then
    revert_file "$user_file"
    printf '{"applied": false, "error": "Lua syntax validation failed"}\n'
    return 1
  fi

  reload_hyprland
  printf '{"applied": true, "name": "%s", "rule_type": "layer"}\n' "$name"
}

delete_layer_rule() {
  local name="${1:-}"
  local rendered
  if ! rendered=$(run_engine_py delete-layer-rule "$name"); then
    json_error "failed to delete layer rule"
    return 1
  fi
  _install_rendered "$rendered"
}

# ------------------------------------------------------------------------------
# Command: list-startup
# ------------------------------------------------------------------------------
list_startup() {
  local user_file="$USER_CONFIGS/user_startup.lua"
  [[ -f "$user_file" ]] || { echo "[]"; return 0; }

  python3 - "$user_file" << 'EOF'
import sys, re, json

with open(sys.argv[1], 'r', encoding='utf-8') as f:
    text = f.read()

commands = []
# Find startup_commands table block
match = re.search(r'startup_commands\s*=\s*\{([^}]+)\}', text)
if match:
    for line in match.group(1).splitlines():
        line = line.strip()
        if not line:
            continue
        enabled = not line.startswith('--')
        cleaned = re.sub(r'^(?:--|\s)+', '', line)
        cleaned = re.sub(r'^["\']', '', cleaned)
        cleaned = re.sub(r'["\']?,?\s*$', '', cleaned)
        if cleaned:
            commands.append({
                'command': cleaned,
                'enabled': enabled
            })

print(json.dumps(commands))
EOF
}

# ------------------------------------------------------------------------------
# Command: get-toggles & set-toggle
# ------------------------------------------------------------------------------
get_toggles() {
  local weather="metric"
  local user_env="$USER_CONFIGS/user_env.lua"
  if [[ -f "$user_env" ]]; then
    local w
    w=$(awk -F'[,()]' '/^[[:space:]]*hl\.env/ && /WEATHER_UNITS/ { val=$3; gsub(/[^a-zA-Z0-9_-]/, "", val); print val }' "$user_env" | tail -n1)
    [[ -n "$w" ]] && weather="$w"
  fi

  local wobble="false"
  if [[ -x "$SCRIPTS_DIR/ToggleWobble.sh" ]]; then
    local wst
    wst=$("$SCRIPTS_DIR/ToggleWobble.sh" --status 2>/dev/null || echo "Disabled")
    [[ "$wst" =~ [Ee]nabled ]] && wobble="true"
  fi

  python3 -c "
import json
print(json.dumps({
    'weather_units': '''$weather'''.strip(),
    'wobble_enabled': '''$wobble''' == 'true'
}))
"
}

toggle_nag() {
  local name="$1"
  local rendered rendered_out
  if ! rendered=$(run_engine_py toggle-nag "$name"); then
    printf '{"toggled": false, "error": "Settings engine failed"}\n'
    return 1
  fi
  if rendered_out=$(_install_rendered "$rendered"); then
    printf '{"toggled": true, "name": "%s"}\n' "$name"
  else
    printf '{"toggled": false, "error": "Could not save the toggle"}\n'
  fi
}

toggle_launcher_swap() {
  local rendered rendered_out
  if ! rendered=$(run_engine_py toggle-launcher); then
    printf '{"toggled": false, "error": "Settings engine failed"}\n'
    return 1
  fi
  if rendered_out=$(_install_rendered "$rendered"); then
    printf '{"toggled": true, "name": "app_launcher"}\n'
  else
    printf '{"toggled": false, "error": "Could not update user_keybinds.lua"}\n'
  fi
}

set_toggle() {
  local name="$1"
  local val="${2:-}"

  case "$name" in
    weather)
      if [[ -x "$SCRIPTS_DIR/Toggle-weather-waybar-units.sh" ]]; then
        "$SCRIPTS_DIR/Toggle-weather-waybar-units.sh" >/dev/null 2>&1
        printf '{"toggled": true, "name": "weather"}\n'
      fi
      ;;
    clock)
      if [[ -x "$SCRIPTS_DIR/ToggleWaybarTime.sh" ]]; then
        "$SCRIPTS_DIR/ToggleWaybarTime.sh" >/dev/null 2>&1
        printf '{"toggled": true, "name": "clock"}\n'
      fi
      ;;
    game_mode)
      if [[ -x "$SCRIPTS_DIR/GameMode.sh" ]]; then
        "$SCRIPTS_DIR/GameMode.sh" >/dev/null 2>&1
        printf '{"toggled": true, "name": "game_mode"}\n'
      fi
      ;;
    wobble)
      if [[ -x "$SCRIPTS_DIR/ToggleWobble.sh" ]]; then
        "$SCRIPTS_DIR/ToggleWobble.sh" >/dev/null 2>&1
        printf '{"toggled": true, "name": "wobble"}\n'
      fi
      ;;
    autorotate)
      if [[ -x "$SCRIPTS_DIR/AutoRotateToggle.sh" ]]; then
        if "$SCRIPTS_DIR/AutoRotateToggle.sh" toggle >/dev/null 2>&1; then
          printf '{"toggled": true, "name": "autorotate"}\n'
        else
          printf '{"toggled": false, "error": "Auto-rotation is not enabled on this computer"}\n'
        fi
      fi
      ;;
    update_news)
      toggle_nag "update_news"
      ;;
    donation_nag)
      toggle_nag "donation_nag"
      ;;
    app_launcher)
      toggle_launcher_swap
      ;;
    kitty_theme)
      if [[ -n "$val" ]]; then
        apply_terminal_theme "kitty" "$val"
      fi
      ;;
    ghostty_theme)
      if [[ -n "$val" ]]; then
        apply_terminal_theme "ghostty" "$val"
      fi
      ;;
    witty_theme)
      if [[ -n "$val" ]]; then
        apply_terminal_theme "witty" "$val"
      fi
      ;;
    foot_theme)
      if [[ -n "$val" ]]; then
        apply_terminal_theme "foot" "$val"
      fi
      ;;
    superfile_theme)
      if [[ -n "$val" ]]; then
        apply_terminal_theme "superfile" "$val"
      fi
      ;;
    foot_server)
      foot_server_ctl "${val:-status}"
      ;;
    zsh_theme)
      if [[ -n "$val" ]]; then
        apply_terminal_theme "zsh" "$val"
      fi
      ;;
    rofi_theme)
      if [[ -n "$val" ]]; then
        apply_terminal_theme "rofi" "$val"
      fi
      ;;
    global_theme)
      if [[ -n "$val" ]]; then
        apply_terminal_theme "global" "$val"
      fi
      ;;
    *)
      printf '{"toggled": false, "error": "Unknown toggle"}\n'
      ;;
  esac
}

# ------------------------------------------------------------------------------
# Command: list-terminal-themes & apply-terminal-theme
# ------------------------------------------------------------------------------
list_terminal_themes() {
  local term="${1:-}"
  local script_file=""
  case "$term" in
    kitty)
      script_file="$SCRIPTS_DIR/Kitty_themes.sh"
      ;;
    ghostty)
      script_file="$SCRIPTS_DIR/Ghostty_themes.sh"
      ;;
    witty)
      script_file="$SCRIPTS_DIR/Witty_themes.sh"
      ;;
    foot)
      script_file="$SCRIPTS_DIR/Foot_themes.sh"
      ;;
    superfile)
      script_file="$SCRIPTS_DIR/Superfile_themes.sh"
      ;;
    zsh)
      script_file="$SCRIPTS_DIR/ZshChangeTheme.sh"
      ;;
    rofi)
      script_file="$SCRIPTS_DIR/RofiThemeSelector.sh"
      ;;
    global)
      script_file="$SCRIPTS_DIR/ThemeChanger.sh"
      ;;
    *)
      printf '{"error": "Unknown terminal: %s"}\n' "$term"
      return 1
      ;;
  esac

  if [[ ! -x "$script_file" && -f "$script_file" ]]; then
    chmod +x "$script_file" || true
  fi

  if [[ -f "$script_file" ]]; then
    local cur themes_json
    cur=$(KOOLDOTS_USER_CONFIGS="$USER_CONFIGS" "$BASH" "$script_file" --current 2>/dev/null || echo "")
    themes_json=$(KOOLDOTS_USER_CONFIGS="$USER_CONFIGS" python3 -c '
import sys, subprocess, json
try:
    out = subprocess.run([sys.argv[1], sys.argv[2], "--list"], capture_output=True, text=True, check=True).stdout
    lines = [l.strip() for l in out.splitlines() if l.strip()]
    print(json.dumps(lines))
except Exception:
    print("[]")
' "$BASH" "$script_file")
    python3 -c 'import sys, json; print(json.dumps({"terminal": sys.argv[1], "current": sys.argv[2], "themes": json.loads(sys.argv[3])}))' "$term" "$cur" "$themes_json"
  else
    printf '{"terminal": "%s", "current": "", "themes": []}\n' "$term"
  fi
}

apply_terminal_theme() {
  local term="${1:-}"
  local theme_name="${2:-}"
  if [[ -z "$term" || -z "$theme_name" ]]; then
    printf '{"applied": false, "error": "Missing terminal or theme name"}\n'
    return 1
  fi

  local script_file=""
  case "$term" in
    kitty)
      script_file="$SCRIPTS_DIR/Kitty_themes.sh"
      ;;
    ghostty)
      script_file="$SCRIPTS_DIR/Ghostty_themes.sh"
      ;;
    witty)
      script_file="$SCRIPTS_DIR/Witty_themes.sh"
      ;;
    foot)
      script_file="$SCRIPTS_DIR/Foot_themes.sh"
      ;;
    superfile)
      script_file="$SCRIPTS_DIR/Superfile_themes.sh"
      ;;
    zsh)
      script_file="$SCRIPTS_DIR/ZshChangeTheme.sh"
      ;;
    rofi)
      script_file="$SCRIPTS_DIR/RofiThemeSelector.sh"
      ;;
    global)
      script_file="$SCRIPTS_DIR/ThemeChanger.sh"
      ;;
    *)
      printf '{"applied": false, "error": "Unknown terminal: %s"}\n' "$term"
      return 1
      ;;
  esac

  if [[ -f "$script_file" ]]; then
    KOOLDOTS_USER_CONFIGS="$USER_CONFIGS" "$BASH" "$script_file" --set "$theme_name" >/dev/null 2>&1
    local ret=$?
    if [[ $ret -eq 0 ]]; then
      if [[ "$term" == "zsh" && "$theme_name" == "Random" ]]; then
        theme_name=$(KOOLDOTS_USER_CONFIGS="$USER_CONFIGS" "$BASH" "$script_file" --current 2>/dev/null || echo "$theme_name")
      fi
      printf '{"applied": true, "terminal": "%s", "theme": "%s"}\n' "$term" "$theme_name"
    else
      printf '{"applied": false, "error": "Failed to apply %s theme"}\n' "$term"
    fi
  else
    printf '{"applied": false, "error": "Theme script not found: %s"}\n' "$(basename "$script_file")"
  fi
}

foot_server_ctl() {
  local action="${1:-status}"
  local script_file="$SCRIPTS_DIR/FootServer.sh"
  if [[ ! -x "$script_file" && -f "$script_file" ]]; then
    chmod +x "$script_file" || true
  fi
  if [[ -f "$script_file" ]]; then
    KOOLDOTS_USER_CONFIGS="$USER_CONFIGS" "$BASH" "$script_file" "$action" --json
  else
    printf '{"action": "%s", "ok": false, "running": false, "error": "FootServer.sh not found"}\n' "$action"
    return 1
  fi
}

# ------------------------------------------------------------------------------
# Command: edit-file
# ------------------------------------------------------------------------------
edit_file() {
  local target_file="${1:-}"
  if [[ -z "$target_file" ]]; then
    printf '{"edited": false, "error": "No file specified"}\n'
    return 1
  fi

  if [[ "$target_file" == "~"* ]]; then
    target_file="${HOME}${target_file#\~}"
  fi

  if [[ ! -f "$target_file" ]]; then
    mkdir -p "$(dirname "$target_file")"
    touch "$target_file" || true
  fi

  local term="kitty"
  local cfg_edit=""
  local cfg_visual=""

  local lua_defaults="$USER_CONFIGS/user_defaults.lua"
  local sys_defaults="$HYPR_DIR/lua/user_defaults.lua"
  local user_env="$USER_CONFIGS/user_env.lua"
  local sys_env="$HYPR_DIR/configs/system_env.lua"

  for env_file in "$sys_env" "$user_env"; do
    if [[ -f "$env_file" ]]; then
      local ee ev
      ee=$(sed -n 's/^[[:space:]]*hl\.env([[:space:]]*["\x27]EDITOR["\x27][[:space:]]*,[[:space:]]*["\x27]\([^"\x27]*\)["\x27].*$/\1/p' "$env_file" | tail -n1 || true)
      ev=$(sed -n 's/^[[:space:]]*hl\.env([[:space:]]*["\x27]VISUAL["\x27][[:space:]]*,[[:space:]]*["\x27]\([^"\x27]*\)["\x27].*$/\1/p' "$env_file" | tail -n1 || true)
      [[ -n "$ee" ]] && cfg_edit="$ee"
      [[ -n "$ev" ]] && cfg_visual="$ev"
    fi
  done

  if [[ -f "$sys_defaults" ]]; then
    local st se sv
    st=$(sed -n 's/^[[:space:]]*KOOLDOTS_DEFAULTS\.term[[:space:]]*=[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$sys_defaults" | tail -n1 || true)
    se=$(sed -n 's/^[[:space:]]*KOOLDOTS_DEFAULTS\.edit[[:space:]]*=[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$sys_defaults" | tail -n1 || true)
    sv=$(sed -n 's/^[[:space:]]*KOOLDOTS_DEFAULTS\.visual[[:space:]]*=[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$sys_defaults" | tail -n1 || true)
    [[ -n "$st" ]] && term="$st"
    [[ -n "$se" && -z "$cfg_edit" ]] && cfg_edit="$se"
    [[ -n "$sv" && -z "$cfg_visual" ]] && cfg_visual="$sv"
  fi

  if [[ -f "$lua_defaults" ]]; then
    local lt le lv
    lt=$(sed -n 's/^[[:space:]]*KOOLDOTS_DEFAULTS\.term[[:space:]]*=[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$lua_defaults" | tail -n1 || true)
    le=$(sed -n 's/^[[:space:]]*KOOLDOTS_DEFAULTS\.edit[[:space:]]*=[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$lua_defaults" | tail -n1 || true)
    lv=$(sed -n 's/^[[:space:]]*KOOLDOTS_DEFAULTS\.visual[[:space:]]*=[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$lua_defaults" | tail -n1 || true)
    [[ -n "$lt" ]] && term="$lt"
    [[ -n "$le" ]] && cfg_edit="$le"
    [[ -n "$lv" ]] && cfg_visual="$lv"
  fi

  # Editor resolution: use configured/current $VISUAL, fallback to $EDITOR,
  # and if not defined fallback to nano.
  local chosen_editor=""
  if [[ -n "$cfg_visual" ]]; then
    chosen_editor="$cfg_visual"
  elif [[ -n "$cfg_edit" ]]; then
    chosen_editor="$cfg_edit"
  elif [[ -n "${VISUAL:-}" ]]; then
    chosen_editor="$VISUAL"
  elif [[ -n "${EDITOR:-}" ]]; then
    chosen_editor="$EDITOR"
  else
    chosen_editor="nano"
  fi

  local -a selected_cmd
  read -r -a selected_cmd <<<"$chosen_editor"
  if [[ ${#selected_cmd[@]} -eq 0 ]]; then
    selected_cmd=("nano")
  fi

  local sbin
  sbin="$(basename "${selected_cmd[0]}")"
  local is_tui=0
  case "$sbin" in
    vi|vim|nvim|nano|hx|helix|kak|micro|emacs-nox|ttt)
      is_tui=1
      ;;
    emacs|emacsclient)
      for arg in "${selected_cmd[@]:1}"; do
        case "$arg" in
          -nw|--no-window-system|-t|--tty)
            is_tui=1
            break
            ;;
        esac
      done
      ;;
  esac

  if [[ $is_tui -eq 1 ]]; then
    if [[ -x "$SCRIPTS_DIR/LaunchTerminal.sh" ]]; then
      "$SCRIPTS_DIR/LaunchTerminal.sh" "$term" "${selected_cmd[*]} '$target_file'" >/dev/null 2>&1 &
    elif command -v kitty >/dev/null 2>&1; then
      kitty "${selected_cmd[@]}" "$target_file" >/dev/null 2>&1 &
    elif command -v ghostty >/dev/null 2>&1; then
      ghostty -e "${selected_cmd[@]}" "$target_file" >/dev/null 2>&1 &
    elif command -v witty >/dev/null 2>&1; then
      witty -e "${selected_cmd[@]}" "$target_file" >/dev/null 2>&1 &
    elif command -v foot >/dev/null 2>&1; then
      foot "${selected_cmd[@]}" "$target_file" >/dev/null 2>&1 &
    elif command -v alacritty >/dev/null 2>&1; then
      alacritty -e "${selected_cmd[@]}" "$target_file" >/dev/null 2>&1 &
    else
      "${selected_cmd[@]}" "$target_file" >/dev/null 2>&1 &
    fi
  else
    "${selected_cmd[@]}" "$target_file" >/dev/null 2>&1 &
  fi

  printf '{"edited": true, "file": "%s", "editor": "%s"}\n' "$target_file" "$sbin"
}

# ------------------------------------------------------------------------------
# Waybar Phase 2 Visual Editor Engine
# ------------------------------------------------------------------------------
# An apply writes a different file behind the `config` symlink, so the bar has to
# be restarted rather than started: WaybarStartup.sh without --restart sees a bar
# already running and returns, leaving the previous layout on screen.
#
# Refresh.sh is deliberately not the fallback. It also restarts quickshell, which
# would kill the Control Center that called this. WaybarStartup.sh owns the
# Waybar lifecycle, so it is the only thing to delegate to.
#
# KOOLDOTS_WAYBAR_STARTUP points this at a stub in the test suite, so a run cannot
# tear down the bar on the machine running it.
restart_waybar() {
  local startup="${KOOLDOTS_WAYBAR_STARTUP:-$SCRIPTS_DIR/WaybarStartup.sh}"
  if [[ -x "$startup" ]]; then
    "$startup" --restart >/dev/null 2>&1 &
  fi
}

validate_waybar_syntax() {
  local target_file="${1:-}"
  if [[ -z "$target_file" || ! -f "$target_file" ]]; then
    printf '{"valid": false, "error": "File does not exist"}\n'
    return 1
  fi

  local err_out=""
  if err_out=$(python3 - "$target_file" 2>&1 << 'EOF'
import sys, json, re

with open(sys.argv[1], "r", encoding="utf-8", errors="ignore") as f:
    raw = f.read()

def strip_jsonc(text):
    pattern = re.compile(r'("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')|(/\*.*?\*/|//[^\r\n]*)', re.S)
    c = pattern.sub(lambda m: "" if m.group(2) is not None else m.group(1), text)
    c = re.sub(r',(\s*[}\]])', r'\1', c)
    return re.sub(r',\s*$', '', c.strip())

content = strip_jsonc(raw)

data = json.loads(content)
if not isinstance(data, (dict, list)):
    raise ValueError("Root element must be object or array")
EOF
); then
    printf '{"valid": true}\n'
    return 0
  else
    log_error "$target_file" "waybar_syntax" "$err_out"
    python3 -c "import json, sys; print(json.dumps({'valid': False, 'error': sys.argv[1].strip()}))" "$err_out"
    return 1
  fi
}

list_waybar_configs() {
  local current_symlink="$WAYBAR_DIR/config"
  local active_name=""
  if [[ -L "$current_symlink" || -f "$current_symlink" ]]; then
    active_name=$(basename "$(readlink -f "$current_symlink" 2>/dev/null || echo "$current_symlink")")
  fi
  [[ -z "$active_name" ]] && active_name="TOP-Default"

  python3 - "$WAYBAR_CONFIGS" "$active_name" << 'EOF'
import sys, os, json, re

configs_dir = sys.argv[1]
active_cfg = sys.argv[2]

if not os.path.isdir(configs_dir):
    print(json.dumps({"active_config": active_cfg, "configs": []}))
    sys.exit(0)

files = [f for f in os.listdir(configs_dir) if os.path.isfile(os.path.join(configs_dir, f))]

custom_files = []
system_files = []

for f in files:
    is_custom = bool(re.match(r'^\[Custom-\d+\]-', f))
    entry = {
        "name": f,
        "is_active": (f == active_cfg),
        "is_custom": is_custom,
        "path": os.path.join(configs_dir, f)
    }
    if is_custom:
        custom_files.append(entry)
    else:
        system_files.append(entry)

def custom_sort_key(item):
    m = re.match(r'^\[Custom-(\d+)\]-(.*)$', item["name"])
    if m:
        return (int(m.group(1)), m.group(2).lower())
    return (999999, item["name"].lower())

custom_files.sort(key=custom_sort_key)
system_files.sort(key=lambda x: x["name"].lower())

all_configs = custom_files + system_files
print(json.dumps({
    "active_config": active_cfg,
    "configs": all_configs
}))
EOF
}

get_waybar_layout() {
  local target_name="${1:-}"
  local target_path=""

  if [[ -z "$target_name" ]]; then
    local current_symlink="$WAYBAR_DIR/config"
    if [[ -L "$current_symlink" || -f "$current_symlink" ]]; then
      target_path="$(readlink -f "$current_symlink" 2>/dev/null || echo "$current_symlink")"
      target_name="$(basename "$target_path")"
    else
      target_name="TOP-Default"
      target_path="$WAYBAR_CONFIGS/TOP-Default"
    fi

    # A dangling `config` symlink resolves to a name that is no longer on disk,
    # which is what a delete used to leave behind. Answer with a layout that
    # exists instead of failing the reload.
    if [[ ! -f "$target_path" ]]; then
      if [[ -f "$WAYBAR_CONFIGS/TOP-Default" ]]; then
        target_name="TOP-Default"
        target_path="$WAYBAR_CONFIGS/TOP-Default"
      else
        target_path="$(find "$WAYBAR_CONFIGS" -maxdepth 1 -type f ! -name '*.bak' 2>/dev/null | sort | head -n 1)"
        if [[ -n "$target_path" ]]; then
          target_name="$(basename "$target_path")"
        fi
      fi
    fi
  elif [[ -f "$target_name" ]]; then
    target_path="$target_name"
    target_name="$(basename "$target_path")"
  else
    target_path="$WAYBAR_CONFIGS/$target_name"
  fi

  if [[ ! -f "$target_path" ]]; then
    printf '{"error": "Config file not found: %s"}\n' "$target_name"
    return 1
  fi

  python3 - "$target_path" "$target_name" "$WAYBAR_DIR" << 'EOF'
import sys, os, json, re

target_path = sys.argv[1]
target_name = sys.argv[2]
waybar_dir = sys.argv[3]

with open(target_path, "r", encoding="utf-8", errors="ignore") as f:
    raw = f.read()

def strip_jsonc(text):
    pattern = re.compile(r'("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')|(/\*.*?\*/|//[^\r\n]*)', re.S)
    c = pattern.sub(lambda m: "" if m.group(2) is not None else m.group(1), text)
    c = re.sub(r',(\s*[}\]])', r'\1', c)
    return re.sub(r',\s*$', '', c.strip())

content = strip_jsonc(raw)

data = json.loads(content)
bar = data[0] if isinstance(data, list) else data

def_files = ["UserModules", "ModulesCustom", "ModulesWorkspaces", "ModulesGroups", "Modules", "ModulesVertical"]
available_modules = set()
for m in list(bar.get("modules-left", [])) + list(bar.get("modules-center", [])) + list(bar.get("modules-right", [])):
    if isinstance(m, str) and m:
        available_modules.add(m)
for k in bar.keys():
    if k not in ("include", "modules-left", "modules-center", "modules-right", "actions") and ("/" in k or "#" in k):
        available_modules.add(k)
for fname in def_files:
    p = os.path.join(waybar_dir, fname)
    if os.path.isfile(p):
        try:
            with open(p, "r", encoding="utf-8", errors="ignore") as f:
                c = strip_jsonc(f.read())
                m_data = json.loads(c)
                for k in m_data.keys():
                    if k not in ("include", "modules-left", "modules-center", "modules-right", "actions"):
                        available_modules.add(k)
        except Exception:
            pass

core_modules = [
    "clock", "battery", "cpu", "memory", "disk", "temperature",
    "backlight", "network", "pulseaudio", "tray", "idle_inhibitor",
    "hyprland/workspaces", "hyprland/window", "hyprland/submap", "hyprland/language",
    "mpris", "bluetooth", "power-profiles-daemon",
    "custom/separator#dot", "custom/separator#dot-line", "custom/separator#line",
    "custom/separator#blank", "custom/separator#blank_2", "custom/separator#blank_3",
    "custom/qs-weather", "custom/qs-network",
    "group/audio", "group/notify", "group/status", "group/app_drawer"
]
for cm in core_modules:
    available_modules.add(cm)

left = bar.get("modules-left", [])
center = bar.get("modules-center", [])
right = bar.get("modules-right", [])

is_custom = bool(re.match(r'^\[Custom-\d+\]-', target_name))

base_name = re.sub(r'^\[Custom-\d+\]-', '', target_name)
configs_dir = os.path.dirname(target_path)
max_clone = 0
for f in os.listdir(configs_dir):
    m = re.match(r'^\[Custom-(\d+)\]-' + re.escape(base_name) + r'$', f)
    if m:
        num = int(m.group(1))
        if num > max_clone:
            max_clone = num
suggested_clone = f"[Custom-{max_clone + 1}]-{base_name}"

result = {
    "name": target_name,
    "path": target_path,
    "is_custom": is_custom,
    "suggested_clone": suggested_clone,
    "layer": bar.get("layer", "top"),
    "position": bar.get("position", "top"),
    "modules_left": left,
    "modules_center": center,
    "modules_right": right,
    "available_modules": sorted(list(available_modules))
}
print(json.dumps(result))
EOF
}

clone_waybar_config() {
  local source_name="${1:-}"
  local custom_name="${2:-}"

  if [[ -z "$source_name" ]]; then
    printf '{"cloned": false, "error": "No source config specified"}\n'
    return 1
  fi

  local source_path="$WAYBAR_CONFIGS/$source_name"
  if [[ ! -f "$source_path" ]]; then
    printf '{"cloned": false, "error": "Source config not found: %s"}\n' "$source_name"
    return 1
  fi

  local clone_name="$custom_name"
  if [[ -z "$clone_name" ]]; then
    local base_name
    base_name=$(python3 -c "import re, sys; print(re.sub(r'^\[Custom-\d+\]-', '', sys.argv[1]))" "$source_name")
    local next_num
    next_num=$(python3 - "$WAYBAR_CONFIGS" "$base_name" << 'EOF'
import sys, os, re
configs_dir = sys.argv[1]
base = sys.argv[2]
max_num = 0
for f in os.listdir(configs_dir):
    m = re.match(r'^\[Custom-(\d+)\]-' + re.escape(base) + r'$', f)
    if m:
        num = int(m.group(1))
        if num > max_num:
            max_num = num
print(max_num + 1)
EOF
)
    clone_name="[Custom-${next_num}]-${base_name}"
  fi

  local target_path="$WAYBAR_CONFIGS/$clone_name"
  cp -f "$source_path" "$target_path"
  create_backup "$target_path"

  printf '{"cloned": true, "name": "%s", "path": "%s", "source": "%s"}\n' "$clone_name" "$target_path" "$source_name"
}

save_waybar_layout() {
  local config_name="${1:-}"
  local left_json="${2:-[]}"
  local center_json="${3:-[]}"
  local right_json="${4:-[]}"
  local activate="${5:-true}"

  if [[ -z "$config_name" ]]; then
    printf '{"saved": false, "error": "No config name specified"}\n'
    return 1
  fi

  local config_path="$WAYBAR_CONFIGS/$config_name"
  create_backup "$config_path"

  local save_err=""
  if ! save_err=$(python3 - "$config_path" "$left_json" "$center_json" "$right_json" << 'EOF'
import sys, os, json, re

config_path = sys.argv[1]
left = json.loads(sys.argv[2])
center = json.loads(sys.argv[3])
right = json.loads(sys.argv[4])

if os.path.isfile(config_path):
    with open(config_path, "r", encoding="utf-8", errors="ignore") as f:
        raw = f.read()
    pattern = re.compile(r'("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\')|(/\*.*?\*/|//[^\r\n]*)', re.S)
    content = pattern.sub(lambda m: "" if m.group(2) is not None else m.group(1), raw)
    content = re.sub(r',(\s*[}\]])', r'\1', content)
    content = re.sub(r',\s*$', '', content.strip())
    try:
        data = json.loads(content)
    except Exception:
        data = {}
else:
    data = {}

if isinstance(data, list):
    if not data:
        data = [{}]
    data[0]["modules-left"] = left
    data[0]["modules-center"] = center
    data[0]["modules-right"] = right
else:
    if "include" not in data:
        data["include"] = [
            "$HOME/.config/hypr/waybar/Modules",
            "$HOME/.config/hypr/waybar/ModulesWorkspaces",
            "$HOME/.config/hypr/waybar/ModulesCustom",
            "$HOME/.config/hypr/waybar/ModulesGroups",
            "$HOME/.config/hypr/waybar/UserModules"
        ]
    data["modules-left"] = left
    data["modules-center"] = center
    data["modules-right"] = right

with open(config_path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
EOF
  2>&1); then
    log_error "$config_path" "save_waybar" "$save_err"
    printf '{"saved": false, "error": "Failed to serialize JSON: %s"}\n' "$save_err"
    return 1
  fi

  if ! validate_waybar_syntax "$config_path" >/dev/null 2>&1; then
    revert_file "$config_path"
    printf '{"saved": false, "error": "Syntax validation failed"}\n'
    return 1
  fi

  if [[ "$activate" == "true" ]]; then
    ln -sf "$config_path" "$WAYBAR_DIR/config"
    restart_waybar
  fi

  printf '{"saved": true, "name": "%s", "path": "%s", "activated": %s}\n' "$config_name" "$config_path" "$activate"
}

# Rename and delete work on the file name alone, so both guard that name here
# rather than trusting the caller: a rename must not land on a layout that
# already exists, and a delete must leave at least one layout behind. Both also
# repair the `config` symlink when the active layout goes away. A symlink left
# pointing at a removed file is what made the editor answer "Config file not
# found" until it was restarted.
waybar_name_is_safe() {
  local name="${1:-}"
  [[ -n "$name" ]] || return 1
  [[ "$name" == */* || "$name" == "." || "$name" == ".." ]] && return 1
  return 0
}

waybar_active_path() {
  local link="$WAYBAR_DIR/config"
  if [[ -L "$link" || -f "$link" ]]; then
    readlink -f "$link" 2>/dev/null || printf '%s\n' "$link"
  fi
}

waybar_layout_count() {
  find "$WAYBAR_CONFIGS" -maxdepth 1 -type f ! -name '*.bak' 2>/dev/null | wc -l | tr -d ' '
}

# The layout the bar should fall back to once the current one is gone.
waybar_fallback_name() {
  if [[ -f "$WAYBAR_CONFIGS/TOP-Default" ]]; then
    printf '%s\n' "TOP-Default"
    return 0
  fi
  local first
  first="$(find "$WAYBAR_CONFIGS" -maxdepth 1 -type f ! -name '*.bak' 2>/dev/null | sort | head -n 1)"
  if [[ -n "$first" ]]; then
    basename "$first"
  fi
}

rename_waybar_config() {
  local old_name="${1:-}"
  local new_name="${2:-}"

  if ! waybar_name_is_safe "$old_name"; then
    printf '{"renamed": false, "error": "No layout name given"}\n'
    return 1
  fi
  if ! waybar_name_is_safe "$new_name"; then
    printf '{"renamed": false, "error": "A name cannot be empty or contain /"}\n'
    return 1
  fi

  local old_path="$WAYBAR_CONFIGS/$old_name"
  local new_path="$WAYBAR_CONFIGS/$new_name"

  if [[ ! -f "$old_path" ]]; then
    printf '{"renamed": false, "error": "Config file not found: %s"}\n' "$old_name"
    return 1
  fi
  if [[ "$old_name" == "$new_name" ]]; then
    printf '{"renamed": false, "error": "The new name is the same as the old one"}\n'
    return 1
  fi

  # The one rule the UI cannot enforce on its own: never overwrite a layout.
  if [[ -e "$new_path" || -L "$new_path" ]]; then
    printf '{"renamed": false, "error": "A layout named %s already exists"}\n' "$new_name"
    return 1
  fi

  local active_path was_active="false"
  active_path="$(waybar_active_path)"
  if [[ -n "$active_path" && "$active_path" == "$old_path" ]]; then
    was_active="true"
  fi

  create_backup "$old_path"
  mv -- "$old_path" "$new_path"
  if [[ -f "${old_path}.bak" ]]; then
    mv -- "${old_path}.bak" "${new_path}.bak"
  fi

  if [[ "$was_active" == "true" ]]; then
    ln -sfn "$new_path" "$WAYBAR_DIR/config"
    restart_waybar
  fi

  printf '{"renamed": true, "name": "%s", "old": "%s", "path": "%s", "was_active": %s}\n' \
    "$new_name" "$old_name" "$new_path" "$was_active"
}

delete_waybar_config() {
  local name="${1:-}"

  if ! waybar_name_is_safe "$name"; then
    printf '{"deleted": false, "error": "No layout name given"}\n'
    return 1
  fi

  local path="$WAYBAR_CONFIGS/$name"
  if [[ ! -f "$path" ]]; then
    printf '{"deleted": false, "error": "Config file not found: %s"}\n' "$name"
    return 1
  fi

  if [[ "$(waybar_layout_count)" -le 1 ]]; then
    printf '{"deleted": false, "error": "Cannot delete the last layout"}\n'
    return 1
  fi

  local active_path was_active="false"
  active_path="$(waybar_active_path)"
  if [[ -n "$active_path" && "$active_path" == "$path" ]]; then
    was_active="true"
  fi

  create_backup "$path"
  rm -f -- "$path" "${path}.bak"

  # Point `config` at a layout that still exists. Checked after the removal, so
  # it also covers a symlink that was already dangling before this ran.
  local fallback=""
  local link_target
  link_target="$(waybar_active_path)"
  if [[ -z "$link_target" || ! -f "$link_target" ]]; then
    fallback="$(waybar_fallback_name)"
    if [[ -n "$fallback" ]]; then
      ln -sfn "$WAYBAR_CONFIGS/$fallback" "$WAYBAR_DIR/config"
      if [[ "$was_active" == "true" ]]; then
        restart_waybar
      fi
    fi
  fi

  printf '{"deleted": true, "name": "%s", "was_active": %s, "fallback": "%s"}\n' \
    "$name" "$was_active" "$fallback"
}

find_waybar_module_source() {
  local module_name="${1:-}"
  if [[ -z "$module_name" ]]; then
    printf '{"found": false, "error": "No module specified"}\n'
    return 1
  fi

  python3 - "$module_name" "$WAYBAR_DIR" << 'EOF'
import sys, os, json, re

mod_name = sys.argv[1]
waybar_dir = sys.argv[2]

candidates = [mod_name]
if "#" in mod_name:
    candidates.append(mod_name.split("#")[0])

def_files = ["UserModules", "ModulesCustom", "ModulesWorkspaces", "ModulesGroups", "Modules", "ModulesVertical"]
found_path = ""

for cand in candidates:
    for fname in def_files:
        p = os.path.join(waybar_dir, fname)
        if os.path.isfile(p):
            try:
                with open(p, "r", encoding="utf-8", errors="ignore") as f:
                    content = f.read()
                if re.search(r'["\']' + re.escape(cand) + r'["\']\s*:', content):
                    found_path = p
                    break
            except Exception:
                pass
    if found_path:
        break

if not found_path:
    found_path = os.path.join(waybar_dir, "Modules")

print(json.dumps({
    "module": mod_name,
    "file": found_path,
    "found": bool(found_path and os.path.isfile(found_path))
}))
EOF
}

# ------------------------------------------------------------------------------
# Settings engine bridge (defaults + overrides, managed blocks)
# ------------------------------------------------------------------------------
run_engine_py() {
  KOOLDOTS_HYPR_DIR="$HYPR_DIR" \
  KOOLDOTS_USER_CONFIGS="$USER_CONFIGS" \
  KOOLDOTS_WAYBAR_DIR="$WAYBAR_DIR" \
  KOOLDOTS_ANIMATIONS_DIR="$ANIMATIONS_DIR" \
  python3 "$ENGINE_PY" "$@"
}

# Emit a JSON error object for the GUI.
json_error() {
  python3 -c 'import sys, json; print(json.dumps({"applied": False, "error": sys.argv[1]}))' "$1"
}

# _install_rendered <rendered-json>
# Validates every rendered file, then backs it up and installs it. Nothing is
# written unless every file validates, so a bad edit cannot half-apply.
_install_rendered() {
  local rendered="$1"
  local tmpdir
  tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/kooldots-apply.XXXXXX")"

  # The engine explains a rejection on stderr (an invalid variable name, a
  # duplicate, a read-only key). Kept in a file so it reaches the GUI as the
  # error instead of leaving it with a generic message.
  local manifest="" render_err=""
  if ! manifest=$(python3 - "$rendered" "$tmpdir" 2>"$tmpdir/render.err" << 'PYEOF'
import json, os, sys

try:
    data = json.loads(sys.argv[1])
except Exception as exc:
    sys.stderr.write("Invalid engine output: %s" % exc)
    sys.exit(1)

errors = data.get("errors") or []
if errors:
    sys.stderr.write("; ".join(errors))
    sys.exit(1)

tmpdir = sys.argv[2]
lines = []
for entry in data.get("files", []):
    path = entry.get("path", "")
    if not path:
        continue
    tmp = os.path.join(tmpdir, os.path.basename(path))
    with open(tmp, "w", encoding="utf-8") as handle:
        handle.write(entry.get("content", ""))
    lines.append(path + "\t" + tmp)
print("\n".join(lines))
PYEOF
  ); then
    render_err="$(cat "$tmpdir/render.err" 2>/dev/null || true)"
    rm -rf "$tmpdir"
    json_error "${render_err:-${manifest:-engine failed to render the requested changes}}"
    return 1
  fi

  local path tmp err
  while IFS=$'\t' read -r path tmp; do
    [ -n "$path" ] || continue
    if ! err=$(luac -p "$tmp" 2>&1); then
      rm -rf "$tmpdir"
      log_error "$path" "lua_syntax" "$err"
      json_error "Lua syntax error in $(basename "$path"): $err"
      return 1
    fi
  done <<< "$manifest"

  while IFS=$'\t' read -r path tmp; do
    [ -n "$path" ] || continue
    create_backup "$path"
    cp -f "$tmp" "$path"
  done <<< "$manifest"

  rm -rf "$tmpdir"
  reload_hyprland

  local files_json
  files_json=$(printf '%s' "$manifest" | python3 -c '
import sys, json
paths = [line.split("\t")[0] for line in sys.stdin.read().splitlines() if line]
print(json.dumps(paths))
')
  printf '{"applied": true, "files": %s}\n' "$files_json"
}

get_settings() {
  run_engine_py settings
}

apply_settings() {
  local changes="${1:-[]}"
  if [ ! -f "$ENGINE_PY" ]; then
    json_error "settings engine missing: $ENGINE_PY"
    return 1
  fi
  local rendered
  if ! rendered=$(run_engine_py apply "$changes"); then
    json_error "settings engine failed"
    return 1
  fi
  _install_rendered "$rendered"
}

reset_setting() {
  local target="${1:-}"
  local key="${2:-}"
  if [ -z "$target" ] || [ -z "$key" ]; then
    json_error "reset requires a target file and a key"
    return 1
  fi
  local changes
  changes=$(python3 -c 'import sys, json; print(json.dumps([{"target": sys.argv[1], "key": sys.argv[2], "value": None}]))' "$target" "$key")
  apply_settings "$changes"
}

apply_startup() {
  local commands="${1:-[]}"
  local rendered
  if ! rendered=$(run_engine_py startup-render "$commands"); then
    json_error "startup engine failed"
    return 1
  fi
  _install_rendered "$rendered"
}

# Environment variables: the shipped values live in lua/env.lua, and this writes
# the user's own entries into the managed block of UserConfigs/user_env.lua. A
# disabled entry is its statement commented out, which is what WaybarFont.sh and
# copy.sh already write when they clear an override.
env_list() {
  run_engine_py env-list
}

apply_env() {
  local payload="${1:-[]}"
  local rendered
  if ! rendered=$(run_engine_py env-render "$payload"); then
    json_error "settings engine failed"
    return 1
  fi
  _install_rendered "$rendered"
}

list_animations() {
  run_engine_py animations-list
}

apply_animation() {
  local preset="${1:-}"
  if [[ -z "$preset" || "$preset" == */* || "$preset" == "." || "$preset" == ".." ]]; then
    json_error "Invalid animation preset name"
    return 1
  fi

  local preset_file="$ANIMATIONS_DIR/${preset}.lua"
  if [[ ! -f "$preset_file" ]]; then
    json_error "Animation preset not found: $preset"
    return 1
  fi

  local err_out=""
  if ! err_out=$(validate_lua_syntax "$preset_file" 2>&1); then
    json_error "Lua syntax error in ${preset}.lua: $err_out"
    return 1
  fi

  mkdir -p "$USER_CONFIGS"
  local target_file="$USER_CONFIGS/user_animations.lua"
  create_backup "$target_file"
  cp -f "$preset_file" "$target_file"
  printf '%s\n' "$preset" > "$USER_CONFIGS/.current_animation"

  reload_hyprland
  python3 -c 'import sys, json; print(json.dumps({"applied": True, "preset": sys.argv[1], "file": sys.argv[2]}))' "$preset" "$target_file"
}

list_monitors() {
  run_engine_py monitors
}

delete_rule() {
  local name="${1:-}"
  local rendered
  if ! rendered=$(run_engine_py delete-rule "$name"); then
    json_error "failed to delete rule"
    return 1
  fi
  _install_rendered "$rendered"
}

delete_keybind() {
  local chord="${1:-}"
  local rendered
  if ! rendered=$(run_engine_py delete-keybind "$chord"); then
    json_error "failed to delete keybind"
    return 1
  fi
  _install_rendered "$rendered"
}

# ------------------------------------------------------------------------------
# CLI Router
# ------------------------------------------------------------------------------
main() {
  local cmd="${1:-}"
  shift || true

  case "$cmd" in
    info|get-info)
      get_system_info
      ;;
    list-keybinds)
      list_keybinds
      ;;
    validate-keybinds)
      validate_keybinds
      ;;
    apply-keybind)
      apply_keybind "$@"
      ;;
    list-rules)
      list_window_rules
      ;;
    apply-rule)
      apply_window_rule "$@"
      ;;
    apply-layer-rule)
      apply_layer_rule "$@"
      ;;
    delete-layer-rule)
      delete_layer_rule "${1:-}"
      ;;
    list-startup)
      list_startup
      ;;
    get-settings|list-settings)
      get_settings
      ;;
    apply-settings)
      apply_settings "${1:-[]}"
      ;;
    reset-setting)
      reset_setting "${1:-}" "${2:-}"
      ;;
    apply-startup)
      apply_startup "${1:-[]}"
      ;;
    env-list)
      env_list
      ;;
    apply-env|env-render)
      apply_env "${1:-[]}"
      ;;
    list-animations|animations-list)
      list_animations
      ;;
    apply-animation)
      apply_animation "${1:-}"
      ;;
    list-monitors)
      list_monitors
      ;;
    delete-rule)
      delete_rule "${1:-}"
      ;;
    delete-keybind)
      delete_keybind "${1:-}"
      ;;
    get-toggles)
      run_engine_py toggles
      ;;
    set-toggle)
      set_toggle "$@"
      ;;
    list-terminal-themes)
      list_terminal_themes "$@"
      ;;
    apply-terminal-theme)
      apply_terminal_theme "$@"
      ;;
    foot-server)
      foot_server_ctl "${1:-status}"
      ;;
    list-waybar|list-waybar-configs)
      list_waybar_configs
      ;;
    get-waybar|get-waybar-layout)
      get_waybar_layout "${1:-}"
      ;;
    clone-waybar|clone-waybar-config)
      clone_waybar_config "$@"
      ;;
    save-waybar|save-waybar-layout)
      save_waybar_layout "$@"
      ;;
    rename-waybar|rename-waybar-config)
      rename_waybar_config "${1:-}" "${2:-}"
      ;;
    delete-waybar|delete-waybar-config)
      delete_waybar_config "${1:-}"
      ;;
    validate-waybar|validate-waybar-syntax)
      validate_waybar_syntax "${1:-}"
      ;;
    find-module|find-waybar-module)
      find_waybar_module_source "${1:-}"
      ;;
    edit|edit-file)
      edit_file "$@"
      ;;
    revert)
      revert_file "$1"
      ;;
    copy-error)
      copy_latest_error
      ;;
    validate)
      validate_lua_syntax "$1"
      ;;
    reload)
      reload_hyprland
      ;;
    *)
      echo "Usage: $(basename "$0") <info|list-keybinds|validate-keybinds|apply-keybind|list-rules|apply-rule|apply-layer-rule|delete-layer-rule|list-startup|get-settings|apply-settings|reset-setting|apply-startup|env-list|apply-env|list-animations|apply-animation|list-monitors|get-toggles|set-toggle|list-terminal-themes|apply-terminal-theme|list-waybar|get-waybar|clone-waybar|save-waybar|rename-waybar|delete-waybar|validate-waybar|find-module|revert|copy-error|validate|reload|edit-file>" >&2
      exit 1
      ;;
  esac
}

main "$@"
