#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

if [ "$EUID" -ne 0 ]; then
    "$repo_dir/scripts/prepare-sddm-theme.sh"
    exec pkexec "$0" --prepared "$(id -u)" "$(id -g)"
fi

if [ "${1:-}" != --prepared ] || [ "$#" -ne 3 ]; then
    printf 'Run install-system.sh as the desktop user; it will request privileges.\n' >&2
    exit 2
fi

desktop_uid=$2
desktop_gid=$3
theme_source="$repo_dir/build/sddm-noctalia-src"
theme_target=/usr/share/sddm/themes/sddm-noctalia

[ -f "$theme_source/Main.qml" ] || {
    printf 'Prepared SDDM source is missing: %s\n' "$theme_source" >&2
    exit 1
}

install -Dm644 "$repo_dir/udev/71-z13-touchscreen.rules" \
    /etc/udev/rules.d/71-z13-touchscreen.rules
install -Dm644 "$repo_dir/config/tlp-z13.conf" \
    /etc/tlp.d/10-z13.conf
install -Dm644 "$repo_dir/config/sddm/10-wayland.conf" \
    /etc/sddm.conf.d/10-wayland.conf
install -Dm644 "$repo_dir/config/sddm/virtualkbd.conf" \
    /etc/sddm.conf.d/virtualkbd.conf
install -Dm644 "$repo_dir/config/sddm/zz-niri-theme.conf" \
    /etc/sddm.conf.d/zz-niri-theme.conf

install -d -m755 "$theme_target/Assets"
cp -R "$theme_source/Assets/." "$theme_target/Assets/"
install -m644 "$theme_source/Main.qml" "$theme_source/metadata.desktop" "$theme_target/"
install -m644 "$repo_dir/config/sddm/template.conf" "$theme_target/template.conf"
if [ ! -f "$theme_target/theme.conf" ]; then
    install -m644 "$theme_source/theme.conf" "$theme_target/theme.conf"
fi
if [ ! -f "$theme_target/Assets/current-wallpaper" ]; then
    if [ -f /usr/share/noctalia/assets/noctalia-wallpaper.png ]; then
        install -m644 /usr/share/noctalia/assets/noctalia-wallpaper.png \
            "$theme_target/Assets/current-wallpaper"
    else
        install -m644 "$theme_source/Assets/background.png" \
            "$theme_target/Assets/current-wallpaper"
    fi
fi
chown "$desktop_uid:$desktop_gid" \
    "$theme_target/theme.conf" "$theme_target/Assets/current-wallpaper"

udevadm control --reload-rules
udevadm trigger --subsystem-match=input --action=add
udevadm settle
systemctl enable --now tlp.service tlp-pd.service
systemctl reload tlp.service
