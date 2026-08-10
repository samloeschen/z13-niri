#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
prefix="$HOME/.local"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}/z13-niri"
libexec_dir="$prefix/lib/z13-niri"
build_dir="$repo_dir/build"
config_only=false

case "${1:-}" in
    "") ;;
    --config-only) config_only=true ;;
    *) printf 'Usage: %s [--config-only]\n' "$0" >&2; exit 2 ;;
esac

for command in busctl cmp dbus-update-activation-environment find git gsettings install \
    kbuildsycoca6 kreadconfig6 kwriteconfig6 niri noctalia systemctl xdg-mime; do
    command -v "$command" >/dev/null 2>&1 || {
        printf 'Missing required command: %s\n' "$command" >&2
        exit 1
    }
done

mkdir -p "$build_dir"
if [ "$config_only" = false ]; then
    for command in cargo cc evtest flock jq make meson monitor-sensor ninja \
        notify-send pgrep setsid stdbuf udevadm; do
        command -v "$command" >/dev/null 2>&1 || {
            printf 'Missing required command: %s\n' "$command" >&2
            exit 1
        }
    done
    cc -O2 -Wall -Wextra -Werror -o "$build_dir/tabletmode" "$repo_dir/src/tabletmode.c"
    "$repo_dir/scripts/build-lisgd.sh" "$build_dir/lisgd"
    "$repo_dir/scripts/build-squeekboard.sh" "$build_dir/squeekboard"
fi

install -Dm755 "$repo_dir/bin/z13-niri" "$data_dir/bin/z13-niri"
install -Dm755 "$repo_dir/bin/noctalia-sync-gtk3-colors" \
    "$data_dir/bin/noctalia-sync-gtk3-colors"
install -Dm755 "$repo_dir/bin/noctalia-sync-sddm-wallpaper" \
    "$data_dir/bin/noctalia-sync-sddm-wallpaper"
install -Dm755 "$data_dir/bin/z13-niri" "$prefix/bin/z13-niri"
install -Dm755 "$data_dir/bin/noctalia-sync-gtk3-colors" \
    "$prefix/bin/noctalia-sync-gtk3-colors"
install -Dm755 "$data_dir/bin/noctalia-sync-sddm-wallpaper" \
    "$prefix/bin/noctalia-sync-sddm-wallpaper"
if [ "$config_only" = false ]; then
    install -Dm755 "$build_dir/tabletmode" "$libexec_dir/tabletmode"
    install -Dm755 "$build_dir/lisgd" "$libexec_dir/lisgd"
    install -Dm755 "$build_dir/squeekboard" "$libexec_dir/squeekboard"
fi

rm -rf "$data_dir/dotfiles"
rm -rf "$data_dir/system"
while IFS= read -r -d '' source_file; do
    relative_path=${source_file#"$repo_dir/dotfiles/"}
    install -Dm644 "$source_file" "$data_dir/dotfiles/$relative_path"
done < <(find "$repo_dir/dotfiles" -type f -print0)
"$repo_dir/scripts/fetch-noctalia-sublime.sh" \
    "$data_dir/dotfiles/.config/noctalia/templates/sublime-text"
"$repo_dir/scripts/prepare-sddm-theme.sh"
install -Dm644 "$repo_dir/config/mime-defaults.list" "$data_dir/mime-defaults.list"
install -Dm644 "$repo_dir/config/kconfig-settings.list" "$data_dir/kconfig-settings.list"
install -Dm644 "$repo_dir/config/sddm/10-wayland.conf" \
    "$data_dir/system/etc/sddm.conf.d/10-wayland.conf"
install -Dm644 "$repo_dir/config/sddm/virtualkbd.conf" \
    "$data_dir/system/etc/sddm.conf.d/virtualkbd.conf"
install -Dm644 "$repo_dir/config/sddm/zz-niri-theme.conf" \
    "$data_dir/system/etc/sddm.conf.d/zz-niri-theme.conf"
install -Dm644 "$repo_dir/config/sddm/template.conf" \
    "$data_dir/system/usr/share/sddm/themes/sddm-noctalia/template.conf"
install -Dm644 "$build_dir/sddm-noctalia-src/Main.qml" \
    "$data_dir/system/usr/share/sddm/themes/sddm-noctalia/Main.qml"
install -Dm644 "$build_dir/sddm-noctalia-src/metadata.desktop" \
    "$data_dir/system/usr/share/sddm/themes/sddm-noctalia/metadata.desktop"
while IFS= read -r -d '' source_file; do
    relative_path=${source_file#"$build_dir/sddm-noctalia-src/Assets/"}
    install -Dm644 "$source_file" \
        "$data_dir/system/usr/share/sddm/themes/sddm-noctalia/Assets/$relative_path"
done < <(find "$build_dir/sddm-noctalia-src/Assets" -type f -print0)
install -Dm644 "$repo_dir/config/tlp-z13.conf" \
    "$data_dir/system/etc/tlp.d/10-z13.conf"
install -Dm644 "$repo_dir/udev/71-z13-touchscreen.rules" \
    "$data_dir/system/etc/udev/rules.d/71-z13-touchscreen.rules"
rm -f "$data_dir/z13-tablet.kdl"

if [[ ":$PATH:" != *":$prefix/bin:"* ]]; then
    printf 'Warning: add %s/bin to PATH before starting niri.\n' "$prefix"
fi

"$prefix/bin/z13-niri" setup

if [ "$config_only" = false ] && command -v asusctl >/dev/null 2>&1; then
    if asusctl aura power keyboard --awake >/dev/null; then
        printf 'Enabled the detachable keyboard backlight while awake.\n'
    else
        printf 'Warning: could not enable the detachable keyboard backlight in asusd.\n' >&2
    fi
elif [ "$config_only" = false ]; then
    printf 'Keyboard backlight wake restore needs asusctl. Install it, then run:\n'
    printf '  asusctl aura power keyboard --awake\n'
fi

if [ "$config_only" = false ] && ! command -v squeekboard >/dev/null 2>&1; then
    printf 'On-screen keyboard missing. Install it with:\n'
    printf '  sudo pacman -S --needed squeekboard\n'
fi

if [ "$config_only" = false ] && [ ! -r /dev/input/z13-touchscreen ]; then
    printf 'Touch gestures need the device-specific udev rule. Run:\n'
    printf '  %s/install-system.sh\n' "$repo_dir"
fi

printf 'User configuration is installed and validated.\n'
