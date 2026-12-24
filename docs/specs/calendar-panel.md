# Calendar panel

Files: `sway/.config/sway/panels/calendar.qml` (Quickshell), `sway/.config/sway/panels/calendar/calendar.mjs` (date math), `sway/.config/sway/panels/calendar/toggle` (run by a click on the bar's clock).

## Purpose

The panel shows a month grid under the bar's clock, marks today and shows how much of the year has gone by. It only reads the date, so it runs nothing while it is closed.

## Acceptance criteria

1. The panel file parses, every type, property and import resolves against Qt and Quickshell, and Quickshell loads it in a headless Sway. Test: `tests/static.sh: qmllint`, `tests/static.sh: panels-load`
2. The grid has six weeks starting on the Sunday on or before the 1st of the month, with one day per cell even across a DST change. Test: `tests/unit/sway/.config/sway/panels/calendar/calendar.bats: "grid: 6 weeks from the Sunday on or before the 1st"`, `tests/unit/sway/.config/sway/panels/calendar/calendar.bats: "grid: one day per cell across a DST change"`
3. Today is marked in the grid, whatever the time of day. Test: `tests/unit/sway/.config/sway/panels/calendar/calendar.bats: "today mark: same day whatever the time"`, manual
4. Left and Right or the mouse wheel step one month, Up and Down step one year, and Home goes back to the current month. Stepping crosses year edges in both directions. Test: `tests/unit/sway/.config/sway/panels/calendar/calendar.bats: "month step wraps across year edges both ways"`, manual
5. The footer shows the year, the share of the year gone by as a percentage, and a bar of the same length. Test: `tests/unit/sway/.config/sway/panels/calendar/calendar.bats: "year progress: 0 on 1 January, half in early July"`, manual
6. Esc closes the panel. Test: manual
