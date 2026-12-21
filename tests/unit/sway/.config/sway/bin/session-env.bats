#!/usr/bin/env bats

setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  link_sway
  # Named as Sway names it, with a PID that runs: this test's own.
  export SWAYSOCK=$BATS_TEST_TMPDIR/sway-ipc.1000.$$.sock
  touch "$SWAYSOCK"
}

@test "Sway exits: session target started, then stopped once its socket is gone" {
  # Real Sway closes before the shutdown event arrives: swaymsg fails and the socket goes.
  echo '[[ $1 == -t && $2 == subscribe ]] && { rm -f "$SWAYSOCK"; exit 1; }' >"$STUBS/swaymsg.sh"
  run "$SWAY/bin/session-env"
  assert_success
  run calls
  assert_line --index 0 'systemctl --user set-environment XDG_CURRENT_DESKTOP=sway'
  assert_line 'systemctl --user start sway-session.target'
  assert_line --index 6 'systemctl --user stop sway-session.target'
}

@test "shutdown event with the socket still there: subscribed again, target stopped only after it is gone" {
  echo '[[ -e $STUBS/once ]] && { rm -f "$SWAYSOCK"; exit 1; }; touch "$STUBS/once"; exit 0' >"$STUBS/swaymsg.sh"
  run "$SWAY/bin/session-env"
  assert_success
  run grep -c '^swaymsg -t subscribe' "$STUBS/calls"
  assert_output 2
  run tail -1 "$STUBS/calls"
  assert_output 'systemctl --user stop sway-session.target'
}

@test "Sway crashed (socket left, its PID gone): target stopped, no endless wait" {
  sh -c 'exit 0' &
  dead=$!
  wait "$dead"
  export SWAYSOCK=$BATS_TEST_TMPDIR/sway-ipc.1000.$dead.sock
  touch "$SWAYSOCK"
  run "$SWAY/bin/session-env"
  assert_success
  run calls
  refute_line --regexp '^swaymsg '
  assert_line 'systemctl --user stop sway-session.target'
}
