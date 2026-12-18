#!/usr/bin/env bats

# The sibling scripts are fakes in ~/.config/sway/bin: `status` prints the canned JSON, `modes` the canned modes.
setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  mkdir -p "$HOME/.config/sway/bin"
}

fake() { # NAME OUTPUT
  printf '#!/bin/sh\nprintf "%%s\\n" %q\n' "$2" >"$HOME/.config/sway/bin/$1"
  chmod +x "$HOME/.config/sway/bin/$1"
}

@test "on module: icon with class on and the click's action while on, empty while off" {
  fake idle '{"text": "x", "class": "awake"}'
  run "$SWAY/bin/indicator" idle on
  assert_success
  run jq -e '.class == "on" and .text != "" and .tooltip == "Allow idle lock and screensaver"' <<<"$output"
  assert_success
  fake idle '{"text": ""}'
  run "$SWAY/bin/indicator" idle on
  run jq -e '.text == ""' <<<"$output"
  assert_success
}

@test "off module: icon with class off and the click's action while off, empty while on" {
  fake nightlight '{"text": ""}'
  run "$SWAY/bin/indicator" nightlight off
  run jq -e '.class == "off" and .text != "" and .tooltip == "Night light"' <<<"$output"
  assert_success
  fake nightlight '{"text": "x", "class": "on"}'
  run "$SWAY/bin/indicator" nightlight off
  run jq -e '.text == ""' <<<"$output"
  assert_success
}

@test "dnd: on from the daemon's mode list, also while recording hides the bell's dnd class" {
  fake dnd 'recording dnd'
  run "$SWAY/bin/indicator" dnd on
  run jq -e '.class == "on" and .tooltip == "Allow notifications"' <<<"$output"
  assert_success
  fake dnd 'recording'
  run "$SWAY/bin/indicator" dnd off
  run jq -e '.class == "off" and .tooltip == "Silence notifications"' <<<"$output"
  assert_success
}

@test "daemon or script down: counts as off, output still JSON" {
  fake dnd 'Target not found.'
  run "$SWAY/bin/indicator" dnd off
  run jq -e '.class == "off"' <<<"$output"
  assert_success
  fake record 'garbage'
  run "$SWAY/bin/indicator" record on
  run jq -e '.text == ""' <<<"$output"
  assert_success
}

@test "unknown name or state: usage, exit 2" {
  run "$SWAY/bin/indicator" hdr on
  assert_failure 2
  assert_output --partial 'indicator NAME on|off'
  run "$SWAY/bin/indicator" idle maybe
  assert_failure 2
}
