# Rescue

Files: `local-bin/.local/bin/rescue`, on `PATH` as `rescue` (also in a text console: `.bash_profile` adds `~/.local/bin`). It uses `sway/.config/sway/panels/lock.qml`, `sway/.config/sway/apps/swaylock`, `sway/.config/sway/panels/display/reinit`, `sway/.config/sway/panels/shell.qml` and `sway/.config/sway/panels/shell/run`.

## Purpose

`rescue` gets a stuck Sway session back from a text console (`Ctrl+Alt+F2`) without ending it, so no window closes. With no argument it prints the steps to try, from the least to the most destructive. `rescue lock` handles the red screen: Sway paints every output red when the lock screen dies while the session is locked, and keeps it that way until a new lock screen takes over. `rescue panels` ends the open Quickshell panels, which take the whole keyboard while they are up. `rescue display` runs the resume hook that brings an external monitor back. `rescue shell` starts the always-on Quickshell process again when the bar and the notification popups froze. Ending the session and rebooting stay commands you type yourself, because they are destructive.

## Acceptance criteria

1. With no argument it prints the steps, from `rescue lock` to holding the power button, and exits 0. Test: `tests/unit/local-bin/.local/bin/rescue.bats: "no argument: the steps, least to most destructive, exit 0"`
2. An unknown argument prints the steps on stderr and exits 2. Test: `tests/unit/local-bin/.local/bin/rescue.bats: "unknown argument: the steps on stderr, exit 2"`
3. It finds the session from a console where none of its variables are set: the Sway IPC socket of this user whose PID is alive, and the `wayland-N` socket beside it. Without a running Sway it says so, runs nothing and exits 1. Test: `tests/unit/local-bin/.local/bin/rescue.bats: "no live Sway for this user: says so, exit 1, nothing runs"`
4. `rescue lock` ends a lock screen still running, starts a new one in that session, detached from the console, without screenshots, and reports once it has locked. Test: `tests/unit/local-bin/.local/bin/rescue.bats: "lock: old lock screen ended, a new one locks the session found, no swaylock"`
5. If the new lock screen has not locked within 5 seconds, swaylock locks instead, as in `panels/lock/lock`. Test: `tests/unit/local-bin/.local/bin/rescue.bats: "lock: Quickshell never locks, swaylock after 5s"`
6. `rescue panels` ends every Quickshell panel of the session except the lock screen and the notification daemon, and says how many it ended. Test: `tests/unit/local-bin/.local/bin/rescue.bats: "panels: every open panel ended, lock screen and notification daemon kept"`
7. `rescue display` runs `panels/display/reinit` in the session. Test: `tests/unit/local-bin/.local/bin/rescue.bats: "display: re-enables the outputs through panels/display/reinit"`
8. On a real red screen, `rescue lock` in a console brings back a lock screen, and the password unlocks the session with every window as it was. Test: manual
9. `rescue shell` leaves the always-on process alone when it answers `shell ping` over IPC within 2 seconds. Test: `tests/unit/local-bin/.local/bin/rescue.bats: "shell: answers over IPC: left alone, nothing ended"`
10. When it does not answer, `rescue shell` ends it with SIGKILL by its exact command line, since a frozen event loop runs no TERM handler, and `panels/shell/run` starts it again. Test: `tests/unit/local-bin/.local/bin/rescue.bats: "shell: no IPC answer: SIGKILL by exact command line, shell/run still up starts it again"`
11. With no `panels/shell/run` left, `rescue shell` has Sway start it. Test: `tests/unit/local-bin/.local/bin/rescue.bats: "shell: no IPC answer and no shell/run: Sway starts shell/run"`
