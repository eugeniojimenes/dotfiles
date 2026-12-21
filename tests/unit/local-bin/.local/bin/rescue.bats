#!/usr/bin/env bats

# The session is found the way a console sees it: an IPC socket named after a live Sway PID (this test's shell stands
# in) and a wayland-N socket beside its .lock file.
setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  link_sway
  rescue=$REPO/local-bin/.local/bin/rescue
  panels=$HOME/.config/sway/panels
  touch "$XDG_RUNTIME_DIR/sway-ipc.$(id -u).$$.sock" "$XDG_RUNTIME_DIR/wayland-1.lock" "$XDG_RUNTIME_DIR/wayland-1"
  stub pgrep --rc 1
}

# Quickshell started through setsid locks at once.
locks() { echo '[[ $* == *lock.qml* ]] && touch "$SWAY_LOCK_MARKER"' >"$STUBS/setsid.sh"; }

@test "no argument: the steps, least to most destructive, exit 0" {
  run "$rescue"
  assert_success
  assert_line --partial 'rescue lock'
  assert_line --partial "loginctl terminate-user $USER"
  assert_line --partial 'hold the power button'
}

@test "unknown argument: the steps on stderr, exit 2" {
  run "$rescue" nope
  assert_failure 2
}

@test "no live Sway for this user: says so, exit 1, nothing runs" {
  rm "$XDG_RUNTIME_DIR"/sway-ipc.*
  touch "$XDG_RUNTIME_DIR/sway-ipc.$(id -u).999999999.sock"
  run "$rescue" lock
  assert_failure 1
  assert_output --partial 'no running Sway session'
  run calls
  assert_output ''
}

@test "lock: old lock screen ended, a new one locks the session found, no swaylock" {
  locks
  cat >"$STUBS/setsid.sh" <<'SH'
echo "$SWAYSOCK $WAYLAND_DISPLAY" >"$STUBS/env"
[[ $* == *lock.qml* ]] && touch "$SWAY_LOCK_MARKER"
SH
  run "$rescue" lock
  assert_success
  assert_output --partial 'Locked again'
  run calls
  assert_line "pkill -fx quickshell -p $panels/lock.qml"
  assert_line "setsid -f quickshell -p $panels/lock.qml"
  refute_line --partial swaylock
  run cat "$STUBS/env"
  assert_output "$XDG_RUNTIME_DIR/sway-ipc.$(id -u).$$.sock wayland-1"
}

@test "lock: Quickshell never locks, swaylock after 5s" {
  run "$rescue" lock
  assert_success
  assert_output --partial 'Locked with swaylock'
  run calls
  assert_line "swaylock -f -C $HOME/.config/sway/apps/swaylock"
}

@test "panels: every open panel ended, lock screen and notification daemon kept" {
  local menu lock notif saver
  sleep 30 &
  menu=$!
  sleep 30 &
  lock=$!
  sleep 30 &
  notif=$!
  sleep 30 &
  saver=$!
  stub pgrep "$menu quickshell -p $panels/menu.qml
$lock quickshell -p $panels/lock.qml
$notif quickshell -p $panels/shell.qml
$saver quickshell -p $panels/screensaver.qml"
  run "$rescue" panels
  assert_success
  assert_output 'rescue: 2 panel(s) ended'
  # Ended = reaped with SIGTERM's status (143); a kept one still answers.
  run wait "$menu"
  assert_equal "$status" 143
  run wait "$saver"
  assert_equal "$status" 143
  kill -0 "$lock"
  kill -0 "$notif"
  kill "$lock" "$notif"
}

@test "display: re-enables the outputs through panels/display/reinit" {
  stub swaymsg '[]'
  run "$rescue" display
  assert_success
  run calls
  assert_line 'swaymsg -t get_outputs'
}

@test "shell: answers over IPC: left alone, nothing ended" {
  stub quickshell ok
  run "$rescue" shell
  assert_success
  assert_output 'rescue: the shell answers, left alone'
  run calls
  assert_line "quickshell ipc -p $panels/shell.qml call shell ping"
  refute_output --partial pkill
  refute_output --partial swaymsg
}

@test "shell: no IPC answer: SIGKILL by exact command line, shell/run still up starts it again" {
  stub quickshell --rc 1
  stub pgrep --rc 0
  run "$rescue" shell
  assert_success
  run calls
  assert_line "pkill -9 -fx quickshell -p $panels/shell.qml"
  assert_line "pgrep -fx /bin/sh $panels/shell/run"
  refute_output --partial swaymsg
}

@test "shell: no IPC answer and no shell/run: Sway starts shell/run" {
  stub quickshell --rc 1
  run "$rescue" shell
  assert_success
  run calls
  assert_line "pkill -9 -fx quickshell -p $panels/shell.qml"
  assert_line "swaymsg -q exec $panels/shell/run"
}
