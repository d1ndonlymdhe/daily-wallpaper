#!/usr/bin/env bash

set -euo pipefail

# Check wallpaper directory exists
if [ ! -d "$HOME/.wallpapers" ]; then
    echo "Wallpaper directory does not exist. Creating it now..."
    mkdir -p "$HOME/.wallpapers"
fi

WALLPAPER_URL="https://muzei.co/featured"

# Get wallpaper info as json with failure handling
if ! WALLPAPER_INFO=$(curl --fail --silent --show-error --location "$WALLPAPER_URL"); then
    echo "Failed to fetch wallpaper info from $WALLPAPER_URL" >&2
    exit 1
fi

# Extract wallpaper URL from json stored in the field imageUri
WALLPAPER_IMAGE_URL=$(echo "$WALLPAPER_INFO" | jq -r '.imageUri')
if [ -z "$WALLPAPER_IMAGE_URL" ] || [ "$WALLPAPER_IMAGE_URL" = "null" ]; then
    echo "Wallpaper response did not contain an imageUri" >&2
    exit 1
fi

# Download to the wallpaper directory with timestamp
TIMESTAMP=$(date +%Y%m%d%H%M%S)
WALLPAPER_FILE="$HOME/.wallpapers/wallpaper_$TIMESTAMP.jpg"
if ! curl --fail --silent --show-error --location \
    --output "$WALLPAPER_FILE" "$WALLPAPER_IMAGE_URL"; then
    echo "Failed to download wallpaper from $WALLPAPER_IMAGE_URL" >&2
    rm -f "$WALLPAPER_FILE"
    exit 1
fi

set_gnome_wallpaper() {
    gsettings set org.gnome.desktop.background picture-uri "file://$WALLPAPER_FILE"
    if gsettings list-keys org.gnome.desktop.background |
        grep -qx "picture-uri-dark"; then
        gsettings set org.gnome.desktop.background picture-uri-dark \
            "file://$WALLPAPER_FILE"
    fi
    gsettings set org.gnome.desktop.background picture-options zoom
}

set_xfce_wallpaper() {
    local property
    while IFS= read -r property; do
        case "$property" in
            */last-image)
                xfconf-query -c xfce4-desktop -p "$property" \
                    --set "$WALLPAPER_FILE"
                xfconf-query -c xfce4-desktop -p \
                    "${property%/last-image}/image-style" --set 5
                ;;
        esac
    done < <(xfconf-query -c xfce4-desktop -l /backdrop)
}

set_mate_wallpaper() {
    gsettings set org.mate.background picture-filename "$WALLPAPER_FILE"
    gsettings set org.mate.background picture-options zoom
}

set_sway_wallpaper() {
    swaymsg -q "output * bg '$WALLPAPER_FILE' fill"
}

set_feh_wallpaper() {
    feh --bg-fill "$WALLPAPER_FILE"
}

set_macos_wallpaper() {
    osascript - "$WALLPAPER_FILE" <<'APPLESCRIPT'
on run argv
    set wallpaperFile to POSIX file (item 1 of argv)
    tell application "System Events"
        tell every desktop
            set picture to wallpaperFile
        end tell
    end tell
end run
APPLESCRIPT
}

if [ "$(uname -s)" = "Darwin" ]; then
    command -v osascript >/dev/null ||
        { echo "osascript is not available" >&2; exit 1; }
    set_macos_wallpaper
    exit 0
fi

desktop="${XDG_CURRENT_DESKTOP:-${DESKTOP_SESSION:-}}"
desktop=$(printf '%s' "$desktop" | tr '[:upper:]' '[:lower:]')

case "$desktop" in
    *kde*|*plasma*)
        command -v plasma-apply-wallpaperimage >/dev/null ||
            { echo "plasma-apply-wallpaperimage is not installed" >&2; exit 1; }
        command -v kwriteconfig6 >/dev/null ||
            { echo "kwriteconfig6 is not installed" >&2; exit 1; }
        plasma-apply-wallpaperimage "$WALLPAPER_FILE"
        kwriteconfig6 --file kscreenlockerrc --group Greeter \
            --group Wallpaper --group org.kde.image --group General \
            --key Image "file://$WALLPAPER_FILE"
        ;;
    *gnome*|*ubuntu*)
        command -v gsettings >/dev/null ||
            { echo "gsettings is not installed" >&2; exit 1; }
        set_gnome_wallpaper
        ;;
    *xfce*)
        command -v xfconf-query >/dev/null ||
            { echo "xfconf-query is not installed" >&2; exit 1; }
        set_xfce_wallpaper
        ;;
    *mate*)
        command -v gsettings >/dev/null ||
            { echo "gsettings is not installed" >&2; exit 1; }
        set_mate_wallpaper
        ;;
    *sway*)
        command -v swaymsg >/dev/null ||
            { echo "swaymsg is not installed" >&2; exit 1; }
        set_sway_wallpaper
        ;;
    *)
        command -v feh >/dev/null ||
            {
                echo "Unsupported desktop environment '$desktop'; install feh" >&2
                exit 1
            }
        set_feh_wallpaper
        ;;
esac
