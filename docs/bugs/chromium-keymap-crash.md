# Chromium-based apps close right after they open (sway seat with no keyboard)

Status: workaround. The upstream sway fix ([sway #9328](https://github.com/swaywm/sway/pull/9328), commit f916a0cdc7), applied as a patch on sway 1.12, fixes it on this machine. Waiting for a sway release that has it.

## Symptom

Slack (2026-12-18) and Spotify (2026-12-20) showed their window and closed in less than a second. On 2026-12-20 Spotify crashed on every launch: from the menu (`Super + Space`), from `gtk-launch spotify`, from `swaymsg exec spotify`, on any workspace.

Versions: sway 1.12, fcitx5 5.1.23, NixOS 26.11, Slack 4.53.287 (Electron 45.2.3, Chromium 156), Spotify 1.2.95.453 (CEF, Chromium 146).

## Cause

`coredumpctl` shows a SIGSEGV per launch, reached from the GLib main loop:

```
#0  xkb_state_update_mask (libxkbcommon.so.0 + 0x31b4d)
#1  n/a (libcef.so + 0x943a4c1)
```

Chromium handles `wl_keyboard.modifiers` with no XKB state. A `WAYLAND_DEBUG=1` trace of a crashing Spotify shows sway sent `wl_keyboard.enter` and `wl_keyboard.modifiers` with no keymap before them, or with an empty one (`keymap(0, fd, 0)`, format `no_keymap`).

sway sends a keymap only when the seat has an active keyboard. When the active keyboard is destroyed, `sway_keyboard_destroy` (`sway/input/keyboard.c`) sets the seat keyboard to none and picks no other. fcitx5 causes exactly that:

- Since 5.1.9 fcitx5 creates a virtual keyboard when the input method activates and destroys it when it deactivates, which happens on focus changes ([sway #8143](https://github.com/swaywm/sway/issues/8143)). `swaymsg -m -t subscribe '["input"]'` showed a `wlr_virtual_keyboard_v1` removed on each menu open, menu close and focus change.
- A key that fcitx5 forwards (Enter in the menu search, for example) comes from that virtual keyboard, so sway makes it the seat's active keyboard.
- The menu closes, fcitx5 destroys the virtual keyboard, and the seat has no keyboard until the next key on the real one. An app that starts in that window gets no keymap and crashes.

This explains the earlier observations: a key typed in a terminal right before a launch makes the real keyboard active again, so the launch works; restarting fcitx5, `WAYLAND_DEBUG` and other launch paths only changed the timing.

## Evidence and tests

- Spotify crashed 15 of 15 launches after the menu was used, also with fcitx5 restarted, also with fcitx5 stopped (stopping it destroys its virtual keyboard), and also after reconfiguring the real keyboard.
- With another virtual keyboard alive and recently used (`wtype -k shift_l -s 20000`), the same launch got a keymap and did not crash.
- Headless sway repro, now the static step `seat-keyboard` in `tests/static.sh`: keyboard A stays, keyboard B types and exits, then a new client binds `wl_keyboard`. Stock sway 1.12 sends no keymap; sway 1.12 with f916a0cdc7 sends `keymap(1, ...)`.

## Upstream

- [sway #9328](https://github.com/swaywm/sway/pull/9328), commit f916a0cdc7 "input/keyboard: keep a seat keyboard while others remain", merged on master on 2026-11-22, not in a release as of 2026-12-20 (latest 1.12). When the active keyboard is destroyed, it hands the seat to a keyboard group, else to another keyboard with a keymap. Other compositors fixed the same thing in the compositor: [umbriel #154](https://github.com/noctalia-dev/umbriel/issues/154) (commit 7cd7992 picks another keyboard with a keymap) and [mango #1344](https://github.com/mangowm/mango/issues/1344).
- Chromium commit [564344ab9eb8](https://chromium.googlesource.com/chromium/src/+/564344ab9eb8), "Guard XKB state accesses in XkbKeyboardLayoutEngine" (2026-10-14), guards the client side. Slack and Spotify ship older Chromium builds without it.
- [woven #1138](https://github.com/MartinPTielemans/browser/issues/1138) shows the same Chromium crash with a keymap-less fcitx5 virtual keyboard on sway.
- [sway #8970](https://github.com/swaywm/sway/issues/8970), fixed on master by [sway #9424](https://github.com/swaywm/sway/pull/9424), is a different crash inside sway for virtual keyboards with no keymap.

## Workaround

An overlay in `nixos/common.nix` applies f916a0cdc7 to sway 1.12 with `fetchpatch`. It needs a rebuild and a new sway session (log out and in).

The overlay asserts sway 1.12. When `bin/update` brings a new sway, the check stops with a message, and then:

1. Delete the overlay and run `bin/check static`.
2. Step `seat-keyboard` passes: the new sway has the fix. Commit the removal and delete this file.
3. It fails: put the overlay back and set the new version in the assert.

## Next time

If an app still crashes on launch with this frame, capture `coredumpctl list`, `swaymsg -t get_inputs` (any `wlr_virtual_keyboard_v1`), and a `WAYLAND_DEBUG=1` trace of the launch, then check whether `wl_keyboard.keymap` came before `enter`.

## Close when

A sway release with #9328 arrives (the steps under Workaround), or every Chromium-based app in use ships a Chromium with 564344ab9eb8 and the patch is no longer wanted.
