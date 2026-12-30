#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Copy helpers split into phases to keep copy.sh lean.

# Helper: configure distro-specific fastfetch config if available
_configure_fastfetch_distro_config() {
  local log="${1:-/dev/null}"
  local ff_dir="${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch"
  [ -d "$ff_dir" ] || return 0

  local distro_id=""
  local id_like=""
  if [ -f /etc/os-release ]; then
    distro_id=$(grep -E '^ID=' /etc/os-release | cut -d= -f2 | tr -d '"'\''')
    id_like=$(grep -E '^ID_LIKE=' /etc/os-release | cut -d= -f2 | tr -d '"'\''')
  fi

  local target_cfg=""
  if [ -n "$distro_id" ] && [ -f "$ff_dir/kooldots-${distro_id}.jsonc" ]; then
    target_cfg="$ff_dir/kooldots-${distro_id}.jsonc"
  elif [ -n "$id_like" ]; then
    for like in $id_like; do
      if [ -f "$ff_dir/kooldots-${like}.jsonc" ]; then
        target_cfg="$ff_dir/kooldots-${like}.jsonc"
        break
      fi
    done
  fi

  if [ -n "$target_cfg" ]; then
    cp -f "$target_cfg" "$ff_dir/config.jsonc" 2>&1 | tee -a "$log"
    echo -e "${OK:-[OK]} - Applied $(basename "$target_cfg") as fastfetch config.jsonc" 2>&1 | tee -a "$log"
  fi
}

# Fastfetch image logo -------------------------------------------------------
# The shipped configs name images/default.png, so one stable file covers every
# distro: the picture that matches this host is copied over it, and no config
# has to be rewritten to change the logo. A derivative resolves to the base the
# repo ships art for (Mint, Zorin and Pop!_OS to Ubuntu; EndeavourOS and CachyOS
# to Arch), mirroring the DISTRO_ICONS map in KoolSettingsEngine.py.
_fastfetch_image_stem() {
  local id="${1:-}"
  case "${id,,}" in
  # Arch family
  arch | archlinux | archarm | artix | endeavouros | manjaro | garuda | cachyos | \
    arcolinux | blackarch | archcraft | rebornos | chimeraos | steamos)
    echo arch
    ;;
  # Debian family
  debian | kali | mx | antix | devuan | raspbian | raspberrypi | deepin | lmde | \
    parrot | proxmox | pureos | trisquel)
    echo debian
    ;;
  # Ubuntu family
  ubuntu | linuxmint | mint | zorin | pop | pop-os | popos | elementary | neon | \
    kubuntu | xubuntu | lubuntu | ubuntu-mate | ubuntustudio | budgie | peppermint | \
    tuxedo | regolith | bodhi)
    echo ubuntu
    ;;
  # Fedora / RHEL family
  fedora | nobara | bazzite | ultramarine | rhel | redhat | centos | rocky | \
    almalinux | alma | ol | qubes | amzn | azurelinux | scientific | eurolinux)
    echo fedora
    ;;
  # Gentoo family
  gentoo | funtoo | sabayon | calculate)
    echo gentoo
    ;;
  nixos)
    echo nixos
    ;;
  *) return 1 ;;
  esac
}

# Print the `"logo"` object of a fastfetch config, braces included.
_fastfetch_logo_block() {
  local cfg="$1"
  [ -f "$cfg" ] || return 0
  awk '
    !inlogo && /^[[:space:]]*"logo"[[:space:]]*:[[:space:]]*\{/ { inlogo = 1 }
    inlogo {
      print
      depth += gsub(/\{/, "{") - gsub(/\}/, "}")
      if (depth <= 0) exit
    }
  ' "$cfg"
}

# True when the installed config cannot show the distro image: the built-in
# small logo is still enabled, or the image it names is gone. Only a path inside
# our own images directory is repaired; a custom logo is left alone.
_fastfetch_logo_needs_refresh() {
  local cfg="$1" block source path
  block="$(_fastfetch_logo_block "$cfg")"
  [ -n "$block" ] || return 1

  if printf '%s\n' "$block" | grep -qE '^[[:space:]]*"type"[[:space:]]*:[[:space:]]*"small"'; then
    return 0
  fi

  source="$(printf '%s\n' "$block" | sed -nE 's/^[[:space:]]*"source"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | head -n1)"
  [ -n "$source" ] || return 1

  case "$source" in
  */fastfetch/images/*)
    path="${source/#\~/$HOME}"
    path="${path//\$HOME/$HOME}"
    [ -f "$path" ] || return 0
    ;;
  esac
  return 1
}

# Replace the logo block with the shipped image logo, leaving every other line
# of the config untouched. Only called for a config that cannot show the image.
_fastfetch_rewrite_logo_block() {
  local cfg="$1" tmp
  tmp="$(mktemp)" || return 1
  if awk '
      !done && /^[[:space:]]*"logo"[[:space:]]*:[[:space:]]*\{/ {
        ind = $0
        sub(/[^[:space:]].*$/, "", ind)
        inlogo = 1
        done = 1
        print ind "\"logo\": {"
        print ind "  \"type\": \"kitty-direct\","
        print ind "  \"source\": \"$HOME/.config/fastfetch/images/default.png\","
        print ind "  // \"type\": \"small\","
        print ind "  \"width\": 20,"
        print ind "  \"height\": 10,"
        print ind "  \"padding\": {"
        print ind "    \"top\": 3,"
        print ind "    \"left\": 1,"
        print ind "  },"
        print ind "},"
      }
      inlogo {
        depth += gsub(/\{/, "{") - gsub(/\}/, "}")
        if (depth <= 0) inlogo = 0
        next
      }
      { print }
    ' "$cfg" >"$tmp"; then
    cat "$tmp" >"$cfg"
    rm -f "$tmp"
    return 0
  fi
  rm -f "$tmp"
  return 1
}

# Repair an installed config that was left on one of the old per-distro image
# names, or on the built-in small logo. The rest of the file is preserved.
_fastfetch_ensure_image_logo() {
  local cfg="${1:-${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch/config.jsonc}"
  local log="${2:-/dev/null}"

  [ -f "$cfg" ] || return 0
  _fastfetch_logo_needs_refresh "$cfg" || return 0
  if _fastfetch_rewrite_logo_block "$cfg"; then
    echo "${OK:-[OK]} - Repaired the fastfetch logo block in ${YELLOW:-}$cfg${RESET:-}" 2>&1 | tee -a "$log"
  fi
}

# Point images/default.png at this distro's picture. Runs on install, upgrade
# and express, so the logo matches the host whichever workflow was chosen.
_set_fastfetch_distro_logo() {
  local log="${1:-/dev/null}"
  local base="${DOTFILES_DIR:-.}"
  local src_dir="$base/config/fastfetch/images"
  local ff_dir="${XDG_CONFIG_HOME:-$HOME/.config}/fastfetch"
  local dst_dir="$ff_dir/images"
  local fallback="linux-icon-box.png"
  local os_release="${KOOLDOTS_OS_RELEASE:-/etc/os-release}"

  [ -d "$src_dir" ] || return 0
  [ -d "$ff_dir" ] || return 0
  mkdir -p "$dst_dir"

  # Refresh the installed image set first: an upgrade that kept an older
  # fastfetch directory has to gain a newly added image before it is picked.
  local img
  for img in "$src_dir"/*.png "$src_dir"/*.jpeg "$src_dir"/*.jpg "$src_dir"/*.webp; do
    [ -f "$img" ] || continue
    cp -f "$img" "$dst_dir/" 2>&1 | tee -a "$log"
  done

  local id="" id_like="" stem="" word candidate ext file=""
  if [ -f "$os_release" ]; then
    id="$(sed -nE 's/^ID=//p' "$os_release" | tail -n1 | sed -E "s/^[\"']//; s/[\"']\$//")"
    id_like="$(sed -nE 's/^ID_LIKE=//p' "$os_release" | tail -n1 | sed -E "s/^[\"']//; s/[\"']\$//")"
  fi

  stem="$(_fastfetch_image_stem "$id" || true)"
  if [ -z "$stem" ]; then
    for word in $id_like; do
      stem="$(_fastfetch_image_stem "$word" || true)"
      [ -n "$stem" ] && break
    done
  fi

  # An exact ID image wins over the family, so new art only needs the file
  # dropped in. The extension is probed because the Ubuntu image is a .jpeg.
  for candidate in "$id" "$stem"; do
    [ -n "$candidate" ] || continue
    for ext in png jpeg jpg webp; do
      if [ -f "$src_dir/$candidate.$ext" ]; then
        file="$candidate.$ext"
        break 2
      fi
    done
  done

  [ -n "$file" ] || file="$fallback"
  if [ ! -f "$src_dir/$file" ]; then
    echo "${WARN:-[WARN]} - Fastfetch logo image missing: $file" 2>&1 | tee -a "$log"
    return 0
  fi

  cp -f "$src_dir/$file" "$dst_dir/default.png" 2>&1 | tee -a "$log"
  echo "${OK:-[OK]} - Fastfetch logo image set to ${YELLOW:-}$file${RESET:-}" 2>&1 | tee -a "$log"

  _fastfetch_ensure_image_logo "$ff_dir/config.jsonc" "$log"
}

copy_phase1() {
  local log="$1"
  local run_mode="${2:-${RUN_MODE:-}}"
  local base="${DOTFILES_DIR:-.}"
  local dirs="fastfetch swaync"
  for DIR2 in $dirs; do
    local DIRPATH="${XDG_CONFIG_HOME:-$HOME/.config}/$DIR2"
    if [ -d "$DIRPATH" ]; then
      if [ "$run_mode" = "express" ]; then
        echo -e "${NOTE:-[NOTE]} - Express mode: keeping existing ${YELLOW:-}$DIR2${RESET:-} config." 2>&1 | tee -a "$log"
        if [ "$DIR2" = "fastfetch" ] && [ ! -f "$DIRPATH/config.jsonc" ]; then
          _configure_fastfetch_distro_config "$log"
        fi
        continue
      fi
      while true; do
        printf "\n${INFO:-[INFO]} Found ${YELLOW:-}$DIR2${RESET:-} config found in ${XDG_CONFIG_HOME:-$HOME/.config}/\n"
        echo -n "${CAT:-[ACTION]} Do you want to replace ${YELLOW:-}$DIR2${RESET:-} config? (y/n): "
        read DIR1_CHOICE
        case "$DIR1_CHOICE" in
        [Yy]*)
          BACKUP_DIR=$(get_backup_dirname)
          mv "$DIRPATH" "$DIRPATH-backup-$BACKUP_DIR" 2>&1 | tee -a "$log"
          echo -e "${NOTE:-[NOTE]} - Backed up $DIR2 to $DIRPATH-backup-$BACKUP_DIR." 2>&1 | tee -a "$log"
          cp -r "$base/config/$DIR2" "${XDG_CONFIG_HOME:-$HOME/.config}/$DIR2" 2>&1 | tee -a "$log"
          echo -e "${OK:-[OK]} - Replaced $DIR2 with new configuration." 2>&1 | tee -a "$log"
          if [ "$DIR2" = "fastfetch" ]; then
            _configure_fastfetch_distro_config "$log"
          fi
          break
          ;;
        [Nn]*)
          echo -e "${NOTE:-[NOTE]} - Skipping ${YELLOW:-}$DIR2${RESET:-}" 2>&1 | tee -a "$log"
          break
          ;;
        *) echo -e "${WARN:-[WARN]} - Invalid choice. Please enter Y or N." ;;
        esac
      done
    else
      cp -r "$base/config/$DIR2" "${XDG_CONFIG_HOME:-$HOME/.config}/$DIR2" 2>&1 | tee -a "$log"
      echo -e "${OK:-[OK]} - Copy completed for ${YELLOW:-}$DIR2${RESET:-}" 2>&1 | tee -a "$log"
      if [ "$DIR2" = "fastfetch" ]; then
        _configure_fastfetch_distro_config "$log"
      fi
    fi
  done

  # The fastfetch logo image follows the distro on install and on upgrade,
  # including an express run that kept the existing fastfetch config.
  _set_fastfetch_distro_logo "$log"

  # Handle ~/.config/rofi: backup existing and ensure an empty directory exists
  local rofi_dir="${XDG_CONFIG_HOME:-$HOME/.config}/rofi"
  if [ -d "$rofi_dir" ]; then
    if [ -n "$(ls -A "$rofi_dir" 2>/dev/null)" ]; then
      BACKUP_DIR=$(get_backup_dirname)
      mv "$rofi_dir" "$rofi_dir-backup-$BACKUP_DIR" 2>&1 | tee -a "$log"
      echo -e "${NOTE:-[NOTE]} - Backed up rofi to $rofi_dir-backup-$BACKUP_DIR." 2>&1 | tee -a "$log"
      mkdir -p "$rofi_dir"
      echo -e "${OK:-[OK]} - Created empty rofi directory at $rofi_dir." 2>&1 | tee -a "$log"
      if [ -d "$rofi_dir-backup-$BACKUP_DIR/themes" ]; then
        mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/themes"
        for file in "$rofi_dir-backup-$BACKUP_DIR/themes"/*; do
          [ -e "$file" ] || continue
          cp -n "$file" "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/themes/" >>"$log" 2>&1 || true
        done || true
      fi
      if [ -f "$rofi_dir-backup-$BACKUP_DIR/0-shared-fonts.rasi" ] && [ ! -f "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/0-shared-fonts.rasi" ]; then
        cp "$rofi_dir-backup-$BACKUP_DIR/0-shared-fonts.rasi" "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/rofi/0-shared-fonts.rasi" >>"$log" 2>&1 || true
      fi
    fi
  else
    mkdir -p "$rofi_dir"
  fi
}

# Restore symlink targets and custom user-added configs/styles from a waybar
# backup directory into the freshly-copied waybar dir. Shared by both the
# normal in-place upgrade path and the legacy ~/.config/waybar migration path.
_restore_waybar_customizations() {
  local new_dir="$1"
  local backup_dir="$2"
  local file dir symlink symlink_target target_name target_file target_dir BACKUP_FILEw

  for file in "config" "style.css"; do
    symlink="$backup_dir/$file"
    target_file="$new_dir/$file"
    if [ -L "$symlink" ]; then
      symlink_target=$(readlink "$symlink")
      target_name=$(basename "$symlink_target")
      # Normalize legacy names if needed
      case "$target_name" in
        "[TOP] Default"|"[TOP] Default Laptop"|"[TOP] Default (old v"*)
          target_name="${target_name//\[TOP\] /TOP-}"
          target_name="${target_name// Laptop/-Laptop}"
          target_name="${target_name// (old v/-old-v}"
          target_name="${target_name//)/}"
          ;;
        "[BOT] Default"|"[BOT] Default Laptop")
          target_name="${target_name//\[BOT\] /BOT-}"
          target_name="${target_name// Laptop/-Laptop}"
          ;;
      esac
      if [ "$file" = "config" ] && [ -f "$new_dir/configs/$target_name" ]; then
        rm -f "$target_file" && ln -sf "$new_dir/configs/$target_name" "$target_file"
      elif [ "$file" = "style.css" ] && [ -f "$new_dir/style/$target_name" ]; then
        rm -f "$target_file" && ln -sf "$new_dir/style/$target_name" "$target_file"
      fi
    elif [ -f "$symlink" ]; then
      # If backup was a regular file with stale includes, patch them in-place
      rm -f "$target_file" && cp -f "$symlink" "$target_file"
      if [ "$file" = "config" ]; then
        sed -i 's#\$HOME/\.config/waybar/#$HOME/.config/hypr/waybar/#g; s#~/\.config/waybar/#~/.config/hypr/waybar/#g' "$target_file" 2>/dev/null || true
      elif [ "$file" = "style.css" ]; then
        sed -i -E 's#(@import[[:space:]]*["'"'"'])\.\./\.\./\.config/waybar/wallust/colors-waybar\.css(["'"'"'])#\1../../../.config/hypr/waybar/wallust/colors-waybar.css\2#g; s#\.config/waybar/#.config/hypr/waybar/#g' "$target_file" 2>/dev/null || true
      fi
    fi
  done
  for dir in "$backup_dir/configs"/*; do
    [ -e "$dir" ] || continue
    if [ -d "$dir" ]; then
      target_dir="$new_dir/configs/$(basename "$dir")"
      [ -d "$target_dir" ] || cp -r "$dir" "$new_dir/configs/"
    fi
  done
  for file in "$backup_dir/configs"/*; do
    [ -e "$file" ] || continue
    target_file="$new_dir/configs/$(basename "$file")"
    if [ ! -e "$target_file" ]; then
      cp "$file" "$new_dir/configs/"
      sed -i 's#\$HOME/\.config/waybar/#$HOME/.config/hypr/waybar/#g; s#~/\.config/waybar/#~/.config/hypr/waybar/#g' "$target_file" 2>/dev/null || true
    fi
  done || true
  for file in "$backup_dir/style"/*; do
    [ -e "$file" ] || continue
    if [ -d "$file" ]; then
      target_dir="$new_dir/style/$(basename "$file")"
      [ -d "$target_dir" ] || cp -r "$file" "$new_dir/style/"
    else
      target_file="$new_dir/style/$(basename "$file")"
      if [ ! -e "$target_file" ]; then
        cp "$file" "$new_dir/style/"
        sed -i -E 's#(@import[[:space:]]*["'"'"'])\.\./\.\./\.config/waybar/wallust/colors-waybar\.css(["'"'"'])#\1../../../.config/hypr/waybar/wallust/colors-waybar.css\2#g; s#\.config/waybar/#.config/hypr/waybar/#g' "$target_file" 2>/dev/null || true
      fi
    fi
  done || true
  if [ -d "$backup_dir/styles" ]; then
    mkdir -p "$new_dir/styles"
    for file in "$backup_dir/styles"/*; do
      [ -e "$file" ] || continue
      target_file="$new_dir/styles/$(basename "$file")"
      [ ! -e "$target_file" ] && cp -r "$file" "$target_file"
    done
  fi
  BACKUP_FILEw="$backup_dir/UserModules"
  [ -f "$BACKUP_FILEw" ] && cp -f "$BACKUP_FILEw" "$new_dir/UserModules"

  # Ensure config and style.css exist and are valid symlinks; if broken or missing, point to defaults
  if [ ! -e "$new_dir/config" ]; then
    local chassis
    chassis="$(detect_waybar_config 2>/dev/null || echo "desktop")"
    local d_cfg="$new_dir/configs/TOP-Default"
    [ "$chassis" = "laptop" ] && d_cfg="$new_dir/configs/TOP-Default-Laptop"
    [ -f "$d_cfg" ] && rm -f "$new_dir/config" && ln -sf "$d_cfg" "$new_dir/config"
  fi
  if [ ! -e "$new_dir/style.css" ]; then
    local d_stl="$new_dir/style/Extra-Prismatic-Glow.css"
    [ -f "$d_stl" ] && rm -f "$new_dir/style.css" && ln -sf "$d_stl" "$new_dir/style.css"
  fi
}

# Detect a waybar directory whose configs/modules/styles still reference the
# pre-migration "$HOME/.config/waybar/" path, or whose config/style.css links
# are broken, missing, or pointing to stale locations.
_waybar_dir_has_stale_paths() {
  local dir="$1"
  [ -d "$dir" ] || return 1

  # 1. Check if config or style.css symlinks point to legacy path or are broken
  for link in "$dir/config" "$dir/style.css"; do
    if [ -L "$link" ]; then
      local tgt
      tgt="$(readlink "$link" 2>/dev/null || true)"
      if [[ "$tgt" == *".config/waybar"* ]] || [ ! -e "$link" ]; then
        return 0
      fi
    elif [ -f "$link" ]; then
      # Regular file with stale includes is stale
      if grep -rq '\.config/waybar/' "$link" 2>/dev/null; then
        return 0
      fi
    elif [ ! -e "$link" ]; then
      return 0
    fi
  done

  # 2. Check if any file content inside directory has stale .config/waybar references
  if grep -rq '\.config/waybar/' "$dir" 2>/dev/null; then
    return 0
  fi

  return 1
}

# Repair legacy ~/.config/waybar/ path references in-place without deleting files
_repair_waybar_stale_paths() {
  local dir="$1"
  local log="${2:-/dev/null}"
  [ -d "$dir" ] || return 0

  # Replace pre-migration path strings ($HOME/.config/waybar/ and ~/.config/waybar/)
  while IFS= read -r -d '' f; do
    [ -f "$f" ] || continue
    sed -i 's#\$HOME/\.config/waybar/#$HOME/.config/hypr/waybar/#g; s#~/\.config/waybar/#~/.config/hypr/waybar/#g' "$f" 2>/dev/null || true
  done < <(grep -r -l -Z '\.config/waybar/' "$dir" 2>/dev/null || true)

  # Repair Wallust CSS imports in style/styles directories and top-level style.css
  local css_dirs=()
  [ -d "$dir/style" ] && css_dirs+=("$dir/style")
  [ -d "$dir/styles" ] && css_dirs+=("$dir/styles")
  if [ "${#css_dirs[@]}" -gt 0 ]; then
    while IFS= read -r -d '' css; do
      [ -f "$css" ] || continue
      sed -i -E 's#(@import[[:space:]]*[\"'\''])\.\./\.\./\.config/waybar/wallust/colors-waybar\.css([\"'\''])#\1../../../.config/hypr/waybar/wallust/colors-waybar.css\2#g; s#\.config/waybar/#.config/hypr/waybar/#g' "$css" 2>/dev/null || true
    done < <(grep -r -l -Z '\.config/waybar/' "${css_dirs[@]}" 2>/dev/null || true)
  fi
  if [ -f "$dir/style.css" ] && [ ! -L "$dir/style.css" ]; then
    sed -i -E 's#(@import[[:space:]]*[\"'\''])\.\./\.\./\.config/waybar/wallust/colors-waybar\.css([\"'\''])#\1../../../.config/hypr/waybar/wallust/colors-waybar.css\2#g; s#\.config/waybar/#.config/hypr/waybar/#g' "$dir/style.css" 2>/dev/null || true
  fi
}

# Ensure config and style.css exist and are valid symlinks; if broken or missing, point to defaults
_ensure_waybar_symlinks() {
  local dir="$1"
  local log="${2:-/dev/null}"

  # Fix config symlink if pointing to legacy path or broken
  if [ -L "$dir/config" ]; then
    local tgt
    tgt="$(readlink "$dir/config" 2>/dev/null || true)"
    if [[ "$tgt" == *".config/waybar"* ]] || [ ! -e "$dir/config" ]; then
      local base_name
      base_name="$(basename "$tgt" 2>/dev/null || true)"
      case "$base_name" in
        "[TOP] Default"|"[TOP] Default Laptop"|"[TOP] Default (old v"*)
          base_name="${base_name//\[TOP\] /TOP-}"
          base_name="${base_name// Laptop/-Laptop}"
          base_name="${base_name// (old v/-old-v}"
          base_name="${base_name//)/}"
          ;;
        "[BOT] Default"|"[BOT] Default Laptop")
          base_name="${base_name//\[BOT\] /BOT-}"
          base_name="${base_name// Laptop/-Laptop}"
          ;;
      esac
      rm -f "$dir/config"
      if [ -n "$base_name" ] && [ -f "$dir/configs/$base_name" ]; then
        ln -sf "$dir/configs/$base_name" "$dir/config"
      fi
    fi
  fi

  if [ ! -e "$dir/config" ]; then
    local chassis
    chassis="$(detect_waybar_config 2>/dev/null || echo "desktop")"
    local d_cfg="$dir/configs/TOP-Default"
    [ "$chassis" = "laptop" ] && d_cfg="$dir/configs/TOP-Default-Laptop"
    if [ -f "$d_cfg" ]; then
      rm -f "$dir/config"
      ln -sf "$d_cfg" "$dir/config"
      echo -e "${OK:-[OK]} - Initialized default waybar config link." 2>&1 | tee -a "$log"
    fi
  fi

  # Fix style.css symlink if pointing to legacy path or broken
  if [ -L "$dir/style.css" ]; then
    local tgt
    tgt="$(readlink "$dir/style.css" 2>/dev/null || true)"
    if [[ "$tgt" == *".config/waybar"* ]] || [ ! -e "$dir/style.css" ]; then
      local base_name
      base_name="$(basename "$tgt" 2>/dev/null || true)"
      rm -f "$dir/style.css"
      if [ -n "$base_name" ] && [ -f "$dir/style/$base_name" ]; then
        ln -sf "$dir/style/$base_name" "$dir/style.css"
      fi
    fi
  fi

  if [ ! -e "$dir/style.css" ]; then
    local d_stl="$dir/style/Extra-Prismatic-Glow.css"
    if [ -f "$d_stl" ]; then
      rm -f "$dir/style.css"
      ln -sf "$d_stl" "$dir/style.css"
      echo -e "${OK:-[OK]} - Initialized default waybar style link." 2>&1 | tee -a "$log"
    fi
  fi
}

# Sync repo-managed Waybar files into an already-installed waybar directory
# without clobbering user-created files. Files shipped by the repo (Modules,
# Modules*, configs/, style/) are refreshed, but anything that only exists in
# the user's install is left in place because rsync runs without --delete.
# User-owned and runtime-generated content is excluded so it is never
# overwritten: UserModules, generated wallust colors, and the top-level
# config/style.css symlinks (the user's active layout/style selection).
_rsync_waybar_system_files() {
  local target_dir="$1"
  local source_dir="$2"
  local log="${3:-/dev/null}"

  [ -d "$source_dir" ] || return 1
  [ -d "$target_dir" ] || return 1

  rsync -a \
    --exclude='/UserModules' \
    --exclude='/wallust/' \
    --exclude='/config' \
    --exclude='/style.css' \
    "$source_dir/" "$target_dir/" >>"$log" 2>&1
}

# Sync repo-managed Waybar files into an installed waybar directory
# using rsync without deleting user-created content. Repo files
# (Modules*, configs/, style/) are merged/updated in place.
# User-owned files (UserModules, config, style.css) and generated
# runtime files (wallust/) are preserved so user layouts, styles,
# and custom modules are never wiped or reset.
sync_waybar_config() {
  local log="${1:-/dev/null}"
  local base="${DOTFILES_DIR:-.}"
  local src_dir="$base/config/hypr/waybar"
  local dest_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar"

  [ -d "$src_dir" ] || return 1
  mkdir -p "$dest_dir"

  # Non-destructive safety copy so nothing is ever unrecoverable
  local BACKUP_DIR
  BACKUP_DIR=$(get_backup_dirname)
  if [ -n "$(ls -A "$dest_dir" 2>/dev/null)" ] && [ ! -d "${dest_dir}-backup-$BACKUP_DIR" ]; then
    cp -r "$dest_dir" "${dest_dir}-backup-$BACKUP_DIR" 2>&1 | tee -a "$log"
    echo -e "${NOTE:-[NOTE]} - Backed up waybar to ${dest_dir}-backup-$BACKUP_DIR." 2>&1 | tee -a "$log"
  fi

  if _rsync_waybar_system_files "$dest_dir" "$src_dir" "$log"; then
    echo -e "${OK:-[OK]} - Merged ${YELLOW:-}waybar${RESET:-} files (user configs and styles preserved)." 2>&1 | tee -a "$log"
  else
    echo -e "${ERROR:-[ERROR]} - Failed to sync ${YELLOW:-}waybar${RESET:-} config." 2>&1 | tee -a "$log"
    return 1
  fi

  # Install UserModules template only if missing
  if [ ! -f "$dest_dir/UserModules" ] && [ -f "$src_dir/UserModules" ]; then
    cp -f "$src_dir/UserModules" "$dest_dir/UserModules" 2>&1 | tee -a "$log"
  fi

  # Repair legacy paths in place if detected
  if _waybar_dir_has_stale_paths "$dest_dir"; then
    echo -e "${NOTE:-[NOTE]} - Repairing legacy path references in ${YELLOW:-}$dest_dir${RESET:-} in-place..." 2>&1 | tee -a "$log"
    _repair_waybar_stale_paths "$dest_dir" "$log"
  fi

  # Ensure default config and style.css exist and are valid symlinks
  _ensure_waybar_symlinks "$dest_dir" "$log"

  return 0
}

copy_waybar() {
  local log="$1"
  local run_mode="${2:-${RUN_MODE:-}}"
  local base="${DOTFILES_DIR:-.}"
  local DIRW="waybar"
  local OLD_DIRPATHw="${XDG_CONFIG_HOME:-$HOME/.config}/$DIRW"
  local DIRPATHw="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/$DIRW"

  mkdir -p "$(dirname "$DIRPATHw")"

  # One-time migration: a pre-migration install has waybar at the legacy
  # top-level path (~/.config/waybar), but the new hypr-owned path
  # (~/.config/hypr/waybar) does not exist yet. Its configs/modules/styles
  # always reference the old "$HOME/.config/waybar/" path (correct for where
  # they used to live), which breaks the moment they're relocated to a new
  # parent directory -- so always back up, install a fresh repo copy, and
  # restore customizations on top. A bare relocate is never safe here.
  if [ -d "$OLD_DIRPATHw" ] && [ ! -d "$DIRPATHw" ]; then
    echo -e "${NOTE:-[NOTE]} - Detected legacy ${YELLOW:-}$OLD_DIRPATHw${RESET:-}; migrating it to ${YELLOW:-}$DIRPATHw${RESET:-}." 2>&1 | tee -a "$log"
    BACKUP_DIR=$(get_backup_dirname)
    cp -r "$OLD_DIRPATHw" "$OLD_DIRPATHw-backup-$BACKUP_DIR" 2>&1 | tee -a "$log"
    echo -e "${NOTE:-[NOTE]} - Backed up $DIRW to $OLD_DIRPATHw-backup-$BACKUP_DIR." 2>&1 | tee -a "$log"
    cp -r "$base/config/hypr/$DIRW" "$DIRPATHw" 2>&1 | tee -a "$log"
    _restore_waybar_customizations "$DIRPATHw" "$OLD_DIRPATHw-backup-$BACKUP_DIR"
    _repair_waybar_stale_paths "$DIRPATHw" "$log"
    rm -rf "$OLD_DIRPATHw"
    echo -e "${OK:-[OK]} - Migrated ${YELLOW:-}$DIRW${RESET:-} config to ${YELLOW:-}$DIRPATHw${RESET:-}." 2>&1 | tee -a "$log"
    return 0
  fi

  if [ -d "$DIRPATHw" ]; then
    # If broken legacy path references are present, repair in place via rsync merge
    if _waybar_dir_has_stale_paths "$DIRPATHw"; then
      echo -e "${WARN:-[WARN]} - ${YELLOW:-}$DIRPATHw${RESET:-} contains pre-migration path references (\$HOME/.config/waybar/...); merging updates and repairing in-place." 2>&1 | tee -a "$log"
      sync_waybar_config "$log"
      return 0
    fi

    if [ "$run_mode" = "express" ]; then
      echo -e "${NOTE:-[NOTE]} - Express mode: merging ${YELLOW:-}$DIRW${RESET:-} files via rsync (user configs and styles preserved)." 2>&1 | tee -a "$log"
      sync_waybar_config "$log"
      return 0
    fi

    while true; do
      echo -n "${CAT:-[ACTION]} Do you want to update ${YELLOW:-}$DIRW${RESET:-} config? (y/n): "
      read DIR1_CHOICE
      case "$DIR1_CHOICE" in
      [Yy]*)
        sync_waybar_config "$log"
        break
        ;;
      [Nn]*)
        echo -e "${NOTE:-[NOTE]} - Skipping ${YELLOW:-}$DIRW${RESET:-} config update." 2>&1 | tee -a "$log"
        break
        ;;
      *) echo -e "${WARN:-[WARN]} - Invalid choice. Please enter Y or N." ;;
      esac
    done
  else
    cp -r "$base/config/hypr/$DIRW" "$DIRPATHw" 2>&1 | tee -a "$log"
    _ensure_waybar_symlinks "$DIRPATHw" "$log"
    echo -e "${OK:-[OK]} - Copy completed for ${YELLOW:-}$DIRW${RESET:-}" 2>&1 | tee -a "$log"
  fi
}

copy_phase2() {
  local log="$1"
  local base="${DOTFILES_DIR:-.}"
  local DIR="btop cava hypr Kvantum nwg-dock-hyprland qt5ct qt6ct starship swappy wlogout yazi"

  # copy_waybar() (called before copy_phase2) already placed the final
  # waybar content at ~/.config/hypr/waybar (fresh copy, or backed-up and
  # restored from an existing/legacy install). Since waybar now lives
  # underneath hypr/, the blanket "hypr" backup+recopy below would otherwise
  # discard that work and replace it with an untouched repo copy. Stash it
  # aside and put it back once the hypr copy is done.
  local hypr_waybar_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar"
  local hypr_waybar_stash=""
  if [ -d "$hypr_waybar_dir" ]; then
    hypr_waybar_stash="$(mktemp -d "${TMPDIR:-/tmp}/kooldots-waybar-stash.XXXXXX")"
    mv "$hypr_waybar_dir" "$hypr_waybar_stash/waybar" 2>&1 | tee -a "$log"
  fi

  for DIR_NAME in $DIR; do
    local DIRPATH="${XDG_CONFIG_HOME:-$HOME/.config}/$DIR_NAME"
    if [ -d "$DIRPATH" ]; then
      echo -e "\n${NOTE:-[NOTE]} - Config for ${YELLOW:-}$DIR_NAME${RESET:-} found, attempting to back up."
      BACKUP_DIR=$(get_backup_dirname)
      mv "$DIRPATH" "$DIRPATH-backup-$BACKUP_DIR" 2>&1 | tee -a "$log"
    fi
    if [ -d "$base/config/$DIR_NAME" ]; then
      if [ "$DIR_NAME" = "hypr" ]; then
        rsync -a --exclude='/waybar' "$base/config/$DIR_NAME/" "${XDG_CONFIG_HOME:-$HOME/.config}/$DIR_NAME/" 2>&1 | tee -a "$log"
      else
        cp -r "$base/config/$DIR_NAME/" "${XDG_CONFIG_HOME:-$HOME/.config}/$DIR_NAME" 2>&1 | tee -a "$log"
      fi
      if [ "$DIR_NAME" = "gtk-3.0" ] && [ -n "$BACKUP_DIR" ] && [ -f "$DIRPATH-backup-$BACKUP_DIR/settings.ini" ]; then
        cp -n "$DIRPATH-backup-$BACKUP_DIR/settings.ini" "${XDG_CONFIG_HOME:-$HOME/.config}/gtk-3.0/settings.ini" 2>/dev/null || true
      fi
      echo "${OK:-[OK]} - Copy of config for ${YELLOW:-}$DIR_NAME${RESET:-} completed!" 2>&1 | tee -a "$log"
    else
      echo "${ERROR:-[ERROR]} - Directory config/$DIR_NAME does not exist to copy." 2>&1 | tee -a "$log"
    fi
  done

  if [ -n "$hypr_waybar_stash" ] && [ -d "$hypr_waybar_stash/waybar" ]; then
    rm -rf "$hypr_waybar_dir"
    mv "$hypr_waybar_stash/waybar" "$hypr_waybar_dir" 2>&1 | tee -a "$log"
    rmdir "$hypr_waybar_stash" 2>/dev/null || true
    echo -e "${NOTE:-[NOTE]} - Restored ${YELLOW:-}waybar${RESET:-} configuration (managed separately by copy_waybar())." 2>&1 | tee -a "$log"
  fi

  # Handle ~/.config/wallust like rofi migration:
  # keep wallust data under ~/.config/hypr/wallust and leave ~/.config/wallust empty
  local wallust_dir="${XDG_CONFIG_HOME:-$HOME/.config}/wallust"
  local hypr_wallust_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/wallust"
  if [ -d "$wallust_dir" ]; then
    if [ -n "$(ls -A "$wallust_dir" 2>/dev/null)" ]; then
      BACKUP_DIR=$(get_backup_dirname)
      mv "$wallust_dir" "$wallust_dir-backup-$BACKUP_DIR" 2>&1 | tee -a "$log"
      echo -e "${NOTE:-[NOTE]} - Backed up wallust to $wallust_dir-backup-$BACKUP_DIR." 2>&1 | tee -a "$log"
      mkdir -p "$wallust_dir" "$hypr_wallust_dir"
      rsync -a --ignore-existing "$wallust_dir-backup-$BACKUP_DIR/" "$hypr_wallust_dir/" 2>&1 | tee -a "$log" || true
      echo -e "${OK:-[OK]} - Migrated existing wallust files to ${YELLOW:-}$hypr_wallust_dir${RESET:-} and left ${YELLOW:-}$wallust_dir${RESET:-} empty." 2>&1 | tee -a "$log"
    fi
  else
    mkdir -p "$wallust_dir"
  fi
  # Clean up stale GTK-3 Wallust css overrides if present from older versions
  local gtk3_dir="${XDG_CONFIG_HOME:-$HOME/.config}/gtk-3.0"
  if [ -f "$gtk3_dir/colors-wallust.css" ]; then
    rm -f "$gtk3_dir/colors-wallust.css"
    if [ -f "$gtk3_dir/gtk.css" ]; then
      if ! grep -Ev '^[[:space:]]*(/\*.*\*/|@import[[:space:]]+[\x27"]colors-wallust\.css[\x27"];|[[:space:]]*)$' "$gtk3_dir/gtk.css" >/dev/null 2>&1; then
        rm -f "$gtk3_dir/gtk.css"
      else
        sed -i "/@import[[:space:]]*['\"]colors-wallust\.css['\"];/d" "$gtk3_dir/gtk.css" 2>/dev/null || true
      fi
    fi
  fi

  install_terminal_configs "$log"
}

# Sync repo-managed quickshell files into an already-installed quickshell
# directory without clobbering user-created content. Because rsync runs
# without --delete, repo files are refreshed while user-only files and
# directories (e.g. custom quickshell apps) are left untouched. The
# user-tunable/runtime files config.json and qml_color.json are preserved when
# present so a user's shell settings and generated theme colors are not reset
# on upgrade. A non-destructive safety copy is taken first.
sync_quickshell_config() {
  local log="${1:-/dev/null}"
  local base="${DOTFILES_DIR:-.}"
  local src_dir="$base/config/quickshell"
  local dest_dir="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"

  [ -d "$src_dir" ] || return 1
  mkdir -p "$dest_dir"

  # Non-destructive safety copy so nothing is ever unrecoverable.
  local BACKUP_DIR
  BACKUP_DIR=$(get_backup_dirname)
  if [ -n "$(ls -A "$dest_dir" 2>/dev/null)" ] && [ ! -d "${dest_dir}-backup-$BACKUP_DIR" ]; then
    cp -r "$dest_dir" "${dest_dir}-backup-$BACKUP_DIR" 2>&1 | tee -a "$log"
    echo "${NOTE:-[NOTE]} - Backed up quickshell to ${dest_dir}-backup-$BACKUP_DIR." 2>&1 | tee -a "$log"
  fi

  # Refresh repo-managed files; exclude user-tunable/runtime files that exist.
  local rsync_args=(-a)
  local f
  for f in config.json qml_color.json; do
    if [ -f "$dest_dir/$f" ]; then
      rsync_args+=(--exclude="/$f")
    fi
  done

  if rsync "${rsync_args[@]}" "$src_dir/" "$dest_dir/" 2>&1 | tee -a "$log"; then
    echo "${OK:-[OK]} - Synced ${YELLOW:-}quickshell${RESET:-} files (user custom apps preserved)." 2>&1 | tee -a "$log"
  else
    echo "${ERROR:-[ERROR]} - Failed to sync ${YELLOW:-}quickshell${RESET:-} config." 2>&1 | tee -a "$log"
    return 1
  fi

  # Install defaults for preserved files only when they are missing.
  for f in config.json qml_color.json; do
    if [ ! -f "$dest_dir/$f" ] && [ -f "$src_dir/$f" ]; then
      cp -f "$src_dir/$f" "$dest_dir/$f" 2>&1 | tee -a "$log"
    fi
  done

  # Ensure bundled quickshell subdirectories exist if missing.
  local sub
  for sub in overview qs-hyprview network-widget keybinds wallpaper weather waybar-font control-center calculator wlogout-theme; do
    if [ ! -d "$dest_dir/$sub" ] && [ -d "$src_dir/$sub" ]; then
      echo "${INFO:-[INFO]} - Copying quickshell $sub config..." 2>&1 | tee -a "$log"
      cp -r "$src_dir/$sub" "$dest_dir/" 2>&1 | tee -a "$log"
    fi
  done

  return 0
}

# Fresh install default: enable Hyprland Lua entrypoint (next release is Lua-only).
enable_fresh_install_lua_config() {
  local log="${1:-/dev/null}"
  local hypr_dir
  local src_entry
  local base="${DOTFILES_DIR:-.}"
  hypr_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
  src_entry="$base/config/hypr/hyprland.lua"
  if [ ! -f "$src_entry" ] && [ -f "$base/config/hypr/hyprland.lua.disable" ]; then
    src_entry="$base/config/hypr/hyprland.lua.disable"
  fi

  mkdir -p "$hypr_dir"

  if [ -f "$hypr_dir/hyprland.lua" ]; then
    rm -f "$hypr_dir/hyprland.lua.disable" 2>/dev/null || true
    echo "${OK:-[OK]} - Fresh install: Hyprland Lua entrypoint already enabled." 2>&1 | tee -a "$log"
    return 0
  fi

  if [ -f "$hypr_dir/hyprland.lua.disable" ]; then
    mv -f "$hypr_dir/hyprland.lua.disable" "$hypr_dir/hyprland.lua"
    echo "${OK:-[OK]} - Fresh install: enabled default Hyprland Lua config (hyprland.lua)." 2>&1 | tee -a "$log"
    return 0
  fi

  if [ -f "$src_entry" ]; then
    cp -f "$src_entry" "$hypr_dir/hyprland.lua"
    echo "${OK:-[OK]} - Fresh install: installed default Hyprland Lua entrypoint from repo template." 2>&1 | tee -a "$log"
    return 0
  fi

  echo "${WARN:-[WARN]} - Fresh install: no hyprland.lua template found; Hyprlang (.conf) is no longer supported, so the config will not load until one exists." 2>&1 | tee -a "$log"
  return 1
}

# Run scripts/migrate-hypr-to-lua.sh after upgrade restores when approved.
migrate_hypr_to_lua_if_needed() {
  local log="${1:-/dev/null}"
  local migrate_flag="${2:-${MIGRATE_HYPR_TO_LUA:-0}}"
  local base="${DOTFILES_DIR:-.}"
  local migrate_script="$base/scripts/migrate-hypr-to-lua.sh"
  local hypr_dir
  hypr_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"

  if [ "$migrate_flag" != "1" ]; then
    echo "${NOTE:-[NOTE]} - LUA migration skipped by user choice." 2>&1 | tee -a "$log"
    return 0
  fi

  if [ ! -x "$migrate_script" ] && [ -f "$migrate_script" ]; then
    chmod +x "$migrate_script" 2>/dev/null || true
  fi

  if [ ! -f "$migrate_script" ]; then
    echo "${ERROR:-[ERROR]} - Migration script not found: $migrate_script" 2>&1 | tee -a "$log"
    return 1
  fi

  echo "${INFO:-[INFO]} - Migrating Hyprlang (.conf) configuration to LUA (.lua) via migrate-hypr-to-lua.sh..." 2>&1 | tee -a "$log"
  if "$migrate_script" --yes 2>&1 | tee -a "$log"; then
    echo "${OK:-[OK]} - Hyprland configuration migrated to LUA." 2>&1 | tee -a "$log"
    return 0
  fi

  echo "${ERROR:-[ERROR]} - LUA migration failed. Hyprlang (.conf) is no longer supported, so the config may not load." 2>&1 | tee -a "$log"
  if [ -f "$hypr_dir/hyprland.lua.disable" ] && [ ! -f "$hypr_dir/hyprland.lua" ]; then
    echo "${NOTE:-[NOTE]} - Lua entrypoint remains disabled at $hypr_dir/hyprland.lua.disable" 2>&1 | tee -a "$log"
  fi
  return 1
}

ensure_lua_keybinds() {
  local log="$1"
  local base="${DOTFILES_DIR:-.}"
  local src_root="$base/config/hypr"
  local dst_root="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
  local copied=0
  local rel_dir src_dir src_file rel_path dst_file

  for rel_dir in configs UserConfigs lua; do
    src_dir="$src_root/$rel_dir"
    [ -d "$src_dir" ] || continue

    while IFS= read -r -d '' src_file; do
      rel_path="${src_file#$src_root/}"
      dst_file="$dst_root/$rel_path"

      # UserConfigs are protected: only add missing templates
      if [ "$rel_dir" = "UserConfigs" ]; then
        if [ ! -f "$dst_file" ]; then
          mkdir -p "$(dirname "$dst_file")"
          if cp -f "$src_file" "$dst_file" 2>&1 | tee -a "$log"; then
            copied=1
            echo "${NOTE:-[NOTE]} - Added missing user config template: ${YELLOW:-}$rel_path${RESET:-}" 2>&1 | tee -a "$log"
          else
            echo "${ERROR:-[ERROR]} - Failed to add missing user config template: ${YELLOW:-}$rel_path${RESET:-}" 2>&1 | tee -a "$log"
          fi
        fi
      else
        # System directories (configs, lua): always sync/overwrite from repo
        mkdir -p "$(dirname "$dst_file")"
        if cp -f "$src_file" "$dst_file" 2>&1 | tee -a "$log"; then
          copied=1
          echo "${NOTE:-[NOTE]} - Synced system file: ${YELLOW:-}$rel_path${RESET:-}" 2>&1 | tee -a "$log"
        else
          echo "${ERROR:-[ERROR]} - Failed to sync system file: ${YELLOW:-}$rel_path${RESET:-}" 2>&1 | tee -a "$log"
        fi
      fi
    # display-layouts.json rides along with the Lua templates: it is a
    # UserConfigs file like the rest, and UserConfigs are only ever ADDED when
    # missing, so a user's saved display layouts are never overwritten.
    done < <(find "$src_dir" -maxdepth 1 -type f \
                  \( -name '*.lua' -o -name 'display-layouts.json' \) -print0)
  done

  # Sync root-level lua metadata and config files if present
  for root_lua in "$src_root"/*.lua; do
    [ -f "$root_lua" ] || continue
    local root_lua_name
    root_lua_name="$(basename "$root_lua")"
    if [ "$root_lua_name" != "hyprland.lua.disable" ]; then
      cp -f "$root_lua" "$dst_root/$root_lua_name" 2>&1 | tee -a "$log" || true
    fi
  done

  # Ensure canonical system window rules delegate to lua/window_rules.lua (all 93 rules)
  local sys_win_rules="$dst_root/configs/system_window_rules.lua"
  local src_win_rules="$src_root/configs/system_window_rules.lua"
  if [ -f "$src_win_rules" ]; then
    if [ ! -f "$sys_win_rules" ] || grep -q "No active window rules were found" "$sys_win_rules" 2>/dev/null || ! grep -q "window_rules\.lua" "$sys_win_rules" 2>/dev/null; then
      cp -f "$src_win_rules" "$sys_win_rules" 2>&1 | tee -a "$log" || true
      echo "${OK:-[OK]} - Ensured canonical system window rules: ${YELLOW:-}configs/system_window_rules.lua${RESET:-}" 2>&1 | tee -a "$log"
    fi
  fi

  # Patch existing user and system lua configs to fix startup readiness race condition
  for f in "$dst_root/UserConfigs"/*.lua "$dst_root/configs"/*.lua "$dst_root/lua"/*.lua; do
    [ -f "$f" ] || continue
    if grep -q 'break 2;' "$f" 2>/dev/null; then
      sed -i 's/break 2;/break;/g' "$f"
    fi
  done

  if [ "$copied" -eq 1 ]; then
    echo "${OK:-[OK]} - Lua files sync completed." 2>&1 | tee -a "$log"
  else
    echo "${INFO:-[INFO]} - Lua files check: up to date." 2>&1 | tee -a "$log"
  fi
}

# Carry the active rofi theme selection from a backup config.rasi into the
# freshly copied one.
#
# RofiThemeSelector.sh records the choice by appending `@theme "<path>"` to
# config.rasi and commenting the previous line out, so the selection lives in a
# file the installer replaces. That file is deliberately NOT restored wholesale:
# it also carries the `@import` lines a newer release may add. Only the one
# active `@theme` line is moved across.
_carry_rofi_theme_selection() {
  local new_config="$1" backup_config="$2" log="${3:-/dev/null}"
  local active name tmp

  [ -f "$new_config" ] || return 0
  [ -f "$backup_config" ] || return 0

  # The active theme is the LAST uncommented @theme line; a commented-out one
  # starts with `//` and is not matched here.
  active="$(grep -E '^[[:space:]]*@theme[[:space:]]' "$backup_config" 2>/dev/null | tail -n1 || true)"
  [ -n "$active" ] || return 0

  if [ "$(grep -E '^[[:space:]]*@theme[[:space:]]' "$new_config" 2>/dev/null | tail -n1 || true)" = "$active" ]; then
    return 0
  fi

  tmp="$(mktemp)" || return 1
  if awk -v line="$active" '
        !/^[[:space:]]*@theme[[:space:]]/ { print }
        END { print ""; print line }
      ' "$new_config" >"$tmp"; then
    cat "$tmp" >"$new_config"
    rm -f "$tmp"
    name="${active#*\"}"
    name="${name%\"}"
    name="$(basename "$name" .rasi)"
    echo "${OK:-[OK]} - Preserved the rofi theme selection: ${MAGENTA:-}$name${RESET:-}" 2>&1 | tee -a "$log"
    return 0
  fi
  rm -f "$tmp"
  return 1
}

# Restore Animations and Monitor Profiles plus key hypr files from backup
restore_hypr_assets() {
  local log="$1"
  local express_mode="$2"
  local base="${DOTFILES_DIR:-.}"

  local HYPR_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
  # Not `local`: see the note on get_backup_dirname. Shadowing the variable makes
  # this look for a backup suffix that no backup was created with.
  BACKUP_DIR=$(get_backup_dirname)
  local BACKUP_HYPR_PATH="$HYPR_DIR-backup-$BACKUP_DIR"

  if [ -d "$BACKUP_HYPR_PATH" ]; then
    local backup_mode="conf"
    local backup_lua_entry="$BACKUP_HYPR_PATH/hyprland.lua"
    local backup_lua_disabled="$BACKUP_HYPR_PATH/hyprland.lua.disable"
    if [ -f "$backup_lua_entry" ]; then
      backup_mode="lua"
    elif [ -f "$backup_lua_disabled" ]; then
      # Explicit conf marker used by migrate-hypr-to-lua.sh while Lua is disabled.
      backup_mode="conf"
    fi

    # Preserve Lua entrypoint only when the backup was already using Lua mode.
    # Do not auto-enable or disable Lua on fresh install (handled by enable_fresh_install_lua_config).
    local LUA_ENTRY_TEMPLATE="$base/config/hypr/hyprland.lua"
    if [ ! -f "$LUA_ENTRY_TEMPLATE" ] && [ -f "$base/config/hypr/hyprland.lua.disable" ]; then
      LUA_ENTRY_TEMPLATE="$base/config/hypr/hyprland.lua.disable"
    fi
    if [ "${RUN_MODE:-}" != "install" ]; then
      if [ "$backup_mode" = "lua" ]; then
        if [ -f "$LUA_ENTRY_TEMPLATE" ]; then
          cp -f "$LUA_ENTRY_TEMPLATE" "$HYPR_DIR/hyprland.lua" 2>&1 | tee -a "$log"
          echo "${OK:-[OK]} - Restored file: ${MAGENTA:-}hyprland.lua${RESET:-} (lua mode preserved from repo template)" 2>&1 | tee -a "$log"
        elif [ -f "$BACKUP_HYPR_PATH/hyprland.lua" ]; then
          cp -f "$BACKUP_HYPR_PATH/hyprland.lua" "$HYPR_DIR/hyprland.lua" 2>&1 | tee -a "$log"
          echo "${OK:-[OK]} - Restored file: ${MAGENTA:-}hyprland.lua${RESET:-} (lua mode preserved from backup)" 2>&1 | tee -a "$log"
        fi
      else
        rm -f "$HYPR_DIR/hyprland.lua" 2>/dev/null || true
        echo "${NOTE:-[NOTE]} - Conf mode detected; skipping Lua entrypoint restore." 2>&1 | tee -a "$log"
      fi
    fi

    if [ "$express_mode" -eq 1 ]; then
      echo "${NOTE:-[NOTE]} Express mode: preserving existing wallpaper effects from backup and skipping animations/monitor profile restores." 2>&1 | tee -a "$log"
      local BACKUP_WALLPAPER_DIR="$BACKUP_HYPR_PATH/wallpaper_effects"
      if [ -d "$BACKUP_WALLPAPER_DIR" ]; then
        rm -rf "$HYPR_DIR/wallpaper_effects"
        cp -r "$BACKUP_WALLPAPER_DIR" "$HYPR_DIR/" 2>&1 | tee -a "$log"
        echo "${OK:-[OK]} - Restored directory: ${MAGENTA:-}wallpaper_effects${RESET:-}" 2>&1 | tee -a "$log"
      fi
      if [ -f "$BACKUP_HYPR_PATH/.initial_startup_done" ]; then
        cp -f "$BACKUP_HYPR_PATH/.initial_startup_done" "$HYPR_DIR/.initial_startup_done" 2>&1 | tee -a "$log"
        echo "${OK:-[OK]} - Preserved initial startup marker to avoid first-boot resets." 2>&1 | tee -a "$log"
      fi
    else
      echo -e "\n${NOTE:-[NOTE]} Restoring ${SKY_BLUE:-}Animations & Monitor Profiles${RESET:-} into ${YELLOW:-}$HYPR_DIR${RESET:-}..."

      # Fresh installs should apply repo defaults; do not restore a previous wallpaper.
      # RUN_MODE is set by copy.sh (install|upgrade|express) and is visible here.
      # Note: animations is a system directory and remains managed by dotfiles (not restored from backup).
      local DIR_B=("Monitor_Profiles")
      if [ "${RUN_MODE:-}" != "install" ]; then
        DIR_B+=("wallpaper_effects")
      else
        echo "${NOTE:-[NOTE]} Fresh install: skipping restore of wallpaper_effects so default wallpaper applies." 2>&1 | tee -a "$log"
      fi

      for DIR_RESTORE in "${DIR_B[@]}"; do
        local BACKUP_SUBDIR="$BACKUP_HYPR_PATH/$DIR_RESTORE"
        if [ -d "$BACKUP_SUBDIR" ]; then
          cp -r "$BACKUP_SUBDIR" "$HYPR_DIR/" 2>&1 | tee -a "$log"
          echo "${OK:-[OK]} - Restored directory: ${MAGENTA:-}$DIR_RESTORE${RESET:-}" 2>&1 | tee -a "$log"
        fi
      done
    fi

    # Restore custom Rofi themes and configurations from backup
    local BACKUP_ROFI_DIR="$BACKUP_HYPR_PATH/rofi"
    if [ ! -d "$BACKUP_ROFI_DIR" ] && [ -d "${HYPR_DIR}-${BACKUP_DIR}/rofi" ]; then
      BACKUP_ROFI_DIR="${HYPR_DIR}-${BACKUP_DIR}/rofi"
    fi

    if [ -d "$BACKUP_ROFI_DIR" ]; then
      # 1. Restore custom themes in rofi/themes/
      if [ -d "$BACKUP_ROFI_DIR/themes" ]; then
        mkdir -p "$HYPR_DIR/rofi/themes"
        for theme_file in "$BACKUP_ROFI_DIR/themes"/*; do
          [ -e "$theme_file" ] || continue
          local theme_name
          theme_name="$(basename "$theme_file")"
          if [ ! -e "$HYPR_DIR/rofi/themes/$theme_name" ]; then
            cp -r "$theme_file" "$HYPR_DIR/rofi/themes/$theme_name" 2>&1 | tee -a "$log" || true
            echo "${OK:-[OK]} - Restored custom rofi theme: ${MAGENTA:-}$theme_name${RESET:-}" 2>&1 | tee -a "$log"
          fi
        done
      fi

      # 2. Restore any custom/extra files in rofi/ root
      for rofi_file in "$BACKUP_ROFI_DIR"/*; do
        [ -e "$rofi_file" ] || continue
        [ -d "$rofi_file" ] && continue
        local rname
        rname="$(basename "$rofi_file")"
        if [ ! -e "$HYPR_DIR/rofi/$rname" ]; then
          cp -r "$rofi_file" "$HYPR_DIR/rofi/$rname" 2>&1 | tee -a "$log" || true
          echo "${OK:-[OK]} - Restored custom rofi file: ${MAGENTA:-}$rname${RESET:-}" 2>&1 | tee -a "$log"
        fi
      done

      # 3. Carry the active theme selection into the freshly copied config.rasi.
      #    The file itself is the repo's, so a newer release's imports survive;
      #    only the @theme line the theme picker wrote is moved across.
      _carry_rofi_theme_selection "$HYPR_DIR/rofi/config.rasi" "$BACKUP_ROFI_DIR/config.rasi" "$log"
    fi

    # Keep monitor/workspace state across upgrades, including express mode.
    if [ "${RUN_MODE:-}" != "install" ]; then
      local LUA_USER_DIR="$HYPR_DIR/UserConfigs"
      mkdir -p "$LUA_USER_DIR"

      local BACKUP_LUA_MONITORS=""
      local BACKUP_LUA_WORKSPACES=""
      if [ -f "$BACKUP_HYPR_PATH/UserConfigs/monitors.lua" ]; then
        BACKUP_LUA_MONITORS="$BACKUP_HYPR_PATH/UserConfigs/monitors.lua"
      elif [ -f "$BACKUP_HYPR_PATH/lua/monitors.lua" ]; then
        BACKUP_LUA_MONITORS="$BACKUP_HYPR_PATH/lua/monitors.lua"
      fi
      if [ -f "$BACKUP_HYPR_PATH/UserConfigs/workspaces.lua" ]; then
        BACKUP_LUA_WORKSPACES="$BACKUP_HYPR_PATH/UserConfigs/workspaces.lua"
      elif [ -f "$BACKUP_HYPR_PATH/lua/workspaces.lua" ]; then
        BACKUP_LUA_WORKSPACES="$BACKUP_HYPR_PATH/lua/workspaces.lua"
      fi

      if [ -n "$BACKUP_LUA_MONITORS" ]; then
        cp -f "$BACKUP_LUA_MONITORS" "$LUA_USER_DIR/monitors.lua" 2>&1 | tee -a "$log"
        echo "${OK:-[OK]} - Restored file: ${MAGENTA:-}UserConfigs/monitors.lua${RESET:-}" 2>&1 | tee -a "$log"
      fi
      if [ -n "$BACKUP_LUA_WORKSPACES" ]; then
        cp -f "$BACKUP_LUA_WORKSPACES" "$LUA_USER_DIR/workspaces.lua" 2>&1 | tee -a "$log"
        echo "${OK:-[OK]} - Restored file: ${MAGENTA:-}UserConfigs/workspaces.lua${RESET:-}" 2>&1 | tee -a "$log"
      fi
    fi
  fi
}

# Restore the user's wlogout theme selection after copy_phase2 has replaced
# ~/.config/wlogout with the repo copy.
#
# RofiWlogoutTheme.sh records the choice in .current_theme and applies it by
# copying that theme's style.css, layout and icons over the active ones. Both
# the record and the applied files live under the directory the installer
# replaces, so without this an upgrade silently reverts wlogout to the default
# theme. The repo copy stays the base - a newer release may ship new presets -
# and the saved selection is re-applied on top of it.
restore_wlogout_selection() {
  local log="${1:-/dev/null}"
  local cfg_home="${XDG_CONFIG_HOME:-$HOME/.config}"
  local WLOGOUT_DIR="$cfg_home/wlogout"
  # Not `local`: see the note on get_backup_dirname.
  BACKUP_DIR="$(get_backup_dirname)"
  local backup="$WLOGOUT_DIR-backup-$BACKUP_DIR"

  [ -d "$WLOGOUT_DIR" ] || return 0
  [ -d "$backup" ] || return 0

  # A saved custom config and the blur preference are the user's, not the
  # repo's, and both live under the directory that was just replaced.
  if [ -d "$backup/themes/user_backup" ]; then
    mkdir -p "$WLOGOUT_DIR/themes"
    cp -rf "$backup/themes/user_backup" "$WLOGOUT_DIR/themes/" 2>&1 | tee -a "$log" || true
    echo "${OK:-[OK]} - Preserved the saved wlogout config (user_backup)." 2>&1 | tee -a "$log"
  fi
  if [ -f "$backup/.blur_radius" ]; then
    cp -f "$backup/.blur_radius" "$WLOGOUT_DIR/.blur_radius" 2>&1 | tee -a "$log" || true
  fi

  local theme=""
  if [ -f "$backup/.current_theme" ]; then
    theme="$(head -n1 "$backup/.current_theme" 2>/dev/null | tr -d '[:space:]')"
  fi
  if [ -z "$theme" ] || [ "$theme" = "default" ]; then
    return 0
  fi

  local applier="$cfg_home/hypr/scripts/RofiWlogoutTheme.sh"
  if [ ! -f "$applier" ]; then
    echo "${WARN:-[WARN]} - $applier is missing; wlogout is back on the default theme." 2>&1 | tee -a "$log"
    return 0
  fi

  local rc=0
  bash "$applier" --set "$theme" --silent >>"$log" 2>&1 || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "${OK:-[OK]} - Re-applied the wlogout theme: ${MAGENTA:-}$theme${RESET:-}" 2>&1 | tee -a "$log"
  else
    echo "${WARN:-[WARN]} - Could not re-apply the wlogout theme '$theme'; it is back on the default." 2>&1 | tee -a "$log"
  fi
  return 0
}

restore_user_configs() {
  local log="$1"
  local express_mode="$2"
  local old_version="$3"

  local DIRPATH="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
  # Not `local`: see the note on get_backup_dirname.
  BACKUP_DIR=$(get_backup_dirname)
  local BACKUP_DIR_PATH="$DIRPATH-backup-$BACKUP_DIR/UserConfigs"

  if [ -z "$BACKUP_DIR" ]; then
    echo "${ERROR:-[ERROR]} - Backup directory name is empty. Exiting." 2>&1 | tee -a "$log"
    exit 1
  fi

  if [ "${RUN_MODE:-}" = "install" ]; then
    if [ -d "$BACKUP_DIR_PATH" ]; then
      echo "${NOTE:-[NOTE]} Preserving existing UserConfigs directory during install." 2>&1 | tee -a "$log"
      rsync -a "$BACKUP_DIR_PATH/" "$DIRPATH/UserConfigs/" 2>&1 | tee -a "$log"
      echo "${OK:-[OK]} - UserConfigs directory preserved." 2>&1 | tee -a "$log"
    elif [ -d "${DIRPATH}-${BACKUP_DIR}/UserConfigs" ]; then
      echo "${NOTE:-[NOTE]} Preserving existing UserConfigs directory during install." 2>&1 | tee -a "$log"
      rsync -a "${DIRPATH}-${BACKUP_DIR}/UserConfigs/" "$DIRPATH/UserConfigs/" 2>&1 | tee -a "$log"
      echo "${OK:-[OK]} - UserConfigs directory preserved." 2>&1 | tee -a "$log"
    fi
    return
  fi

  if [ -d "$BACKUP_DIR_PATH" ]; then
    echo -e "${NOTE:-[NOTE]} Restoring previous ${MAGENTA:-}User-Configs${RESET:-}... " 2>&1 | tee -a "$log"
    if [ "$express_mode" -eq 1 ]; then
      echo "${NOTE:-[NOTE]} Express mode: restoring UserConfigs directory automatically." 2>&1 | tee -a "$log"
      rsync -a "$BACKUP_DIR_PATH/" "$DIRPATH/UserConfigs/" 2>&1 | tee -a "$log"
      echo "${OK:-[OK]} - UserConfigs directory restored." 2>&1 | tee -a "$log"
    else
      read -r -p "${CAT:-[ACTION]} Do you want to restore your previous UserConfigs directory? (Y/n): " restore_userconfigs_dir
      if [[ "$restore_userconfigs_dir" != [Nn]* ]]; then
        echo "${NOTE:-[NOTE]} Restoring UserConfigs directory..." 2>&1 | tee -a "$log"
        rsync -a "$BACKUP_DIR_PATH/" "$DIRPATH/UserConfigs/" 2>&1 | tee -a "$log"
        echo "${OK:-[OK]} - UserConfigs directory restored." 2>&1 | tee -a "$log"
      else
        echo "${NOTE:-[NOTE]} - Skipped restoring UserConfigs." 2>&1 | tee -a "$log"
      fi
    fi
  fi
}

restore_user_scripts() {
  local log="$1"
  local express_mode="$2"

  local DIRSHPATH="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
  # Not `local`: see the note on get_backup_dirname.
  BACKUP_DIR=$(get_backup_dirname)
  local BACKUP_DIR_PATH_S="$DIRSHPATH-backup-$BACKUP_DIR/UserScripts"

  if [ -z "$BACKUP_DIR" ]; then
    return 0
  fi

  # Check alternate backup path used by prepare_fresh_install_hypr
  if [ ! -d "$BACKUP_DIR_PATH_S" ] && [ -d "${DIRSHPATH}-${BACKUP_DIR}/UserScripts" ]; then
    BACKUP_DIR_PATH_S="${DIRSHPATH}-${BACKUP_DIR}/UserScripts"
  fi

  if [ ! -d "$BACKUP_DIR_PATH_S" ]; then
    return 0
  fi

  if [ "${RUN_MODE:-}" = "install" ]; then
    echo "${NOTE:-[NOTE]} Preserving existing UserScripts directory during install." 2>&1 | tee -a "$log"
    rsync -a "$BACKUP_DIR_PATH_S/" "$DIRSHPATH/UserScripts/" 2>&1 | tee -a "$log"
    echo "${OK:-[OK]} - UserScripts directory preserved." 2>&1 | tee -a "$log"
    chmod +x "$DIRSHPATH/UserScripts/"* 2>/dev/null || true
    return 0
  fi

  echo -e "${NOTE:-[NOTE]} Restoring previous ${MAGENTA:-}User-Scripts${RESET:-}... " 2>&1 | tee -a "$log"

  if [ "$express_mode" -eq 1 ]; then
    echo "${NOTE:-[NOTE]} Restoring UserScripts directory automatically." 2>&1 | tee -a "$log"
    rsync -a "$BACKUP_DIR_PATH_S/" "$DIRSHPATH/UserScripts/" 2>&1 | tee -a "$log"
    echo "${OK:-[OK]} - UserScripts directory restored." 2>&1 | tee -a "$log"
  else
    read -r -p "${CAT:-[ACTION]} Do you want to restore your previous UserScripts directory? (Y/n): " restore_userscripts_dir
    if [[ "$restore_userscripts_dir" != [Nn]* ]]; then
      echo "${NOTE:-[NOTE]} Restoring UserScripts directory..." 2>&1 | tee -a "$log"
      rsync -a "$BACKUP_DIR_PATH_S/" "$DIRSHPATH/UserScripts/" 2>&1 | tee -a "$log"
      echo "${OK:-[OK]} - UserScripts directory restored." 2>&1 | tee -a "$log"
    else
      echo "${NOTE:-[NOTE]} - Skipped restoring UserScripts." 2>&1 | tee -a "$log"
    fi
  fi

  chmod +x "$DIRSHPATH/UserScripts/"* 2>/dev/null || true
}

restore_terminal_configs() {
  local log="$1"
  local express_mode="$2"

  local GHOSTTY_DIR="${XDG_CONFIG_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}}/ghostty"
  # Not `local`: see the note on get_backup_dirname.
  BACKUP_DIR=$(get_backup_dirname)
  local GHOSTTY_BACKUP="$GHOSTTY_DIR-backup-$BACKUP_DIR"

  if [ -d "$GHOSTTY_BACKUP" ]; then
    if [ "$express_mode" -eq 1 ]; then
      echo "${NOTE:-[NOTE]} Express mode: automatically preserving Ghostty config from backup." 2>&1 | tee -a "$log"
      rm -rf "$GHOSTTY_DIR"
      cp -a "$GHOSTTY_BACKUP" "$GHOSTTY_DIR" 2>&1 | tee -a "$log"
      return
    fi

    echo -e "${NOTE:-[NOTE]} Restore previous ${MAGENTA:-}Ghostty${RESET:-} config?" 2>&1 | tee -a "$log"
    read -r -p "${CAT:-[ACTION]} Do you want to restore Ghostty config from backup? (y/N): " restore_ghostty
    if [[ "$restore_ghostty" == [Yy]* ]]; then
      rm -rf "$GHOSTTY_DIR"
      cp -a "$GHOSTTY_BACKUP" "$GHOSTTY_DIR" 2>&1 | tee -a "$log"
      echo "${OK:-[OK]} - Ghostty config restored." 2>&1 | tee -a "$log"
    else
      echo "${NOTE:-[NOTE]} - Skipped restoring Ghostty config." 2>&1 | tee -a "$log"
    fi
  fi
}
restore_hypr_files() {
  local log="$1"
  local express_mode="$2"

  local DIRPATH="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
  # Not `local`: see the note on get_backup_dirname.
  BACKUP_DIR=$(get_backup_dirname)
  local BACKUP_DIR_PATH_F="$DIRPATH-backup-$BACKUP_DIR"
  local FILES_2_RESTORE=("hyprlock.conf" "hypridle.conf")

  if [ -d "$BACKUP_DIR_PATH_F" ]; then
    if [ "$express_mode" -eq 1 ]; then
      echo "${NOTE:-[NOTE]} Express mode: automatically preserving hyprlock.conf and hypridle.conf from backup." 2>&1 | tee -a "$log"
      for FILE_RESTORE in "${FILES_2_RESTORE[@]}"; do
        local BACKUP_FILE="$BACKUP_DIR_PATH_F/$FILE_RESTORE"
        if [ -f "$BACKUP_FILE" ]; then
          cp -f "$BACKUP_FILE" "$DIRPATH/$FILE_RESTORE" 2>&1 | tee -a "$log"
        fi
      done
      return
    fi

    local has_any=0
    for FILE_RESTORE in "${FILES_2_RESTORE[@]}"; do
      [ -f "$BACKUP_DIR_PATH_F/$FILE_RESTORE" ] && has_any=1
    done
    if [ "$has_any" -eq 1 ]; then
      echo -e "\n${NOTE:-[NOTE]} Preserving customized hyprlock.conf / hypridle.conf from backup..." 2>&1 | tee -a "$log"
      for FILE_RESTORE in "${FILES_2_RESTORE[@]}"; do
        local BACKUP_FILE="$BACKUP_DIR_PATH_F/$FILE_RESTORE"
        if [ -f "$BACKUP_FILE" ]; then
          cp -f "$BACKUP_FILE" "$DIRPATH/$FILE_RESTORE" 2>&1 | tee -a "$log"
          echo "${OK:-[OK]} - Preserved previous $FILE_RESTORE from backup." 2>&1 | tee -a "$log"
        fi
      done
    fi
  fi
}
