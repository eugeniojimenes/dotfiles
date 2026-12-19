# Slack closes right after it opens (fcitx5 and Chromium 156)

Status: workaround. Restarting fcitx5 fixes it, and on the desktop a second launch was enough. Waiting for a Slack release on a Chromium that has the upstream fix.

## Symptom

On 2026-12-18 on `loc-nixos`, Slack opened from the menu (`Super + Space`) or from `Super + Shift + S` showed its window and closed in less than a second. Every launch failed the same way.

Versions: Slack 4.53.287 (Electron 45.2.3, Chromium 156.0.8078.80), sway 1.12, fcitx5 5.1.23, NixOS 26.11. The last good Slack start in its own log was on 2026-11-21 with Slack 4.49.89.

On 2026-12-18 on `desk-nixos`, with the same versions, Slack crashed once at 20:11 with the same top frame. fcitx5 had been started 35 minutes before with the autostart command. About 50 minutes after the crash, with the same fcitx5 process and no restart, Slack started fine from `swaymsg exec slack` and again from `swaymsg exec 'gtk-launch slack'`.

## Evidence

`coredumpctl list` shows a SIGSEGV per launch. The top frame of the main thread, reached from the GLib main loop:

```
#0  xkb_state_update_mask (libxkbcommon.so.0 + 0x31b4d)
#1  n/a (slack + 0xa479681)
```

Chromium handled a Wayland `wl_keyboard.modifiers` event while it had no XKB state, which happens when the client gets modifiers without a usable keymap.

## Tests

Crashed every time while fcitx5 was in the bad state:

- `swaymsg exec slack`, `swaymsg exec 'gtk-launch slack'` and the menu, which runs `gtk-launch` from Quickshell.
- The same with `XDG_ACTIVATION_TOKEN` and `DESKTOP_STARTUP_ID` unset, with stdin and the leaked `/dev/tty1` fds closed, with `ulimit -n 524288`, under `setsid`, under `systemd-run --user --scope`, and with `--enable-wayland-ime=false`.
- The same with fcitx5 paused (`kill -STOP`).

Did not crash:

- Slack started from a tmux shell, also with the exact environment of the Quickshell process (`env -i`), and also through `gtk-launch`.
- Slack started as a service with `systemd-run --user --collect`, out of Sway's process tree.
- Slack started from Sway with `WAYLAND_DEBUG=1`, which slows the client down.
- Slack started from Sway with fcitx5 not running.
- Slack started from Sway after fcitx5 was restarted with the autostart command. Every launch path works again from then on.

So the environment is not the cause. The trigger is fcitx5's state. The launch paths that avoided the crash most likely changed the timing of the first focus, when fcitx5 activates the input method. That part is not proven.

The desktop case fits a race at the first focus better than a state that stays broken: one crash, then clean starts with the same fcitx5. Slack runs with `--enable-wayland-ime=true`, added by its nixpkgs wrapper because `NIXOS_OZONE_WL=1` is set.

fcitx5 had been running since boot (17:15) and the crash came at 18:24. The journal shows no suspend and no keyboard plugged in or out in between, so the event that put fcitx5 in the bad state is unknown.

## Upstream

- Chromium commit [564344ab9eb8](https://chromium.googlesource.com/chromium/src/+/564344ab9eb8), "Guard XKB state accesses in XkbKeyboardLayoutEngine" (2026-10-14), fixes this crash path. Its message says input method events can reach Chromium before the compositor sends the first XKB keymap, which leaves the XKB state empty, and that it was "observed with fcitx5 on sway, which fires IM activation events on first app focus". Whether Chromium 156 has it is not confirmed, but the crash matches the path it guards. No Electron 45 backport was found in the release notes up to 45.8.2.
- [sway #8970](https://github.com/swaywm/sway/issues/8970), fixed on master by [sway #9424](https://github.com/swaywm/sway/pull/9424) and in no release yet, is a separate null XKB state crash inside sway for virtual keyboards with no keymap. It does not fix the client side.
- The same Chromium path shows up with fcitx5's virtual keyboard in [woven #1138](https://github.com/MartinPTielemans/browser/issues/1138) and with a destroyed seat keyboard in [umbriel #154](https://github.com/noctalia-dev/umbriel/issues/154).

## Workaround

Restart fcitx5 with the same command as `sway/.config/sway/config.d/90-autostart`:

```sh
pkill -x fcitx5; swaymsg exec 'env SKIP_FCITX_USER_PATH=1 fcitx5 -d --replace'
```

A wrapper that started Slack through `systemd-run --user` was built and tested, then dropped. It only worked through timing, it would have hidden the cause, and it changed how Slack starts for no proven gain.

## Next time

Before restarting fcitx5, capture:

- `coredumpctl list | grep slack` to confirm the same crash, and `coredumpctl info <pid> | grep -A3 'Stack trace of thread <pid>'` for the top frames.
- `ps -o etime= -C fcitx5` for how long fcitx5 has been running.
- `swaymsg -t get_inputs` for the keyboards, including any `wlr_virtual_keyboard_v1`.
- `journalctl -b | grep -iE 'PM: suspend|input:.*Keyboard'` for suspends and keyboards plugged in since boot.
- What happened before: a keyboard plugged or unplugged, a suspend, a layout switch, a crash of another app.

Check whether Brave, which ships a newer Chromium, still works at the same time.

## Close when

Slack ships an Electron whose Chromium contains 564344ab9eb8 (the version is in the user agent line of `~/.config/Slack/logs/default/browser.log`), or the event that breaks fcitx5 is found and fixed.
