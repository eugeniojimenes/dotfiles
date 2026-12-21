# Polkit agent

Files: `sway/.config/sway/panels/polkit.qml` (the agent and its card), `sway/.config/sway/panels/polkit/agent.mjs` (text rules), `sway/.config/sway/panels/polkit/run` (started by `sway/.config/sway/config.d/90-autostart`).

## Purpose

When an app asks polkit for an admin action (`pkexec`, Thunar's `admin:///`, GNOME Disks), the session's agent asks for the password. Without an agent those actions fail at once. This agent is Quickshell's, so the card looks like the other panels. It runs in its own process, restarted when it crashes, so a broken panel never takes the agent down with it.

## Acceptance criteria

1. qmllint passes and the entry file loads in Quickshell. Test: `tests/static.sh: qmllint`
2. The field's placeholder is PAM's prompt without the trailing colon, or "Password" when PAM gives none. Test: `tests/unit/sway/.config/sway/panels/polkit/agent.bats: "prompt: PAM's prompt without the colon, Password when empty"`
3. The line under the field shows PAM's own message first, in red when it is an error, else "Wrong password, try again" after a failed attempt, else nothing. Test: `tests/unit/sway/.config/sway/panels/polkit/agent.bats: "note: PAM's message first, a retry line after a wrong password, nothing otherwise"`
4. The message, the action id and every other text from the request are plain text, never rich text. Test: `tests/static.sh: plain-text`
5. `polkit/run` starts the agent once and starts it again after a crash; a clean exit ends it. Test: manual
6. `pkexec true` opens the card centred with the request's message and action id, and the keyboard goes to the password field. The right password runs the command and closes the card. A wrong one clears the field, shows the error and asks again. Esc, Cancel, a click outside the card or a workspace switch cancel the request, and `pkexec` reports "Request dismissed". Test: manual
7. Thunar's `admin:///` and GNOME Disks ask through the same card. Test: manual
8. `polkit/run` starts no second agent, and after a crash it starts the agent again only while the Sway that started it still runs. Once Sway has exited (logout) or crashed (its socket file left behind, its PID gone), the loop ends, so the next session starts its own agent. Test: `tests/unit/sway/.config/sway/panels/polkit/run.bats: "start: Quickshell runs the agent"`, `tests/unit/sway/.config/sway/panels/polkit/run.bats: "already running: no second agent"`, `tests/unit/sway/.config/sway/panels/polkit/run.bats: "crash: started again while Sway runs"`, `tests/unit/sway/.config/sway/panels/polkit/run.bats: "crash after Sway exited (logout): not started again"`, `tests/unit/sway/.config/sway/panels/polkit/run.bats: "crash after Sway crashed (socket left, its PID gone): not started again"`
