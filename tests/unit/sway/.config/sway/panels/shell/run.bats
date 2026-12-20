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
