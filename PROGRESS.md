# Progress

Last updated: 2026-08-10

## Target State

Use distribution niri with external `lisgd` gestures and a minimal pinned
Squeekboard visibility patch, while retaining the working Z13 tablet-mode and
autorotation integration.

## Staged Configuration

- The experimental niri systemd drop-in has been removed.
- The next login will run `niri --session` from `/usr/bin/niri` with
  `~/.config/niri/config.kdl`.
- The active stock config includes `~/.config/niri/cfg/z13-tablet.kdl`.
- `install.sh` builds pinned Squeekboard 1.43.1 with only the manual-visibility
  latch and stable-layout patch. Packaged runtime data and dependencies remain
  in use.
- The local build is selected from `~/.local/lib/z13-niri/squeekboard`; setting
  `Z13_NIRI_OSK_BIN=/usr/bin/squeekboard` restores packaged behavior.

## Canonical Desktop State

- `dotfiles/` now owns the stable Niri, Noctalia, GTK, portal, menu, browser,
  and FileManager1 configuration.
- `config/mime-defaults.list` records 127 explicit application defaults without
  replacing unrelated `mimeapps.list` state.
- `config/kconfig-settings.list` merges stable fonts, application choices,
  appearance settings, and the disabled Plasma GTK module into KConfig.
- Noctalia's Sublime template is fetched at a pinned revision and installed into
  the managed payload rather than linked to a mutable checkout.
- The SDDM Noctalia theme is fetched at a pinned revision, patched for the wider
  clock header and configured font lookup, and installed with repository-owned
  Wayland, virtual-keyboard, palette, font, and cursor configuration.
- `z13-niri setup` converges user state and reloads affected services;
  `z13-niri doctor` checks both file drift and effective desktop behavior.
- Generated Noctalia colors, wallpaper, SDDM output, UI state, and persistent
  tablet preferences remain intentionally unmanaged.

## Gestures

`z13-niri gestures` starts the pinned rotation-aware `lisgd-niri` build with:

| Gesture | Action |
| --- | --- |
| Swipe inward from left edge | Focus column left |
| Swipe inward from right edge | Focus column right |
| Swipe up from bottom edge | Toggle Squeekboard |
| Three-finger swipe up | Toggle maximized column width |
| Four-finger swipe up | Open overview |
| Four-finger swipe down | Close overview |

These gestures observe touchscreen events without grabbing them, so touched
applications may also receive the sequence. This is an accepted limitation of
the mainline-niri approach.

## On-Screen Keyboard

- `z13-niri osk-watch` records explicit visibility in
  `$XDG_RUNTIME_DIR/z13-niri/osk-visible`.
- Squeekboard starts only after the bottom-edge toggle requests it.
- While manually visible, application input-method changes cannot dismiss it or
  change its key arrangement.
- A manual hide remains hidden despite application input-method activation.
- The manually selected layout defaults to the modifier-rich `terminal` layout
  and can be changed with `Z13_NIRI_OSK_LAYOUT`.
- Attaching the physical keyboard resets visibility and terminates Squeekboard.
- Landscape Squeekboard scale is `1.0`.

## Rotation And Hardware

- Hardware verified as ROG Flow Z13 `GZ302EA`.
- `SW_TABLET_MODE` is read directly from `asus-nb-wmi`.
- Firmware sometimes changes switch state without an event, so `tabletmode`
  checks `EVIOCGSW` every 100 ms.
- Autorotation uses `iio-sensor-proxy` and remains tablet-mode gated.
- Touchscreen and stylus are mapped to `eDP-1` and follow its transform.
- Physical portrait testing previously confirmed `left-up` maps to niri
  transform `90`, with touch alignment preserved.
- `asusd` is configured with the detachable keyboard's `awake` Aura power
  state enabled, so its backlight is reapplied after resume re-enumeration.
- `/etc/udev/rules.d/71-z13-touchscreen.rules` grants active-session access to
  `/dev/input/z13-touchscreen` without adding the user to the `input` group.
- TLP and its profiles daemon are enabled. Automatic battery operation uses
  `power-saver` and the ASUS `Quiet` platform profile; AC uses `performance`.

## Verification

- `/usr/bin/niri validate -c ~/.config/niri/config.kdl` passes.
- The repository copy validates without generated `noctalia.kdl` present; that
  include is optional until Noctalia's first start.
- All 25 managed desktop files, three managed commands, 22 privileged
  configuration files, 127 MIME defaults, and 17 merged KConfig values match
  their effective state.
- `org.freedesktop.FileManager1` is owned by Dolphin and the Niri file chooser
  routes through the KDE portal.
- Installed scripts pass `bash -n`.
- `niri.service` now resolves to `ExecStart=niri --session` with no custom
  environment or drop-ins.
- The requested five gesture actions are present in
  `~/.local/bin/z13-niri`. The left and right edge actions also accept mirrored
  downward diagonal arcs for reliable one-handed use.
- The pinned `lisgd` build no longer requests a parent-death signal, so it
  survives niri's short-lived spawn helper. `z13-niri doctor` confirms the
  gesture daemon is running after launch through niri IPC.
- The gesture reader disables every libinput seat device except the configured
  touchscreen, preventing unrelated input events from keeping a CPU core busy.
- The locally patched Squeekboard passes all 124 upstream tests.
- Forced visibility and the terminal key arrangement remain stable across
  normal and URL input focus changes.
- The manual hide toggle remained false after 500 ms.
- `z13-niri doctor` reports the switch, accelerometer, touchscreen, stylus,
  autorotation, and tablet watcher as healthy.
- Left-edge, right-edge, four-finger overview-open, and four-finger
  overview-close gestures were physically confirmed in landscape orientation.
- The bottom-edge keyboard toggle was physically confirmed in tablet mode with
  a one-second pause for Squeekboard's visibility transition.
- All five gestures were physically confirmed with the display rotated to
  portrait transform `90`.
- Three-finger swipe up was physically confirmed to maximize and restore the
  focused column.
- The post-resume keyboard accepted a brightness write and illuminated; its
  persistent `asusd` `awake` power state now reads enabled.
- Fixing the gesture reader reduced observed battery draw from roughly
  23-28.5 W to 8.7-9.6 W during a light interactive workload at 15% brightness.

## Remaining Step

Choose and test any additional touchscreen gesture bindings.
