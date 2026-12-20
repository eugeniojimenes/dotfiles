# Replace waybar with a Quickshell bar

Status: in progress. Written 2026-12-18 on loc-nixos, waybar 0.16.0 and Quickshell 0.3.2. Decisions taken on 2026-12-19 are under "Decisions", the preparation steps 0a to 0c and steps 1 to 6 are done on loc-nixos. What is left waits for desk-nixos, under "Checks only the desktop can do".

## Why

The panels, the menu, the notifications daemon, the lock screen and the polkit agent are all Quickshell. The bar is the one piece left in another toolkit, configured in JSON and CSS and kept in sync through scripts and signals. Every bar change made so far needed a workaround that a QML bar would not:

- The clock stays centred only because invisible twin modules (`-pad`, `-on-pad`) mirror the indicators on its right. In QML the clock would be anchored to the centre.
- Scripts tell the bar about a state change with `bin/bar-poke N` (`SIGRTMIN+N`, signals 8 to 12), and the bar runs a script again to read the new state. A missing `exit 0` in `bin/dnd` once sent `dnd modes` into that signal, and a signal that reached waybar before its handlers were up ended it at login. In QML the bar would read the state from its source.
- `waybar.jsonc` must stay plain JSON for the `json` static step, so the reasons behind the layout live in `docs/sway.md` instead of next to the config.
- On desk-nixos the ASUS (about 110 PPI) wants a slightly larger bar than the LG (about 96 PPI). Waybar has one CSS for every output and adds no class per monitor, so a larger bar on one screen needs a second bar config per host. In QML each screen's bar can size itself from its screen.

The bar would also share `Theme`, `Chip` and the QtTest setup with the panels.

## What changes in numbers

Measured on loc-nixos on 2026-12-18:

- Disk: waybar alone pulls 36 MiB (gtkmm, glibmm, cairomm, gpsd, SDL, libmpdclient, spdlog, jsoncpp). That leaves the system.
- Memory (corrected on 2026-12-19 from `/proc/<pid>/smaps_rollup`): resident size counts the Qt libraries again in every process, and about 106 MB of a Quickshell process's 133 MB resident are those shared pages. What a process adds on its own is its private memory: about 30 MB for waybar, about 22 to 30 MB for a Quickshell process with OpenGL, and about 9 to 12 MB for one with the software backend. The always-running panels render in software since then (see `docs/sway.md`), so a bar inside the notifications process adds only its own objects, and a bar in its own process would add about 10 MB more than that.
- GTK: waybar is one of the two processes that keep GTK loaded at rest (the other is `xdg-desktop-portal-gtk`). GTK itself stays, because the browsers, the Electron apps, Steam and LibreOffice need it.

The numbers alone do not justify the work. The reason to do it is that the bar keeps changing.

## What it costs

- Rewriting about 460 lines of `waybar.jsonc` and `waybar.css`, plus the indicator logic in `bin/indicator`.
- The tray menu: `SystemTrayItem.display()` and `QsMenuAnchor` open a native Qt menu but need `//@ pragma UseQApplication` in the process, and `QsMenuOpener` gives the entries to draw the menu in QML in the theme. Waybar draws it for us today.
- Two monitors on the desktop: one bar per screen through `Variants` over `Quickshell.screens`, tested on real hardware.
- If the always-on Quickshell process crashes, the bar and the notification daemon are both gone until `panels/shell/run` restarts it, and the notification history is lost. A JavaScript loop in the bar freezes the popups too, since both share one UI thread. No crash of the notification or polkit process shows in `coredumpctl` between 2026-11-15 and 2026-12-19.
- Waybar is mature and used by many people. The new bar is code only this repo maintains.

## Current bar and where each part would come from

| Waybar module | Does | Quickshell source |
|---|---|---|
| `custom/menu` | opens the menu | `panels/menu/toggle`, as now |
| `sway/workspaces`, `sway/mode` | workspaces, binding mode | `Quickshell.I3` (works with Sway IPC) |
| `clock` | clock, opens the calendar | `SystemClock` |
| `custom/record`, `idle`, `nightlight`, `dnd`, `hdr` | indicators next to the clock | each script's `status`, see "Decisions" |
| `custom/media` | playing track | `Quickshell.Services.Mpris` (already used by the sound panel) |
| `tray` | tray icons and menus | `Quickshell.Services.SystemTray`, `QsMenuAnchor` |
| `custom/notifications` | bell, DND state | the notifications daemon |
| `network` | connection | `Quickshell.Networking` (already used by the network panel) |
| `bluetooth` | adapter and devices | `Quickshell.Bluetooth` (already used by the Bluetooth panel) |
| `wireplumber` | volume | `Quickshell.Services.Pipewire` (already used by the sound panel) |
| `custom/display` | opens the display panel | static icon |
| `power-profiles-daemon`, `battery` | profile, charge | `Quickshell.Services.UPower` (already used by the power panel) |

## Decisions

Taken on 2026-12-19, with the reasons in the conversation that led to them:

- The bar runs inside the always-on Quickshell process, next to the notification daemon, to save memory. The polkit agent keeps its own process: merging it would save only about 9 MB more, and `docs/specs/polkit-agent.md` keeps it apart so a broken panel never takes it down.
- That process renders in software (step 0a), and its entry file is `panels/shell.qml`, started by `panels/shell/run` (step 0b). The bar lives in `panels/bar/` and the root gets one `Bar {}` line.
- Record, idle and night light: each script replaces its `bar-poke N` line with `bin/bar-refresh <name>` (`quickshell ipc ... call bar refresh <name>`), and the bar runs `<script> status` again on that call and once at start. The state stays in the scripts, where the bats tests already cover it, and nothing polls. A script that calls before the bar is up gets `Target not found` and goes on.
- HDR: the bar listens to Sway's `output` event and runs `hdr status` again on each one, so `bin/hdr` only loses its `bar-poke 12` line. The event also catches HDR changes that do not go through `bin/hdr`, such as a monitor unplugged and plugged back in. Sway 1.12 sends `{"change": "unspecified"}` on every output change it applies, checked on loc-nixos.
- Bell: the daemon writes `Notify.bell`'s JSON to `$XDG_RUNTIME_DIR/sway-notification-bell` on every change, and the bar watches the file (decided on 2026-12-20). No process starts per notification, and it works in `panels/bar-dev.qml` too. A daemon that died leaves the last state in the file, which matters only for `bar-dev.qml`: from step 4 the bar and the daemon share a process.
- Media: the bar reads Mpris directly with the sound panel's pick (`Sound.mediaPlayer`) and takes over `bin/media status`'s job of ending the pick when another player starts playing, so `media status` can go with waybar in step 4.
- DND: the bar watches the file the daemon writes its modes to on each change (`$XDG_RUNTIME_DIR/sway-notification-modes`), changed on 2026-12-20 from reading the modes in the process: the file works in `panels/bar-dev.qml` too, and Quickshell's `FileView` sees the file appear and go.
- Tray menu: the native Qt menu through `SystemTrayItem.display()`, which needs `//@ pragma UseQApplication` in `panels/shell.qml` (measured: 0.1 MB more private memory). It follows Qt's default style, not `Theme`, as the GTK menu waybar shows today does not either. If it looks out of place, `QsMenuOpener` with a menu drawn in QML replaces it, changing only the right click.
- A draft never reaches the live process: `panels/shell.qml` does not reload on file changes, and `panels/shell/reload` applies edits after a check in a headless Sway (step 0c, spec `docs/specs/shell-reload.md`). While the bar is written, it runs on its own as `panels/bar-dev.qml` (`ShellRoot { Bar {} }`) with hot reload, so a frozen draft takes down only that bar.
- `bin/indicator` goes away in step 4. Its icon and tooltip table moves to `panels/bar/indicators.mjs`, tested with QtTest like `panels/polkit/agent.mjs`, and the bar decides on or off from the script's `status` (text not empty) or from the modes (DND).

## Steps

Each step ships on its own and leaves a working desktop.

0. Done on 2026-12-19. (a) The always-on panels render in software, about 13 MB less each. (b) `panels/shell.qml` became the always-on root and runs the notification daemon from `panels/notifications/Notifications.qml`. (c) `panels/shell.qml` stopped reloading on file changes, `panels/shell/reload` applies edits after a headless check, and `rescue shell` recovers a frozen process.
1. Done on 2026-12-20. Bar skeleton: `panels/bar/Bar.qml` with one `PanelWindow` per screen, the menu button, workspaces, mode and the clock, run by `quickshell -p ~/.config/sway/panels/bar-dev.qml` while waybar keeps running from autostart, to compare both. The bar works without the notification daemon (DND shows as off).
2. Done on 2026-12-20. Indicators: record, idle, night light, DND and HDR with their clicks, the off ones revealed on hover to the left of the clock, and the clock fixed in place. The scripts run `bin/bar-refresh <name>` next to their `bar-poke` line, so both bars keep working; it calls the bar in `panels/shell.qml` and in `panels/bar-dev.qml`.
3. Done on 2026-12-20. Right side: media, tray, bell, network, Bluetooth, volume, display, power profile and battery, each opening its panel as now.
4. Done on 2026-12-20. Measured on loc-nixos right after: waybar had 13.6 MB private and 34.5 MB PSS, plus 0.6 MB for its `media status` loop, and the always-on process went from 18.0 to 22.0 MB private, so about 10 MB private less in all. The system closure lost waybar and its libraries (gtkmm, glibmm, gpsd, SDL and others), about 46 MiB. Switch: `panels/shell.qml` gets its `Bar {}` line and `panels/bar-dev.qml` stays for later edits, waybar leaves autostart and `nixos/common.nix`, and `waybar.jsonc`, `waybar.css` and `bin/bar-poke` with its calls are deleted. The `json` static step drops `waybar.jsonc`, and the colour and path scans in `tests/static.sh` stop reading the waybar files.
5. Done on 2026-12-20. Docs and tests: `docs/specs/bar-indicators.md` becomes a bar spec, and every spec and doc that names waybar is updated (`grep -rln waybar docs harness tests README.md` lists them), with the en and pt-br pairs. The manual rows are rechecked on loc-nixos and on the desktop. Mentions left on purpose: why-comments in `panels/bar/` that say what waybar did, and the Nautilus incident in `docs/nixos.md`. The desktop rows still wait for a pass on desk-nixos.
6. Done on loc-nixos on 2026-12-20. Look: every module got a tooltip (`panels/bar/BarTip.qml`, a `PopupWindow` under the module after half a second of hover), and the focused workspace is in bold as in waybar. The difference of about 10 px in the modules' places, seen next to waybar in step 3, was dropped: waybar is gone, so there is nothing left to compare against. The bar size per screen PPI (`ShellScreen.physicalPixelDensity`) waits for desk-nixos, the only machine with two screens of different density.

## Checks only the desktop can do

The work happens on loc-nixos, which has one screen and no output that can do HDR. These checks need desk-nixos and are in its "Spec bar" row of `tests/manual.md`:

- HDR icon: `bin/hdr toggle` shows and hides it, `swaymsg output <name> hdr on` typed by hand shows it too, and unplugging the HDR monitor and plugging it back in leaves the icon matching the real state.
- Two monitors: one bar per screen, the ASUS bar sized for about 110 PPI and the LG one for about 96 PPI (step 6 left this sizing for the desktop), and each click opens its panel on the screen it came from.

## When to do it

After the desktop runs NixOS, so the two-monitor case is tested during the work instead of after it. desk-nixos runs NixOS since 2026-12-18, so the work started on 2026-12-19.

## Done when

- The bar shows the same modules in the same places on both machines, and each click opens what it opens today.
- No script sends a signal to the bar, and `waybar` is not in the system closure.
- The bar's logic has QtTest coverage, and the specs cite it.
