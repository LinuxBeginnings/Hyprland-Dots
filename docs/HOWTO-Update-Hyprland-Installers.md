# How to update `Distro-Hyprland` installer

## Before updating dotfiles you should verify you're Kooldots Hyprland is fully updated.

> Note: It's STRONGLY suggested before updating Hyprland dotfiles, that your OS is fully up-to-date.

- Updating:

- Change to the installer directory.

- Arch:

  ```bash
  cd ~/Arch-Hyprland
  git stash && git pull
  install-scripts/update-deps.sh
  ```

- Fedora:

  ```bash
  cd ~/Fedora-Hyprland
  git stash && git pull
  install-scripts/update-deps.sh
  ```

- Ubuntu:

  ```bash
  cd ~/Ubuntu-Hyprland
  git stash && git pull
  install-scripts/update-deps.sh
  ```

- Debian:

  ```bash
  cd ~/Debian-Hyprland
  git stash && git pull
  install-scripts/update-deps.sh
  # Build current Hyprland version
  # Make sure the result status is `SUCCESS`
  ./update-hyprland.sh --no-fetch --install --source
  # Close apps and reboot system
  ```

- Nixos:
  ```bash
  cd ~/NixOS-Hyprland
  git stash && git pull
  rebuild
  ```
