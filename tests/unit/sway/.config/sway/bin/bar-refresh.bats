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

@test "unknown or missing name: usage, exit 2, no bar asked" {
  for arg in "" hdr dnd; do
    run "$SWAY/bin/bar-refresh" ${arg:+"$arg"}
    assert_failure 2
    assert_output --partial 'bar-refresh NAME'
  done
  run calls
  assert_output ""
}
