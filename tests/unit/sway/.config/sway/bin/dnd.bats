#!/usr/bin/env bats

setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  QS="quickshell ipc -p $HOME/.config/sway/panels/shell.qml call notifications"
}

@test "toggle, share-on, share-off, record-on, record-off: mode change over IPC, nothing else" {
  for arg in toggle share-on share-off record-on record-off; do run "$SWAY/bin/dnd" "$arg"; done
  run calls
  assert_output "$(printf '%s\n' "$QS modeToggle dnd" "$QS modeOn screenshare" "$QS modeOff screenshare" \
    "$QS modeOn recording" "$QS modeOff recording")"
}
