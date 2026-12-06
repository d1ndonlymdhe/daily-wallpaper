# Daily Wallpaper

This script downloads the featured wallpaper from Muzei and sets it as the
desktop background. It supports macOS, KDE Plasma, GNOME, XFCE, MATE, Sway,
and other X11 desktops through `feh`.

## Requirements

- Bash, `curl`, and `jq` (`jq` can be installed on macOS with `brew install jq`)
- The wallpaper-setting command for your desktop:
  - macOS: built-in `osascript`
  - KDE Plasma: `plasma-apply-wallpaperimage` and `kwriteconfig6`
  - GNOME or MATE: `gsettings`
  - XFCE: `xfconf-query`
  - Sway: `swaymsg`
  - Other X11 desktops: `feh`

On Linux, the script uses `XDG_CURRENT_DESKTOP` or `DESKTOP_SESSION` to detect
the desktop environment. On macOS, it uses `osascript` to set the picture for
all desktops. It stores downloaded wallpapers in `~/.wallpapers/`.

## Linux install

Run these commands from the repository directory. The service path is filled
in from the current directory:

```bash
mkdir -p ~/.config/systemd/user
sed "s|@SCRIPT_PATH@|$PWD/daily-wallpaper.sh|" \
  systemd/user/daily-wallpaper.service \
  > ~/.config/systemd/user/daily-wallpaper.service
cp systemd/user/daily-wallpaper.timer ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now daily-wallpaper.timer
```

The timer runs daily at midnight local time. If the user service manager was
not running at a scheduled time, `Persistent=true` causes one run after it
starts again.

To run it immediately:

```bash
systemctl --user start daily-wallpaper.service
```

Check the timer and service logs with:

```bash
systemctl --user list-timers daily-wallpaper.timer
journalctl --user -u daily-wallpaper.service
```

## Uninstall

Stop and disable the timer, remove the installed units, and reload the user
service manager:

```bash
systemctl --user disable --now daily-wallpaper.timer
rm -f ~/.config/systemd/user/daily-wallpaper.timer \
  ~/.config/systemd/user/daily-wallpaper.service
systemctl --user daemon-reload
systemctl --user reset-failed
```

Uninstalling does not remove downloaded wallpapers from `~/.wallpapers/`.

## macOS install

Run these commands from the repository directory. The LaunchAgent path is
filled in from the current directory:

```bash
mkdir -p ~/Library/LaunchAgents
sed "s|@SCRIPT_PATH@|$PWD/daily-wallpaper.sh|" \
  launchd/com.daily-wallpaper.plist \
  > ~/Library/LaunchAgents/com.daily-wallpaper.plist
launchctl bootstrap "gui/$(id -u)" \
  "$HOME/Library/LaunchAgents/com.daily-wallpaper.plist"
```

The agent runs once when loaded and daily at 9:00 AM local time. If the Mac is
asleep at the scheduled time, launchd runs the missed job after wake. If it was
powered off, the next login loads the agent and runs it.

To run it manually or inspect its status:

```bash
launchctl kickstart -k "gui/$(id -u)/com.daily-wallpaper"
launchctl print "gui/$(id -u)/com.daily-wallpaper"
```

## macOS uninstall

Unload the agent and remove its installed plist:

```bash
launchctl bootout "gui/$(id -u)" \
  "$HOME/Library/LaunchAgents/com.daily-wallpaper.plist"
rm -f ~/Library/LaunchAgents/com.daily-wallpaper.plist
```

Uninstalling does not remove downloaded wallpapers from `~/.wallpapers/`.
