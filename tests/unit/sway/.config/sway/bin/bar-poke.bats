#!/usr/bin/env bats

setup() { load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"; }

# Fake /proc entry: waybar PID $1 with SigCgt mask $2 (hex).
bar() {
  mkdir -p "$PROCFS/$1"
  printf 'Name:\t.waybar-wrapped\nSigCgt:\t%s\n' "$2" >"$PROCFS/$1/status"
}

@test "ready bar: SIGRTMIN+N to every waybar that catches it" {
  waybar_up
  echo 'echo 4242; echo 4343' >"$STUBS/pgrep.sh"
  bar 4343 fffffffd00010a02
  run "$SWAY/bin/bar-poke" 11
  assert_success
  run calls
  assert_output "$(printf '%s\n' 'pgrep -f ^waybar ' 'kill -s RTMIN+11 4242' 'kill -s RTMIN+11 4343')"
}

@test "bar still starting (signal not caught yet): skipped, never killed by the signal" {
  export PROCFS=$BATS_TEST_TMPDIR/proc
  stub pgrep $'500\n600'
  # 500: only SIGCHLD, SIGINT... caught, no real-time handlers yet. 600: gone before its status was read.
  bar 500 0000000000010a02
  run "$SWAY/bin/bar-poke" 11
  assert_success
  run calls
  assert_output 'pgrep -f ^waybar '
}

@test "no waybar running: nothing sent, exit 0" {
  stub pgrep --rc 1
  run "$SWAY/bin/bar-poke" 8
  assert_success
  run calls
  assert_output 'pgrep -f ^waybar '
}

@test "missing, non-numeric or out-of-range N: usage, exit 2" {
  for arg in '' x 0 31; do
    run "$SWAY/bin/bar-poke" ${arg:+"$arg"}
    assert_failure 2
    assert_output --partial 'bar-poke N'
  done
  run calls
  assert_output ''
}
