#!/usr/bin/env bash
mkdir -p ~/.config/systemd/user
sed "s|@SCRIPT_PATH@|$PWD/daily-wallpaper.sh|" \
  systemd/user/daily-wallpaper.service \
  > ~/.config/systemd/user/daily-wallpaper.service
cp systemd/user/daily-wallpaper.timer ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now daily-wallpaper.timer