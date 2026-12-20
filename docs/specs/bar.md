# Bar

Files: `sway/.config/sway/panels/bar/Bar.qml` and `BarText.qml` (the bar), `sway/.config/sway/panels/bar/indicators.mjs` (the toggle icons left of the clock), `sway/.config/sway/bin/bar-refresh` (run by `bin/record`, `bin/idle` and `bin/nightlight` when their state changes), `sway/.config/sway/panels/bar-dev.qml` (the bar alone, with hot reload, while it is written), `sway/.config/sway/panels/common/Theme.qml` (colours and font).

## Purpose

The top bar of every screen, written in Quickshell to replace waybar, as planned in [docs/plans/waybar-to-quickshell.md](../plans/waybar-to-quickshell.md). Until that plan's switch step it runs only by hand, through `panels/bar-dev.qml`, next to waybar. This spec grows with each step of the plan.

## Acceptance criteria

1. The bar's files parse, every type and import resolves, and Quickshell loads `panels/bar-dev.qml` in a headless Sway. Test: `tests/static.sh: qmllint`, `tests/static.sh: panels-load`
2. Every screen gets its own bar at the top, 26 pixels high, and windows tile below it. A screen plugged in later gets a bar too. Test: manual
3. The menu glyph at the left opens and closes the menu (`panels/menu/toggle`). Test: manual
4. Next to it are that screen's workspaces only, by number, the focused one filled with the accent colour and an urgent one filled red. A click switches to that workspace. Test: manual
5. While a binding mode other than the default is on, such as resize, its name shows after the workspaces on a yellow fill. Test: manual
6. The clock reads like "Sun 20 Dec  10:12", sits in the middle of the screen whatever the left side holds, and a click opens and closes the calendar (`panels/calendar/toggle`). Test: manual
7. The toggle icons come in the order recording, stay awake, night light, do not disturb, HDR, and HDR has no off icon, because only the desktop can turn it on. Test: `tests/unit/sway/.config/sway/panels/bar/indicators.bats: "order: record, idle, night light, dnd, hdr; hdr has no off icon"`
8. A click on the recording icon stops the recording while it runs and asks for an area while it does not. A click on any other icon runs its script's `toggle`. Test: `tests/unit/sway/.config/sway/panels/bar/indicators.bats: "run: record stops while on and asks for an area while off, the rest toggle"`
9. Recording, stay awake, night light and HDR count as on while their script's `status` prints JSON with a text, and as off for empty text, other output or none. Test: `tests/unit/sway/.config/sway/panels/bar/indicators.bats: "isOn: status JSON with text = on, empty text, no JSON or no output = off"`
10. Do not disturb counts as on while the daemon's mode list holds `dnd`, also while a recording or a screen share is on. The bar reads the list from the file the daemon writes on each change (`$XDG_RUNTIME_DIR/sway-notification-modes`), so it works in `bar-dev.qml` too. Test: `tests/unit/sway/.config/sway/panels/bar/indicators.bats: "dndOn: dnd in the daemon's mode list, also next to record or share"`
11. The bar reads each script's `status` when it starts and again on `quickshell ipc call bar refresh NAME`. `bar-refresh NAME` sends that call to the bar in `panels/shell.qml` and to the one in `panels/bar-dev.qml`. Test: `tests/unit/sway/.config/sway/bin/bar-refresh.bats: "name: both bars asked to read it again, live and draft"`
12. `bar-refresh` exits 0 and prints nothing when no bar runs or the running process has no bar yet, so a toggle never fails because of the bar. Test: `tests/unit/sway/.config/sway/bin/bar-refresh.bats: "no bar running or no bar target: output hidden, exit 0"`
13. A missing name, or one the bar does not read from a script (`dnd`, `hdr`), prints the usage and exits 2 without calling any bar. Test: `tests/unit/sway/.config/sway/bin/bar-refresh.bats: "unknown or missing name: usage, exit 2, no bar asked"`
14. With nothing on, only the clock shows. Hovering the clock reveals the four off icons, dimmed, to its left. A click on one turns it on (recording asks for an area first), and its icon stays next to the clock in colour, red for recording and yellow for the rest. A click on it turns it off again. A toggle from a key or the menu shows in the bar within a second. The clock does not move through any of this. Test: manual
15. HDR's icon shows while HDR is on, whether `bin/hdr` or a typed `swaymsg output NAME hdr on` turned it on, because the bar reads `hdr status` again on every output change Sway sends. Test: manual (desktop)
