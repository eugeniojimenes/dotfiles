# Replace waybar with a Quickshell bar

Status: not started. Written 2026-12-18 on loc-nixos, waybar 0.16.0 and Quickshell 0.3.2.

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
- The tray menu has to be drawn: Quickshell gives `SystemTray` and `QsMenuAnchor`, waybar draws it for us today.
- Two monitors on the desktop: one bar per screen through `Variants` over `Quickshell.screens`, tested on real hardware.
- If Quickshell crashes, the bar is gone until its supervisor restarts it (the `run` pattern of `panels/polkit/run`).
- Waybar is mature and used by many people. The new bar is code only this repo maintains.

## Current bar and where each part would come from

| Waybar module | Does | Quickshell source |
|---|---|---|
| `custom/menu` | opens the menu | `panels/menu/toggle`, as now |
| `sway/workspaces`, `sway/mode` | workspaces, binding mode | `Quickshell.I3` (works with Sway IPC) |
| `clock` | clock, opens the calendar | `SystemClock` |
| `custom/record`, `idle`, `nightlight`, `dnd`, `hdr` | indicators next to the clock | state from each script, see "Open decisions" |
| `custom/media` | playing track | `Quickshell.Services.Mpris` (already used by the sound panel) |
| `tray` | tray icons and menus | `Quickshell.Services.SystemTray`, `QsMenuAnchor` |
| `custom/notifications` | bell, DND state | the notifications daemon |
| `network` | connection | `Quickshell.Networking` (already used by the network panel) |
| `bluetooth` | adapter and devices | `Quickshell.Bluetooth` (already used by the Bluetooth panel) |
| `wireplumber` | volume | `Quickshell.Services.Pipewire` (already used by the sound panel) |
| `custom/display` | opens the display panel | static icon |
| `power-profiles-daemon`, `battery` | profile, charge | `Quickshell.Services.UPower` (already used by the power panel) |

## Open decisions

- Which process runs the bar. Inside `notifications.qml` it costs no extra memory and reads DND directly, but a bar bug would also take notifications down. As its own process it is isolated and costs about 130 MB more. The recommendation is its own process first, and moving it later only if memory matters.
- How the scripts report state. `bin/record`, `bin/idle`, `bin/nightlight` and `bin/hdr` keep their state outside Quickshell. The simplest replacement for the signals is an `IpcHandler` in the bar and a `quickshell ipc ... call bar refresh <name>` line in each script, in place of the `bar-poke N` line it has now. Reading the state directly (watching a file or a process) can come later.
- Whether `bin/indicator` stays. Its icon and tooltip table would move into a `.mjs` file next to the bar and be tested with QtTest, like `panels/polkit/agent.mjs`.

## Steps

Each step ships on its own and leaves a working desktop.

1. Bar skeleton: `panels/bar.qml` with one `PanelWindow` per screen, the menu button, workspaces, mode and the clock, plus a `bar/run` supervisor. Started by hand while waybar keeps running from autostart, to compare both.
2. Indicators: record, idle, night light, DND and HDR with their clicks, the off ones revealed on hover to the left of the clock, and the clock fixed in place. The scripts get the IPC refresh line next to their `bar-poke` line, so both bars keep working.
3. Right side: media, tray, bell, network, Bluetooth, volume, display, power profile and battery, each opening its panel as now.
4. Switch: autostart runs the Quickshell bar, waybar leaves `nixos/common.nix`, and `waybar.jsonc`, `waybar.css` and `bin/bar-poke` with its calls are deleted. The `json` static step drops `waybar.jsonc`, and the colour and path scans in `tests/static.sh` stop reading the waybar files.
5. Docs and tests: `docs/specs/bar-indicators.md` becomes a bar spec, and every spec and doc that names waybar is updated (`grep -rln waybar docs harness tests README.md` lists them), with the en and pt-br pairs. The manual rows are rechecked on loc-nixos and on the desktop.

## When to do it

After the desktop runs NixOS, so the two-monitor case is tested during the work instead of after it. Earlier only if a bar change comes up that would need another workaround in waybar.

## Done when

- The bar shows the same modules in the same places on both machines, and each click opens what it opens today.
- No script sends a signal to the bar, and `waybar` is not in the system closure.
- The bar's logic has QtTest coverage, and the specs cite it.
