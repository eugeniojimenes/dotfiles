# Bar

Files: `sway/.config/sway/panels/bar/Bar.qml` and `BarText.qml` (the bar), `sway/.config/sway/panels/bar-dev.qml` (the bar alone, with hot reload, while it is written), `sway/.config/sway/panels/common/Theme.qml` (colours and font).

## Purpose

The top bar of every screen, written in Quickshell to replace waybar, as planned in [docs/plans/waybar-to-quickshell.md](../plans/waybar-to-quickshell.md). Until that plan's switch step it runs only by hand, through `panels/bar-dev.qml`, next to waybar. This spec grows with each step of the plan.

## Acceptance criteria

1. The bar's files parse, every type and import resolves, and Quickshell loads `panels/bar-dev.qml` in a headless Sway. Test: `tests/static.sh: qmllint`, `tests/static.sh: panels-load`
2. Every screen gets its own bar at the top, 26 pixels high, and windows tile below it. A screen plugged in later gets a bar too. Test: manual
3. The menu glyph at the left opens and closes the menu (`panels/menu/toggle`). Test: manual
4. Next to it are that screen's workspaces only, by number, the focused one filled with the accent colour and an urgent one filled red. A click switches to that workspace. Test: manual
5. While a binding mode other than the default is on, such as resize, its name shows after the workspaces on a yellow fill. Test: manual
6. The clock reads like "Sun 20 Dec  10:12", sits in the middle of the screen whatever the left side holds, and a click opens and closes the calendar (`panels/calendar/toggle`). Test: manual
