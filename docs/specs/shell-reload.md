# Shell reload

Files: `sway/.config/sway/panels/shell.qml` (the always-on Quickshell process, with its `shell` IPC target), `sway/.config/sway/panels/shell/reload`, `sway/.config/sway/panels/shell/run` (starts it, sway autostart).

## Purpose

`panels/shell.qml` runs everything that never closes in one Quickshell process: today the notification daemon, later the bar. A draft saved while editing could hold its JavaScript in an endless loop, and that would freeze the notification popups along with it. So the process does not reload when its files change, unlike the other panels. `panels/shell/reload` first loads the edited tree in a headless Sway and checks that it keeps answering over IPC, and only then asks the live process to reload, which keeps the notification history.

## Acceptance criteria

1. Saving a file under `panels/` leaves the live process as it was: its log shows no new "Reloading configuration". Test: manual
2. `reload --check` passes when the tree's `shell.qml` loads in a headless Sway and answers `shell ping` over IPC every second for 5 seconds, and fails when it stops answering after it loaded. It runs with its own home, runtime directory and no D-Bus, so nothing reaches the live session, and it leaves no process behind. Test: `tests/static.sh: shell-alive`
3. A `shell.qml` that never finishes loading, stuck at start or failing with a QML error, fails the check and prints Quickshell's errors. Test: manual
4. An unknown argument prints the usage on stderr and exits 2. Test: `tests/unit/sway/.config/sway/panels/shell/reload.bats: "unknown argument: usage on stderr, exit 2, nothing runs"`
5. When the check fails, `reload` exits 1 and never asks the live process to reload. Test: `tests/unit/sway/.config/sway/panels/shell/reload.bats: "check fails (no headless Sway): exit 1, the live process is never asked to reload"`
6. When the check passes, the live process reloads: the edit shows, and the notifications in the centre are still listed, no longer counted as unread. A live process that does not take the call (no instance, or `Target not found.`) makes `reload` say so and exit 1. Test: manual
