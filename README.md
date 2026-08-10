# z13-niri

Tablet integration for the 2025 ROG Flow Z13 (`GZ302EA`) running niri. It is
adapted from [fw12tab-niri](https://github.com/mechanicsunlocked/fw12tab-niri),
but uses the Z13's native ASUS interfaces rather than Framework-specific ACPI
and Intel pin-controller workarounds.

## Supported Hardware

This machine exposes all of the important tablet interfaces:

| Function | Z13 interface | Integration |
| --- | --- | --- |
| Tablet/laptop state | `asus-nb-wmi` `SW_TABLET_MODE` | direct low-overhead reader |
| Orientation | AMD Sensor Fusion Hub through `iio-sensor-proxy` | event-driven rotation |
| Touch | ELAN9008 touchscreen | pinned to `eDP-1`; follows transforms |
| Pen | ELAN9008 stylus digitizer | pinned to `eDP-1`; pressure/buttons remain native |
| Detachable keyboard | ASUS USB `0b05:1a30` | startup-state fallback; awake backlight policy |
| On-screen keyboard | pinned Squeekboard 1.43.1 input-method-v2 | tablet-only, gesture-controlled |
| Touch gestures | rotation-aware `lisgd` fork | edge navigation and overview control |

The GZ302EA firmware updates its switch state without reliably emitting an input
event, so neither niri's native switch binding nor a blocking event reader sees
every transition. A small unprivileged reader checks the kernel state ten times per
second, while still consuming events when available. Automatic rotation is
gated by tablet mode. Attaching the keyboard stops the
on-screen keyboard and restores the display to landscape. Detaching it applies
the current sensor orientation; Squeekboard starts only when requested by the
bottom-edge gesture.

## Install

On CachyOS/Arch:

```bash
sudo pacman -S --needed iio-sensor-proxy jq squeekboard libnotify evtest meson ninja rust asusctl tlp tlp-pd \
  dolphin xdg-desktop-portal xdg-desktop-portal-kde xdg-desktop-portal-gnome \
  xdg-desktop-portal-gtk kde-gtk-config sddm qt6-5compat qt6-virtualkeyboard
./install.sh
./install-system.sh
```

The system installer enables TLP and maps battery operation to TLP's
power-saver profile and the Z13's ASUS Quiet platform profile. AC operation
uses the Performance platform profile. Noctalia's power-profile control can
still switch profiles manually.

The user installer also reconciles the complete Niri/Noctalia desktop
configuration described below. To update only configuration without rebuilding
Squeekboard and `lisgd`, run:

```bash
./install.sh --config-only
```

The installer enables the detachable keyboard's `asusd` Aura power state while
the machine is awake. Without this, `asusd` can reapply `awake=false` when the
USB keyboard is re-enumerated after resume, leaving the backlight off even
though the keyboard and touchpad work. To apply the setting manually, run:

```bash
asusctl aura power keyboard --awake
```

`install.sh` validates and reloads Niri. A new login is only required for
applications that were already running with the old session environment.

## Managed Desktop Configuration

The repository is the source of truth for stable hand-authored desktop state:

- `dotfiles/.config/niri/`: complete modular stock-Niri configuration.
- `dotfiles/.config/noctalia/config.toml`: hooks and user templates.
- `dotfiles/.config/gtk-*`, `.gtkrc-2.0`, and `xsettingsd`: GTK appearance.
- `dotfiles/.config/xdg-desktop-portal/`: mixed Niri portal routing with the
  KDE file chooser.
- `dotfiles/.local/share/dbus-1/services/`: Dolphin's canonical
  `org.freedesktop.FileManager1` activation override.
- `config/mime-defaults.list`: application defaults applied with `xdg-mime`
  without replacing unrelated associations.
- `config/kconfig-settings.list`: stable KDE values merged into application-
  managed KConfig files.
- `config/sddm/` and the pinned SDDM patch: Wayland greeter, virtual keyboard,
  Noctalia palette/font integration, and widened clock header.

`z13-niri setup` is idempotent: it installs changed files, applies merged
settings, reloads D-Bus, imports the toolkit environment, rebuilds KDE's service
cache, validates Niri, and reloads running Niri and Noctalia instances.

`z13-niri doctor` checks both repository drift and effective state, including
MIME handlers, portal selection, Dolphin's D-Bus ownership, SDDM configuration,
Noctalia hooks, and tablet hardware.

Generated and runtime state intentionally remains outside repository control:

- Noctalia-generated Niri, GTK, Qt, KDE, Sublime, SDDM, and wallpaper outputs.
- `~/.local/state/noctalia/settings.toml`, which contains UI-managed state and
  monitor-specific coordinates.
- `~/.config/z13-niri/rotation-enabled` and files under `$XDG_RUNTIME_DIR`.
- The retired custom-Niri configuration, archived under
  `experiments/niri-touch/` and never installed.

The Sublime template is fetched from
`samloeschen/noctalia-sublime` at a pinned revision. The SDDM theme is fetched
from `Vorxiu/sddm-noctalia` at a pinned revision and patched before privileged
installation. Package or upstream changes therefore cannot silently replace
the selected behavior.

## Commands

| Command | Purpose |
| --- | --- |
| `z13-niri doctor` | Report sensor, switch, touch, pen, OSK, and daemon status |
| `z13-niri rotate-toggle` | Enable or disable rotation persistently |
| `z13-niri keyboard-toggle` | Force the OSK open or closed in tablet mode |
| `z13-niri setup` | Reconcile all managed user desktop configuration |
| `z13-niri tablet-watch` | Watch ASUS `SW_TABLET_MODE` changes directly |
| `z13-niri osk-watch` | Keep Squeekboard at the manually selected visibility |
| `z13-niri refresh-watch` | Use 180 Hz on AC power and 60 Hz on battery |
| `z13-niri gestures` | Run the rotation-aware edge and overview gestures |
| `z13-niri mode sync` | Re-read the tablet switch after startup/resume |
| `Z13_NIRI_DEBUG=1 z13-niri autorotate` | Show live orientation decisions |

Attaching the keyboard changes `SW_TABLET_MODE` to laptop mode and immediately
closes the OSK. The GZ302EA does not always emit a switch event, so the helper
also checks the kernel switch state every 100 ms.

If left and right rotation are reversed, set `Z13_NIRI_LEFT_TRANSFORM=270` and
`Z13_NIRI_RIGHT_TRANSFORM=90` in niri's environment.

## Touch Gestures

Niri 26.04 only implements multi-finger gestures for touchpads. This project
builds a pinned revision of the MIT-licensed `lisgd-niri` fork and grants the
active local session access to this ELAN touchscreen only. It does not add the
user to the security-sensitive `input` group. A local build patch removes the
fork's parent-death signal because niri starts commands through a short-lived
helper process.

| Touchscreen gesture | Niri action |
| --- | --- |
| One finger inward from left edge | Focus column left |
| One finger inward from right edge | Focus column right |
| One finger up from bottom edge | Open or close the OSK |
| Three fingers up | Toggle maximized column width |
| Four fingers up | Open overview |
| Four fingers down | Close overview |

The daemon observes touches without grabbing them. Applications still receive
the same touch sequence, which is a limitation until niri gains native
touchscreen gesture bindings.

## On-Screen Keyboard

The integration builds Squeekboard 1.43.1 with a small visibility patch while
continuing to use the distribution package's runtime dependencies and data.
Manual visibility remains latched across application focus changes, and the
keyboard keeps one stable layout while visible. The default is the
modifier-rich `terminal` layout; set `Z13_NIRI_OSK_LAYOUT=normal` in niri's
environment to use the normal layout instead.

Set `Z13_NIRI_OSK_BIN=/usr/bin/squeekboard` in niri's environment to return to
the unmodified distribution binary without uninstalling the local build.

Helium/Chromium does not enable Wayland IME by default. The installer creates
`~/.config/helium-browser-flags.conf` with native Wayland, IME, and
text-input-v3 enabled. Fully restart Helium after installation. For URL bars,
Sublime Text, and other fields that do not request the input method, swipe up
from the bottom edge to open or close the keyboard manually. Attaching the
keyboard always closes the OSK.

## Limits

- Niri currently has no native configurable multi-finger touchscreen gestures,
  so recognized lisgd gestures cannot be hidden from the touched application.
- Because `lisgd` is passive, gestures performed over Squeekboard can still
  enter keys. Selective suppression requires compositor-native touch gestures.
- Pen button behavior is application-defined. Niri 26.04 maps the full tablet
  to an output; mapping to the focused window is planned for a later release.
- The Z13 has no ambient-light sensor exposed through `iio-sensor-proxy`, so
  automatic brightness cannot be implemented from the available hardware data.

## Credits

The rotation, squeekboard lifecycle, and terminal-focus approach comes from
Sven Mathieu's MIT-licensed `fw12tab-niri` project.
