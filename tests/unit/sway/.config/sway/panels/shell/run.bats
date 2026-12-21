#!/usr/bin/env bats

setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  link_sway
}

@test "start: the pragma lines of shell.qml recorded in the runtime dir, then Quickshell runs it" {
  stub pgrep --rc 1
  stub quickshell --rc 0
  run "$SWAY/panels/shell/run"
  assert_success
  run cat "$XDG_RUNTIME_DIR/sway-shell-pragmas"
  assert_output "$(grep '^//@ pragma' "$SWAY/panels/shell.qml")"
  run calls
  assert_line "quickshell -p $HOME/.config/sway/panels/shell.qml"
}

@test "already running: nothing recorded, no second instance" {
  stub pgrep --rc 0
  run "$SWAY/panels/shell/run"
  assert_success
  [[ ! -e $XDG_RUNTIME_DIR/sway-shell-pragmas ]]
  run calls
  refute_line --regexp '^quickshell '
}

@test "crash: started again while Sway runs" {
  stub pgrep --rc 1
  # Socket named as Sway names it, with a PID that runs: this test's own.
  export SWAYSOCK=$BATS_TEST_TMPDIR/sway-ipc.1000.$$.sock
  touch "$SWAYSOCK"
  # First start crashes, the second exits clean.
  echo '[[ -e $STUBS/crashed ]] || { touch "$STUBS/crashed"; exit 1; }' >"$STUBS/quickshell.sh"
  run "$SWAY/panels/shell/run"
  assert_success
  run grep -c '^quickshell ' "$STUBS/calls"
  assert_output 2
}

@test "crash after Sway exited (logout): not started again" {
  stub pgrep --rc 1
  stub quickshell --rc 1
  SWAYSOCK=$BATS_TEST_TMPDIR/gone.sock run "$SWAY/panels/shell/run"
  assert_success
  run grep -c '^quickshell ' "$STUBS/calls"
  assert_output 1
}

@test "crash after Sway crashed (socket left, its PID gone): not started again" {
  stub pgrep --rc 1
  stub quickshell --rc 1
  sh -c 'exit 0' &
  dead=$!
  wait "$dead"
  export SWAYSOCK=$BATS_TEST_TMPDIR/sway-ipc.1000.$dead.sock
  touch "$SWAYSOCK"
  run "$SWAY/panels/shell/run"
  assert_success
  run grep -c '^quickshell ' "$STUBS/calls"
  assert_output 1
}
