#!/usr/bin/env bats

# The check itself needs a real headless Sway and Quickshell: static step shell-alive runs it both ways. Here only what
# happens around it.
setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  link_sway
  reload=$SWAY/panels/shell/reload
}

@test "unknown argument: usage on stderr, exit 2, nothing runs" {
  run "$reload" --nope
  assert_failure 2
  assert_output --partial 'reload --check'
  run calls
  assert_output ''
}

@test "check fails (no headless Sway): exit 1, the live process is never asked to reload" {
  run "$reload"
  assert_failure 1
  assert_output --partial 'headless Sway did not start'
  run calls
  refute_output --partial 'call shell reload'
}
