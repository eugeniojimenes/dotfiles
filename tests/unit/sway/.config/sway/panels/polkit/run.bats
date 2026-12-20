#!/usr/bin/env bats

setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  link_sway
}

@test "start: Quickshell runs the agent" {
  stub pgrep --rc 1
  run "$SWAY/panels/polkit/run"
  assert_success
  run calls
  assert_line "quickshell -p $HOME/.config/sway/panels/polkit.qml"
}

@test "already running: no second agent" {
  stub pgrep --rc 0
  run "$SWAY/panels/polkit/run"
  assert_success
  run calls
  refute_line --regexp '^quickshell '
}

@test "crash: started again while Sway runs" {
  stub pgrep --rc 1
  touch "$BATS_TEST_TMPDIR/sway.sock"
  # First start crashes, the second exits clean.
  echo '[[ -e $STUBS/crashed ]] || { touch "$STUBS/crashed"; exit 1; }' >"$STUBS/quickshell.sh"
  SWAYSOCK=$BATS_TEST_TMPDIR/sway.sock run "$SWAY/panels/polkit/run"
  assert_success
  run grep -c '^quickshell ' "$STUBS/calls"
  assert_output 2
}

@test "crash after Sway exited (logout): not started again" {
  stub pgrep --rc 1
  stub quickshell --rc 1
  SWAYSOCK=$BATS_TEST_TMPDIR/gone.sock run "$SWAY/panels/polkit/run"
  assert_success
  run grep -c '^quickshell ' "$STUBS/calls"
  assert_output 1
}
