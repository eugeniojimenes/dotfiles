#!/usr/bin/env bats

setup() { load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"; }

@test "name: both bars asked to read it again, live and draft" {
  run "$SWAY/bin/bar-refresh" idle
  assert_success
  run calls
  assert_output "$(printf '%s\n' "quickshell ipc -p $HOME/.config/sway/panels/shell.qml call bar refresh idle" \
    "quickshell ipc -p $HOME/.config/sway/panels/bar-dev.qml call bar refresh idle")"
}

@test "no bar running or no bar target: output hidden, exit 0" {
  stub quickshell --rc 255 'No running instances'
  run "$SWAY/bin/bar-refresh" record
  assert_success
  assert_output ""
}

@test "frozen bar: given up after 2 s, the next bar still asked, exit 0" {
  # Only the live bar hangs; the draft answers.
  echo '[[ $3 == */shell.qml ]] && sleep 30' >"$STUBS/quickshell.sh"
  SECONDS=0
  run "$SWAY/bin/bar-refresh" nightlight
  assert_success
  ((SECONDS < 10))
  run grep -c '^quickshell ' "$STUBS/calls"
  assert_output 2
}

@test "unknown or missing name: usage, exit 2, no bar asked" {
  for arg in "" hdr dnd; do
    run "$SWAY/bin/bar-refresh" ${arg:+"$arg"}
    assert_failure 2
    assert_output --partial 'bar-refresh NAME'
  done
  run calls
  assert_output ""
}
