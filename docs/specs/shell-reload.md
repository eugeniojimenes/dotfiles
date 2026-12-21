# Shell reload

Files: `sway/.config/sway/panels/shell.qml` (the always-on Quickshell process, with its `shell` IPC target), `sway/.config/sway/panels/shell/reload`, `sway/.config/sway/panels/shell/run` (starts it, sway autostart, and records its pragma lines).

## Purpose

`panels/shell.qml` runs everything that never closes in one Quickshell process: today the notification daemon, later the bar. A draft saved while editing could hold its JavaScript in an endless loop, and that would freeze the notification popups along with it. So the process does not reload when its files change, unlike the other panels. `panels/shell/reload` first loads the edited tree in a headless Sway and checks that it keeps answering over IPC, and only then asks the live process to reload, which keeps the notification history.

## Acceptance criteria

1. Saving a file under `panels/` leaves the live process as it was: its log shows no new "Reloading configuration". Test: manual
2. `reload --check` passes when the tree's `shell.qml` loads in a headless Sway and answers `shell ping` over IPC every second for 5 seconds, and fails when it stops answering after it loaded. It runs with its own home, runtime directory and no D-Bus, so nothing reaches the live session, and it leaves no process behind. Test: `tests/static.sh: shell-alive`
3. A `shell.qml` that never finishes loading, stuck at start or failing with a QML error, fails the check and prints Quickshell's errors. Test: manual
4. An unknown argument prints the usage on stderr and exits 2. Test: `tests/unit/sway/.config/sway/panels/shell/reload.bats: "unknown argument: usage on stderr, exit 2, nothing runs"`
5. When the check fails, `reload` exits 1 and never asks the live process to reload. Test: `tests/unit/sway/.config/sway/panels/shell/reload.bats: "check fails (no headless Sway): exit 1, the live process is never asked to reload"`
6. When the check passes, the live process reloads: the edit shows, and the notifications in the centre are still listed, no longer counted as unread. A live process that does not take the call (no instance, or `Target not found.`) makes `reload` say so and exit 1. Test: manual
7. `shell/run` records the `//@ pragma` lines of `shell.qml` in `$XDG_RUNTIME_DIR/sway-shell-pragmas` each time it starts the process. Test: `tests/unit/sway/.config/sway/panels/shell/run.bats: "start: the pragma lines of shell.qml recorded in the runtime dir, then Quickshell runs it"`, `tests/unit/sway/.config/sway/panels/shell/run.bats: "already running: nothing recorded, no second instance"`
8. Pragmas apply only when the process starts, so a reload would drop a change to them without a word (the tray menus of `UseQApplication` stayed off that way on 2026-12-20). When the pragma lines differ from the recorded ones, or none were recorded, `reload` refuses before the check, exits 1 and prints the command that restarts the process, saying that the notification history is lost. Test: `tests/unit/sway/.config/sway/panels/shell/reload.bats: "pragma lines changed since the live process started: refused before the check, restart named"`, `tests/unit/sway/.config/sway/panels/shell/reload.bats: "start of the live process not recorded: refused the same way"`
9. TERM or Ctrl-C during the check ends `reload` with exit 130 and kills the headless Sway and Quickshell it started. Both run in their own session, so the terminal's Ctrl-C does not reach them. Test: `tests/unit/sway/.config/sway/panels/shell/reload.bats: "TERM or Ctrl-C during the check: the headless Sway's process group killed, exit 130"`
