# Night light

Files: `sway/.config/sway/bin/nightlight`, bound in `sway/.config/sway/config.d/60-media`, run at login by `sway/.config/sway/config.d/90-autostart`, listed under Toggle in `sway/.config/sway/panels/menu/menu.mjs`, shown through `bin/indicator` by the `custom/nightlight` module in `sway/.config/sway/apps/waybar.jsonc`. `gammastep` and the `nightlight` user timer come from `nixos/common.nix`.

## Purpose

`nightlight` warms the screen to 5500 K from 19:00 to 07:00, and by hand at any time. A systemd user timer runs `nightlight auto` at 19:00 and at 07:00, and the login runs it too, so the screen matches the hour after a boot or a suspend. A switch by hand lasts until the next of those times. gammastep holds the colour change while it runs, so ending the process puts the screen back.

## Acceptance criteria

1. `nightlight toggle` while off starts `gammastep -m wayland -O 5500` detached, sends waybar signal 11 and asks the daemon for the "Night light on" popup (`osd switch nightlight on`). What gammastep prints and its exit code go to `$XDG_RUNTIME_DIR/sway-nightlight.log`, so a gammastep that ends on its own leaves its reason. An exit code of 143 is the script ending it. Test: `tests/unit/sway/.config/sway/bin/nightlight.bats: "toggle when off: gammastep holds 5500 K, waybar signal 11, popup"`, `tests/unit/sway/.config/sway/bin/nightlight.bats: "on: gammastep's error text and exit code logged in the runtime dir"`
2. `nightlight toggle` while on ends that gammastep, starts nothing and asks for the "Night light off" popup. Test: `tests/unit/sway/.config/sway/bin/nightlight.bats: "toggle when on: gammastep ended, nothing new starts, popup"`
3. `nightlight on` and `nightlight off` do nothing, popup included, when the night light is already in that state. Test: `tests/unit/sway/.config/sway/bin/nightlight.bats: "on and off: already in that state, nothing runs, no popup"`
4. `nightlight auto` turns it on from 19:00 to 06:59 and off from 07:00 to 18:59, with the same popup as a switch by hand. Test: `tests/unit/sway/.config/sway/bin/nightlight.bats: "auto: on from 19:00 to 06:59, off from 07:00 to 18:59"`
5. `nightlight auto` outside a Wayland session, such as a timer that fires before the login, does nothing. Test: `tests/unit/sway/.config/sway/bin/nightlight.bats: "auto without a Wayland session (timer before login): nothing runs"`
6. `nightlight status` prints the waybar JSON: a moon icon with class `on` while on, empty text otherwise. Test: `tests/unit/sway/.config/sway/bin/nightlight.bats: "status: icon only while on"`
7. Toggle › Night light in the menu runs `nightlight toggle`. Test: `tests/unit/sway/.config/sway/panels/menu/menu.bats: "entries: each runs its script or panel toggle"`
8. `Super + Ctrl + N` warms every screen, the bar icon appears, and a click on it or the key again restores the normal colours. Test: manual
9. At 19:00 the screen warms with the popup and the bar icon, and at 07:00 it goes back, also after the machine slept through that time. Test: manual
10. `nightlight` with no argument prints the usage and exits 2. Test: `tests/unit/sway/.config/sway/bin/nightlight.bats: "no argument: usage, exit 2"`
