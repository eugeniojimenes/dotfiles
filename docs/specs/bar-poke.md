# Bar poke

Files: `sway/.config/sway/bin/bar-poke`, run by `bin/dnd`, `bin/record`, `bin/idle`, `bin/nightlight`, `bin/hdr` and `panels/notifications/Notifications.qml` after a state change.

## Purpose

Waybar reruns the modules that have `"signal": N` when it receives `SIGRTMIN+N`, and that is how the scripts tell the bar that a state changed. Waybar installs its signal handlers about 70 ms after it starts. A real-time signal that arrives before then ends the process without a log line or a core dump. At login on the desktop, `nightlight auto` turned the night light on and signalled a bar that was still starting, so the bar never showed. `bar-poke` signals only a bar that already catches the signal. A bar that is still starting runs every module once anyway, so skipping it loses nothing.

## Acceptance criteria

1. `bar-poke N` sends `SIGRTMIN+N` to every `waybar` process whose `SigCgt` mask in `/proc/<pid>/status` shows a handler for that signal. Test: `tests/unit/sway/.config/sway/bin/bar-poke.bats: "ready bar: SIGRTMIN+N to every waybar that catches it"`
2. A waybar without a handler for the signal yet, or one that ended before its status was read, gets no signal. Test: `tests/unit/sway/.config/sway/bin/bar-poke.bats: "bar still starting (signal not caught yet): skipped, never killed by the signal"`
3. With no waybar running, nothing is sent and it exits 0, so the callers never fail because of the bar. Test: `tests/unit/sway/.config/sway/bin/bar-poke.bats: "no waybar running: nothing sent, exit 0"`
4. A missing, non-numeric or out-of-range N (outside 1 to 30) prints the usage and exits 2 without looking for waybar. Test: `tests/unit/sway/.config/sway/bin/bar-poke.bats: "missing, non-numeric or out-of-range N: usage, exit 2"`
5. A login between 19:00 and 07:00 shows the bar on every monitor, with the night light icon, and `$XDG_RUNTIME_DIR/sway-waybar.log` is not empty. Test: manual
