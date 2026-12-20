#!/usr/bin/env bats

setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  LOCK="$HOME/.config/sway/panels/lock/lock"
  SAVER="$HOME/.config/sway/panels/screensaver/screensaver"
  ALWAYS="before-sleep $LOCK after-resume $HOME/.config/sway/panels/display/reinit"
}

@test "start: screensaver at 5 min, lock at 7 min, screens off at 7.5 min, lock before sleep" {
  run "$SWAY/bin/idle" start
  assert_success
  run calls
  assert_output "swayidle -w timeout 300 $SAVER start resume $SAVER stop timeout 420 $LOCK timeout 450 swaymsg \"output * power off\" resume swaymsg \"output * power on\" $ALWAYS"
}

@test "toggle from normal: swayidle without timeouts, still locks before sleep, bar refresh, popup" {
  stub pgrep --rc 1
  run "$SWAY/bin/idle" toggle
  assert_success
  run calls
  assert_output "$(printf '%s\n' "pgrep -f ^swayidle -w before-sleep" 'pkill -x swayidle' \
    "setsid -f swayidle -w $ALWAYS" \
    "quickshell ipc -p $HOME/.config/sway/panels/shell.qml call bar refresh idle" \
    "quickshell ipc -p $HOME/.config/sway/panels/bar-dev.qml call bar refresh idle" \
    "quickshell ipc -p $HOME/.config/sway/panels/shell.qml call osd switched awake on")"
}

@test "toggle from awake: back to the timeouts, popup" {
  stub pgrep --rc 0
  run "$SWAY/bin/idle" toggle
  assert_success
  run calls
  assert_line --regexp "^setsid -f swayidle -w timeout 300 .* $ALWAYS\$"
  assert_line "quickshell ipc -p $HOME/.config/sway/panels/shell.qml call osd switched awake off"
}

@test "status: icon only while awake" {
  stub pgrep --rc 1
  run "$SWAY/bin/idle" status
  run jq -e '.text == ""' <<<"$output"
  assert_success
  stub pgrep --rc 0
  run "$SWAY/bin/idle" status
  run jq -e '.class == "awake" and .text != ""' <<<"$output"
  assert_success
}

@test "no argument: usage, exit 2" {
  run "$SWAY/bin/idle"
  assert_failure 2
  assert_output --partial 'idle toggle'
}
