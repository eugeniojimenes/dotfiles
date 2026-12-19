#!/usr/bin/env bats

setup() { load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"; }

popup() { echo "quickshell ipc -p $HOME/.config/sway/panels/notifications.qml call osd switched nightlight $1"; }

@test "toggle when off: gammastep holds 5500 K, waybar signal 11, popup" {
  waybar_up
  stub pgrep --rc 1
  run "$SWAY/bin/nightlight" toggle
  assert_success
  run calls
  assert_output "$(printf '%s\n' 'pgrep -f (^|/)gammastep -m wayland -O' 'pgrep -f (^|/)gammastep -m wayland -O' \
    'setsid -f sh -c gammastep -m wayland -O 5500; rc=$?; echo "$(date +%T) exit $rc"' 'pgrep -f ^waybar ' 'kill -s RTMIN+11 4242' "$(popup on)")"
}

@test "toggle when on: gammastep ended, nothing new starts, popup" {
  stub pgrep --rc 0
  run "$SWAY/bin/nightlight" toggle
  assert_success
  run calls
  assert_line 'pkill -f (^|/)gammastep -m wayland -O'
  refute_line --partial setsid
  assert_line "$(popup off)"
}

@test "on and off: already in that state, nothing runs, no popup" {
  stub pgrep --rc 0
  run "$SWAY/bin/nightlight" on
  assert_success
  stub pgrep --rc 1
  run "$SWAY/bin/nightlight" off
  assert_success
  run calls
  refute_line --partial setsid
  refute_line --partial pkill
  refute_line --partial quickshell
}

@test "auto: on from 19:00 to 06:59, off from 07:00 to 18:59" {
  export WAYLAND_DISPLAY=wayland-1
  stub pgrep --rc 1
  for h in 19 23 00 06; do NIGHTLIGHT_HOUR=$h run "$SWAY/bin/nightlight" auto; done
  stub pgrep --rc 0
  for h in 07 08 12 18; do NIGHTLIGHT_HOUR=$h run "$SWAY/bin/nightlight" auto; done
  run calls
  run grep -c 'setsid -f sh -c gammastep' <<<"$output"
  assert_output 4
  run calls
  run grep -c 'pkill -f (^|/)gammastep' <<<"$output"
  assert_output 4
}

@test "auto without a Wayland session (timer before login): nothing runs" {
  unset WAYLAND_DISPLAY
  NIGHTLIGHT_HOUR=20 run "$SWAY/bin/nightlight" auto
  assert_success
  run calls
  assert_output ''
}

@test "status: icon only while on" {
  stub pgrep --rc 1
  run "$SWAY/bin/nightlight" status
  run jq -e '.text == ""' <<<"$output"
  assert_success
  stub pgrep --rc 0
  run "$SWAY/bin/nightlight" status
  run jq -e '.class == "on" and .text != ""' <<<"$output"
  assert_success
}

@test "no argument: usage, exit 2" {
  run "$SWAY/bin/nightlight"
  assert_failure 2
  assert_output --partial 'nightlight toggle'
  assert_output --partial 'nightlight auto'
}

@test "on: gammastep's error text and exit code logged in the runtime dir" {
  stub pgrep --rc 1
  stub gammastep --rc 1 'Failed to set gamma ramps'
  # setsid runs its command here, in the foreground.
  echo '[[ $1 == -f ]] && shift; "$@"; exit' >"$STUBS/setsid.sh"
  run "$SWAY/bin/nightlight" on
  assert_success
  run cat "$XDG_RUNTIME_DIR/sway-nightlight.log"
  assert_line 'Failed to set gamma ramps'
  assert_line --regexp '^[0-9]{2}:[0-9]{2}:[0-9]{2} exit 1$'
}
