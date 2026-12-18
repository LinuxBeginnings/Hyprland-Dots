#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# App enablement and editor selection helpers.

# --- UserConfigs/user_startup.lua -------------------------------------------
#
# The two helpers below add one command each to user_startup.lua. They used to
# insert it with
#
#   sed '/local startup_commands = {/a \  "ags",'
#
# which is not anchored. Every template before v2.3.28 ships the startup block
# commented out, so the address matched the COMMENTED `-- local startup_commands
# = {` and the entry landed outside any table. A stray `  "ags",` at the top
# level is not valid Lua: the whole file stopped parsing, lua/user_overrides.lua
# dropped it with a single [WARN], and none of the user's startup commands ran.
#
# So the table line is matched with its leading whitespace anchored, and when the
# file has no live table the command is added as a live exec_once() call instead.
# The template's own header documents exec_once("command") as the alternative to
# the table, and exec_once is a top-level local in every template that has ever
# shipped, so a call to it is valid at the end of the file.
#
# patches/91-user-startup-orphan-entry.sh repairs the files an earlier installer
# run already broke.
KOOLDOTS_LIVE_STARTUP_TABLE='^[[:space:]]*local[[:space:]]+startup_commands[[:space:]]*=[[:space:]]*[{]'

# startup_entry_present <file> <command>
# True when the command is already ENABLED: a live table entry, or a live
# exec_once() call. A commented-out mention does not count. Reading one as
# "already there" is what would keep a repaired file from ever getting its entry
# back, and it is also why an entry could be added twice.
startup_entry_present() {
  local file="$1" cmd="$2"
  grep -qE "^[[:space:]]*(\"$cmd\",|exec_once\\(\"$cmd\"\\))" "$file" 2>/dev/null
}

# startup_add <file> <command> <log>
# Adds the command to a live startup_commands table, or as a live exec_once() call
# when there is no live table. It never writes an entry outside a table.
startup_add() {
  local file="$1" cmd="$2" log="$3"
  local tmp

  [ -f "$file" ] || return 0

  if grep -qE "$KOOLDOTS_LIVE_STARTUP_TABLE" "$file" 2>/dev/null; then
    tmp="$(mktemp "${TMPDIR:-/tmp}/kooldots-startup.XXXXXX")" || return 1
    if awk -v re="$KOOLDOTS_LIVE_STARTUP_TABLE" -v entry="  \"$cmd\"," '
          { print }
          !done && $0 ~ re { print entry; done = 1 }
        ' "$file" >"$tmp"; then
      cat "$tmp" >"$file"
      rm -f "$tmp"
      echo "${INFO:-[INFO]} Added $cmd to the startup_commands table in user_startup.lua" 2>&1 | tee -a "$log"
      return 0
    fi
    rm -f "$tmp"
    echo "${WARN:-[WARN]} Could not add $cmd to user_startup.lua; add it by hand" 2>&1 | tee -a "$log"
    return 1
  fi

  printf '\n-- Added by the installer: %s is installed.\nexec_once("%s")\n' "$cmd" "$cmd" >>"$file"
  echo "${INFO:-[INFO]} user_startup.lua has no live startup_commands table; added exec_once(\"$cmd\") instead" 2>&1 | tee -a "$log"
}

enable_asusctl() {
  local log="$1"
  local cfg_home="${XDG_CONFIG_HOME:-$HOME/.config}"
  if command -v asusctl >/dev/null 2>&1; then
    local target="$cfg_home/hypr/UserConfigs/user_startup.lua"
    if [ -f "$target" ] && ! startup_entry_present "$target" "rog-control-center"; then
      startup_add "$target" "rog-control-center" "$log"
    fi
  fi
}

enable_ags() {
  local log="$1"
  local base="${DOTFILES_DIR:-.}"
  local cfg_home="${XDG_CONFIG_HOME:-$HOME/.config}"
  if command -v ags >/dev/null 2>&1; then
    echo "${INFO:-[INFO]} AGS detected - enabling in startup and refresh scripts" 2>&1 | tee -a "$log"
    local target="$cfg_home/hypr/UserConfigs/user_startup.lua"
    if [ -f "$target" ] && ! startup_entry_present "$target" "ags"; then
      startup_add "$target" "ags" "$log"
    fi
    sed -i '/#ags -q && ags &/s/^#//' "$base/config/hypr/scripts/RefreshNoWaybar.sh" 2>/dev/null || true
    sed -i '/#ags -q && ags &/s/^#//' "$base/config/hypr/scripts/Refresh.sh" 2>/dev/null || true
  fi
}

enable_quickshell() {
  local log="$1"
  local base="${DOTFILES_DIR:-.}"
  if command -v qs >/dev/null 2>&1; then
    echo "${INFO:-[INFO]} Quickshell detected - enabling in refresh scripts" 2>&1 | tee -a "$log"
    sed -i '/#pkill qs && qs &/s/^#//' "$base/config/hypr/scripts/RefreshNoWaybar.sh" 2>/dev/null || true
    sed -i '/#pkill qs && qs &/s/^#//' "$base/config/hypr/scripts/Refresh.sh" 2>/dev/null || true
  fi
}

ensure_keybinds_init() {
  # In Lua mode, keybindings are evaluated dynamically via system_keybinds.lua.
  # KeybindsLayoutInit.sh is obsolete.
  return 0
}

install_terminal_configs() {
  local log="$1"
  local base="${DOTFILES_DIR:-.}"

  # Ghostty
  local GHOSTTY_SRC="$base/config/ghostty/config"
  local GHOSTTY_DIR="${XDG_CONFIG_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}}/ghostty"
  local GHOSTTY_DEST="$GHOSTTY_DIR/config"
  if [ -f "$GHOSTTY_SRC" ]; then
    if [ -d "$GHOSTTY_DIR" ]; then
      BACKUP_DIR=$(get_backup_dirname)
      local GHOSTTY_BACKUP="$GHOSTTY_DIR-backup-$BACKUP_DIR"
      if [ ! -d "$GHOSTTY_BACKUP" ]; then
        cp -a "$GHOSTTY_DIR" "$GHOSTTY_BACKUP" 2>&1 | tee -a "$log"
        echo "${NOTE:-[NOTE]} - Backed up Ghostty config to $GHOSTTY_BACKUP." 2>&1 | tee -a "$log"
      fi
    fi
    mkdir -p "$GHOSTTY_DIR"
    install -m 0644 "$GHOSTTY_SRC" "$GHOSTTY_DEST" 2>&1 | tee -a "$log"
    if [ -f "$GHOSTTY_DIR/wallust.conf" ]; then
      sed -i -E 's/^(\\s*palette\\s*=\\s*)([0-9]{1,2}):/\\1\\2=/' "$GHOSTTY_DIR/wallust.conf" 2>&1 | tee -a "$log" || true
    fi

    # Bundled themes: some distros ship Ghostty without its built-in theme
    # collection (share/ghostty/themes), which makes `theme = <name>` fail at
    # launch. Install ours into the user themes dir so the shipped default
    # resolves everywhere. Existing user themes are never overwritten.
    local GHOSTTY_THEMES_SRC="$base/config/ghostty/themes"
    if [ -d "$GHOSTTY_THEMES_SRC" ]; then
      mkdir -p "$GHOSTTY_DIR/themes"
      local theme_file theme_name
      for theme_file in "$GHOSTTY_THEMES_SRC"/*; do
        [ -f "$theme_file" ] || continue
        theme_name="$(basename "$theme_file")"
        if [ -e "$GHOSTTY_DIR/themes/$theme_name" ]; then
          continue
        fi
        cp -f "$theme_file" "$GHOSTTY_DIR/themes/$theme_name" 2>&1 | tee -a "$log" || true
        echo "${OK:-[OK]} - Installed Ghostty theme: ${MAGENTA:-}$theme_name${RESET:-}" 2>&1 | tee -a "$log"
      done
    fi
  else
    echo "${ERROR:-[ERROR]} - $GHOSTTY_SRC not found; skipping Ghostty config install." 2>&1 | tee -a "$log"
  fi

  # WezTerm
  local WEZTERM_SRC="$base/config/wezterm/wezterm.lua"
  local WEZTERM_DIR="${XDG_CONFIG_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}}/wezterm"
  local WEZTERM_DEST="$WEZTERM_DIR/wezterm.lua"
  if [ -f "$WEZTERM_SRC" ]; then
    mkdir -p "$WEZTERM_DIR"
    install -m 0644 "$WEZTERM_SRC" "$WEZTERM_DEST" 2>&1 | tee -a "$log"
  else
    echo "${ERROR:-[ERROR]} - $WEZTERM_SRC not found; skipping WezTerm config install." 2>&1 | tee -a "$log"
  fi
}

apply_editor_selection_to_userconfigs() {
  local log="${1:-/dev/null}"
  local base="${DOTFILES_DIR:-.}"
  local cfg_home="${XDG_CONFIG_HOME:-$HOME/.config}"
  local editor="${KOOLDOTS_SELECTED_EDITOR:-}"
  local visual="${KOOLDOTS_SELECTED_VISUAL:-}"

  [ -z "$editor" ] && [ -z "$visual" ] && return 0

  # The Hyprlang 01-UserDefaults.conf no longer ships (removed with the other
  # .conf files), so the editor/visual default is written to the Lua file only.
  local lua_defaults_files=()
  [ -f "$base/config/hypr/UserConfigs/user_defaults.lua" ] && lua_defaults_files+=("$base/config/hypr/UserConfigs/user_defaults.lua")
  [ -f "$cfg_home/hypr/UserConfigs/user_defaults.lua" ] && lua_defaults_files+=("$cfg_home/hypr/UserConfigs/user_defaults.lua")

  for lf in "${lua_defaults_files[@]}"; do
    if [ -n "$editor" ]; then
      if grep -q 'KOOLDOTS_DEFAULTS\.edit' "$lf"; then
        sed -i "s/^[[:space:]]*KOOLDOTS_DEFAULTS\.edit[[:space:]]*=.*/KOOLDOTS_DEFAULTS.edit = \"$editor\"/" "$lf"
      fi
    fi
    if [ -n "$visual" ]; then
      if grep -q 'KOOLDOTS_DEFAULTS\.visual' "$lf"; then
        sed -i "s/^[[:space:]]*KOOLDOTS_DEFAULTS\.visual[[:space:]]*=.*/KOOLDOTS_DEFAULTS.visual = \"$visual\"/" "$lf"
      fi
    fi
  done
}

choose_default_editor() {
  local log="$1"
  local base="${DOTFILES_DIR:-.}"
  local editor_set=0

  if [ "${EXPRESS_MODE:-0}" -eq 1 ] || [ "${RUN_MODE:-}" = "express" ]; then
    echo "${NOTE:-[NOTE]} Express mode: keeping existing editor settings (manage anytime via Rofi Quick Settings: SUPER+SHIFT+E)." 2>&1 | tee -a "$log"
    return 0
  fi

  local cfg_home="${XDG_CONFIG_HOME:-$HOME/.config}"
  local user_def_lua="$cfg_home/hypr/UserConfigs/user_defaults.lua"
  if [ "${RUN_MODE:-}" = "upgrade" ] && [ -f "$user_def_lua" ]; then
    local current_edit
    current_edit=$(sed -nE 's/^[[:space:]]*KOOLDOTS_DEFAULTS\.edit[[:space:]]*=[[:space:]]*["'"'"']([^"'"'"']*)["'"'"'].*/\1/p' "$user_def_lua" | tail -n1)
    if [ -n "$current_edit" ]; then
      echo "${NOTE:-[NOTE]} Existing editor '$current_edit' preserved from user_defaults.lua (manage anytime via Rofi Quick Settings: SUPER+SHIFT+E)." 2>&1 | tee -a "$log"
      return 0
    fi
  fi

  update_editor() {
    local editor=$1
    export KOOLDOTS_SELECTED_EDITOR="$editor"
    apply_editor_selection_to_userconfigs "$log"
    echo "${OK:-[OK]} Default editor set to ${MAGENTA:-}$editor${RESET:-}." 2>&1 | tee -a "$log"
  }
  if command -v nvim &>/dev/null; then
    printf "${INFO:-[INFO]} ${MAGENTA:-}neovim${RESET:-} is detected as installed\n"
    if ! read -r -p "${CAT:-[ACTION]} Do you want to make ${MAGENTA:-}neovim${RESET:-} the default editor? (y/N): " EDITOR_CHOICE </dev/tty; then
      :
    elif [[ "$EDITOR_CHOICE" == "y" || "$EDITOR_CHOICE" == "Y" ]]; then
      update_editor "nvim"
      editor_set=1
    fi
  fi
  printf "\n"
  if [[ "$editor_set" -eq 0 ]] && command -v vim &>/dev/null; then
    printf "${INFO:-[INFO]} ${MAGENTA:-}vim${RESET:-} is detected as installed\n"
    if read -r -p "${CAT:-[ACTION]} Do you want to make ${MAGENTA:-}vim${RESET:-} the default editor? (y/N): " EDITOR_CHOICE </dev/tty; then
      if [[ "$EDITOR_CHOICE" == "y" || "$EDITOR_CHOICE" == "Y" ]]; then
        update_editor "vim"
        editor_set=1
      fi
    fi
  fi

  local visual_choice=""
  local visual_value=""
  local prompt_visual_input=0
  if [[ -n "${VISUAL:-}" ]]; then
    printf "${INFO:-[INFO]} VISUAL is currently set to ${MAGENTA:-}%s${RESET:-}\\n" "${VISUAL}"
    if read -r -p "${CAT:-[ACTION]} Use this as Quick Settings VISUAL editor? (Y/n): " visual_choice </dev/tty; then
      if [[ "$visual_choice" != [Nn]* ]]; then
        visual_value="${VISUAL}"
      else
        prompt_visual_input=1
      fi
    fi
  else
    prompt_visual_input=1
  fi

  if [[ "$prompt_visual_input" -eq 1 ]]; then
    printf "${INFO:-[INFO]} Optional GUI editor for Quick Settings (examples: neovide, geany, code, codium).\\n"
    if read -r -p "${CAT:-[ACTION]} Enter VISUAL editor command or leave empty to skip: " visual_choice </dev/tty; then
      visual_value="$visual_choice"
    fi
  fi

  if [[ -n "$visual_value" ]]; then
    export KOOLDOTS_SELECTED_VISUAL="$visual_value"
    apply_editor_selection_to_userconfigs "$log"
    echo "${OK:-[OK]} VISUAL editor set to ${MAGENTA:-}$visual_value${RESET:-}." 2>&1 | tee -a "$log"
  else
    export KOOLDOTS_SELECTED_VISUAL=""
    apply_editor_selection_to_userconfigs "$log"
    echo "${NOTE:-[NOTE]} VISUAL editor not set (optional)." 2>&1 | tee -a "$log"
  fi
}

# Install waybar-weather on non-NixOS: prefer Arch AUR, otherwise copy prebuilt asset to /usr/bin
install_waybar_weather_binary() {
  local log="$1"
  local APP_NAME="waybar-weather"
  local INSTALL_PATH="/usr/bin/${APP_NAME}"
  local ASSET="${SCRIPT_DIR:-.}/assets/${APP_NAME}.gz"

  # Helper: log wrappers may not be defined here; reuse INFO/WARN/ERROR if available
  _log() { echo "[${APP_NAME}] $*" 2>&1 | tee -a "$log"; }
  _warn() { echo "[${APP_NAME}] WARN: $*" 1>&2 | tee -a "$log"; }
  _err() { echo "[${APP_NAME}] ERROR: $*" 1>&2 | tee -a "$log"; }

  # NixOS handled by a separate helper
  if grep -qi '^ID=nixos' /etc/os-release 2>/dev/null; then
    _warn "NixOS detected. Use install_waybar_weather_nixos instead."
    return 0
  fi

  # Sudo handling for /usr/bin and /usr/local/bin
  local SUDO=""
  if [[ $EUID -ne 0 ]]; then
    if command -v sudo >/dev/null 2>&1; then
      SUDO="sudo"
    else
      _err "sudo not available; cannot write to ${INSTALL_PATH} as non-root"
      return 1
    fi
  fi

  if grep -qi '^ID=arch' /etc/os-release 2>/dev/null; then
    if command -v pacman >/dev/null 2>&1 && pacman -Qi waybar-weather >/dev/null 2>&1; then
      _log "waybar-weather already installed via pacman."
      return 0
    fi

    # If no package is installed but a static binary exists, remove it before AUR install
    if [ -x /usr/bin/waybar-weather ] || [ -x /usr/local/bin/waybar-weather ]; then
      _log "Removing waybar-weather static binary"
      ${SUDO} rm -f /usr/bin/waybar-weather /usr/local/bin/waybar-weather || _warn "Failed to remove existing waybar-weather binary."
    fi

    if command -v yay >/dev/null 2>&1; then
      _log "Attempting to install AUR package 'waybar-weather' via yay"
      if yay -S --noconfirm waybar-weather; then
        _log "AUR install succeeded."
        return 0
      else
        _warn "AUR install failed; will fall back to bundled asset."
      fi
    else
      _warn "yay not found on Arch; falling back to bundled asset."
    fi
  fi

  # Asset path validation
  if [[ ! -f "$ASSET" ]]; then
    _err "Asset not found: $ASSET"
    return 1
  fi
  if ! command -v gzip >/dev/null 2>&1; then
    _err "Missing required command: gzip"
    return 1
  fi


  _log "Installing prebuilt binary to ${INSTALL_PATH} from ${ASSET}"
  if ${SUDO} sh -c "tmp=\$(mktemp '${INSTALL_PATH}.XXXXXX') && gzip -dc '$ASSET' > \"\$tmp\" && chmod 0755 \"\$tmp\" && mv -f \"\$tmp\" '${INSTALL_PATH}'"; then
    if "${INSTALL_PATH}" -h >/dev/null 2>&1; then
      _log "Installed ${APP_NAME} successfully."
    else
      _warn "${APP_NAME} installed, but a basic self-check did not run."
    fi
  else
    _err "Failed to install ${APP_NAME} to ${INSTALL_PATH}"
    return 1
  fi
}

# Install waybar-weather on NixOS using Go from the system (no version checks)
install_waybar_weather_nixos() {
  local log="$1"
  local APP_NAME="waybar-weather"
  local DEST="$HOME/.local/bin/${APP_NAME}"

  _log() { echo "[${APP_NAME}] $*" 2>&1 | tee -a "$log"; }
  _warn() { echo "[${APP_NAME}] WARN: $*" 1>&2 | tee -a "$log"; }
  _err() { echo "[${APP_NAME}] ERROR: $*" 1>&2 | tee -a "$log"; }

  if ! grep -qi '^ID=nixos' /etc/os-release 2>/dev/null; then
    _warn "Not NixOS; skipping NixOS-specific build."
    return 0
  fi

  if ! command -v go >/dev/null 2>&1; then
    _err "Go toolchain not found in PATH. Ensure NixOS-Hyprland provides go, then re-run."
    return 1
  fi
  if ! command -v git >/dev/null 2>&1; then
    _err "git not found; install git and retry."
    return 1
  fi

  local tmp
  tmp=$(mktemp -d)
  trap 'rm -rf "${tmp}"' RETURN

  _log "Cloning waybar-weather source"
  if ! git clone --depth 1 https://github.com/wneessen/waybar-weather.git "${tmp}/src" >/dev/null 2>&1; then
    _err "git clone failed"
    return 1
  fi

  if ! (
    cd "${tmp}/src" || { _err "cd failed"; exit 1; }
    _log "Fetching modules"
    go mod download >/dev/null 2>&1 || _warn "go mod download returned non-zero; continuing"
    _log "Building ${APP_NAME}"
    CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o "${APP_NAME}" ./cmd/${APP_NAME}
  ); then
    _err "go build failed"
    return 1
  fi

  mkdir -p "$HOME/.local/bin"
  install -m 0755 "${APP_NAME}" "${DEST}" || { _err "install to ${DEST} failed"; return 1; }

  if printf '%s' "$PATH" | grep -q "$HOME/.local/bin"; then
    :
  else
    _warn "~/.local/bin is not in PATH; add it so Waybar can find ${APP_NAME}."
  fi

  if "${DEST}" -h >/dev/null 2>&1; then
    _log "Installed ${APP_NAME} to ${DEST}"
  else
    _warn "${APP_NAME} installed, but a basic self-check did not run."
  fi
}

# Wrapper: choose NixOS builder or non-NixOS installer automatically
install_waybar_weather() {
  local log="$1"
  if grep -qi '^ID=nixos' /etc/os-release 2>/dev/null; then
    install_waybar_weather_nixos "$log"
  else
    install_waybar_weather_binary "$log"
  fi
}

# Install butterpal from the bundled asset.
#
# butterpal is an alternative palette source, not the default, so nothing here
# is fatal: a problem is a warning and the dots install carries on with wallust.
#
# NixOS is skipped on purpose. The asset is dynamically linked against glibc,
# so it cannot run there; a flake is expected to provide it instead. That is
# why it goes to /usr/local/bin and not /usr/bin - the same place a locally
# built binary would land.
install_butterpal_binary() {
  local log="${1:-/dev/null}"
  local APP_NAME="butterpal"
  local INSTALL_PATH="/usr/local/bin/${APP_NAME}"
  local ASSET="${SCRIPT_DIR:-.}/assets/${APP_NAME}.gz"

  _log() { echo "[${APP_NAME}] $*" 2>&1 | tee -a "$log"; }
  _warn() { echo "[${APP_NAME}] WARN: $*" 1>&2 | tee -a "$log"; }

  # Already there, from this asset or a package: leave it alone.
  #
  # PATH first, then the two places a package or a local build lands. An
  # install can run under sudo with a PATH that holds neither, and unpacking a
  # second copy into /usr/local/bin would then shadow the packaged one.
  local existing=""
  existing="$(command -v "$APP_NAME" 2>/dev/null || true)"
  if [ -z "$existing" ]; then
    local candidate
    for candidate in "/usr/bin/$APP_NAME" "/usr/local/bin/$APP_NAME"; do
      if [ -x "$candidate" ]; then
        existing="$candidate"
        break
      fi
    done
  fi
  if [ -n "$existing" ]; then
    _log "already installed at ${existing}."
    return 0
  fi

  if grep -qi '^ID=nixos' /etc/os-release 2>/dev/null; then
    _log "NixOS detected; skipping the bundled binary. It needs a flake."
    return 0
  fi

  if [ ! -f "$ASSET" ]; then
    _warn "asset not found: $ASSET"
    return 0
  fi
  if ! command -v gzip >/dev/null 2>&1; then
    _warn "gzip not found; cannot unpack $ASSET"
    return 0
  fi

  local SUDO=""
  if [ "$EUID" -ne 0 ]; then
    if command -v sudo >/dev/null 2>&1; then
      SUDO="sudo"
    else
      _warn "sudo not available; cannot write to ${INSTALL_PATH}"
      return 0
    fi
  fi

  _log "Installing to ${INSTALL_PATH} from ${ASSET}"
  if ${SUDO} sh -c "tmp=\$(mktemp '${INSTALL_PATH}.XXXXXX') && gzip -dc '$ASSET' > \"\$tmp\" && chmod 0755 \"\$tmp\" && mv -f \"\$tmp\" '${INSTALL_PATH}'"; then
    if "${INSTALL_PATH}" --version >/dev/null 2>&1; then
      _log "Installed ${APP_NAME} successfully."
    else
      _warn "${APP_NAME} installed, but a basic self-check did not run."
    fi
  else
    _warn "Failed to install ${APP_NAME} to ${INSTALL_PATH}"
  fi
  return 0
}

# Install Oh My Zsh (and bundled theme templates) when zsh is used and OMZ is missing.
# Uses --unattended --keep-zshrc so it never blocks the script, doesn't hijack the user's
# shell immediately, and preserves the existing .zshrc.
ensure_oh_my_zsh() {
  local log="${1:-/dev/null}"
  local user_shell
  user_shell="$(basename "${SHELL:-}")"

  # Only trigger if the user's shell is zsh or zsh is installed
  if [ "$user_shell" != "zsh" ] && ! command -v zsh >/dev/null 2>&1; then
    return 0
  fi

  # Skip if Oh My Zsh is already installed in any standard location
  local candidate
  for candidate in \
    "${ZSH:-}" \
    "$HOME/.oh-my-zsh" \
    "${ZDOTDIR:-$HOME}/.oh-my-zsh" \
    "${XDG_DATA_HOME:-$HOME/.local/share}/oh-my-zsh" \
    "/usr/share/oh-my-zsh" \
    "/usr/share/ohmyzsh" \
    "/opt/oh-my-zsh"; do
    if [ -n "$candidate" ] && [ -d "$candidate/themes" ]; then
      echo "${INFO:-[INFO]} Oh My Zsh themes already present at $candidate" 2>&1 | tee -a "$log"
      return 0
    fi
  done

  # Verify network / download tools before attempting install
  if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
    echo "${WARN:-[WARN]} curl/wget not found; cannot install Oh My Zsh theme templates." 2>&1 | tee -a "$log"
    return 1
  fi
  if ! command -v git >/dev/null 2>&1; then
    echo "${WARN:-[WARN]} git not found; cannot install Oh My Zsh theme templates." 2>&1 | tee -a "$log"
    return 1
  fi

  echo "${INFO:-[INFO]} Oh My Zsh not found - installing theme templates to ~/.oh-my-zsh..." 2>&1 | tee -a "$log"

  local install_cmd
  if command -v curl >/dev/null 2>&1; then
    install_cmd='curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh'
  else
    install_cmd='wget -qO- https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh'
  fi

  # Run unattended without changing the default shell or overwriting .zshrc
  if sh -c "$($install_cmd)" "" --unattended --keep-zshrc 2>&1 | tee -a "$log"; then
    echo "${OK:-[OK]} Oh My Zsh theme templates installed successfully." 2>&1 | tee -a "$log"
    return 0
  else
    echo "${WARN:-[WARN]} Oh My Zsh installation failed; theme switcher may only show 'Random'." 2>&1 | tee -a "$log"
    return 1
  fi
}

# Install GTK themes and icons by default (~/.themes and ~/.icons)
# Sourced from https://github.com/LinuxBeginnings/GTK-themes-icons.git
install_gtk_themes() {
  local log="${1:-/dev/null}"
  local repo_url="${GTK_THEMES_REPO:-https://github.com/LinuxBeginnings/GTK-themes-icons.git}"

  if [ "${GTK_THEMES_FORCE_UPDATE:-0}" -ne 1 ]; then
    if [ -d "$HOME/.themes/Flat-Remix-GTK-Blue-Dark" ] && \
       [ -d "$HOME/.icons/Bibata-Modern-Ice" ] && \
       [ -d "$HOME/.icons/Flat-Remix-Blue-Dark" ]; then
      echo "${INFO:-[INFO]} GTK themes and icons already installed." 2>&1 | tee -a "$log"
      return 0
    fi
  fi

  if ! command -v git >/dev/null 2>&1; then
    echo "${WARN:-[WARN]} git not found; skipping GTK themes installation." 2>&1 | tee -a "$log"
    return 1
  fi
  if ! command -v tar >/dev/null 2>&1; then
    echo "${WARN:-[WARN]} tar not found; skipping GTK themes installation." 2>&1 | tee -a "$log"
    return 1
  fi
  if ! command -v unzip >/dev/null 2>&1; then
    echo "${WARN:-[WARN]} unzip not found; skipping GTK themes installation." 2>&1 | tee -a "$log"
    return 1
  fi

  echo "${INFO:-[INFO]} Installing GTK themes and icons from ${SKY_BLUE:-}${repo_url}${RESET:-}..." 2>&1 | tee -a "$log"

  local clone_dir
  clone_dir=$(mktemp -d "${TMPDIR:-/tmp}/gtk-themes.XXXXXX") || return 1

  if git clone --depth 1 --single-branch "$repo_url" "$clone_dir/GTK-themes-icons" 2>&1 | tee -a "$log"; then
    if [ -f "$clone_dir/GTK-themes-icons/auto-extract.sh" ]; then
      chmod +x "$clone_dir/GTK-themes-icons/auto-extract.sh" 2>/dev/null || true
      if (cd "$clone_dir/GTK-themes-icons" && bash ./auto-extract.sh >>"$log" 2>&1); then
        echo "${OK:-[OK]} Extracted GTK Themes & Icons to ~/.icons & ~/.themes directories" 2>&1 | tee -a "$log"
        rm -rf "$clone_dir"
        return 0
      else
        echo "${ERROR:-[ERROR]} Extracting GTK themes failed; check $log" 2>&1 | tee -a "$log"
      fi
    else
      echo "${ERROR:-[ERROR]} auto-extract.sh missing from GTK themes repository." 2>&1 | tee -a "$log"
    fi
  else
    echo "${WARN:-[WARN]} Download failed for GTK themes and icons." 2>&1 | tee -a "$log"
  fi

  rm -rf "$clone_dir"
  return 1
}
