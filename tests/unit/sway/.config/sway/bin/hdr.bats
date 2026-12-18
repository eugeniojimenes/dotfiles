#!/usr/bin/env bats

# Outputs as Sway's IPC reports them: features.hdr = can do HDR now, hdr = on.
setup() { load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"; }

outputs() { # $1 = hdr state of the two capable outputs
  stub swaymsg "[{\"name\":\"DP-1\",\"hdr\":$1,\"features\":{\"hdr\":true}},
    {\"name\":\"DP-2\",\"hdr\":$1,\"features\":{\"hdr\":true}},
    {\"name\":\"eDP-1\",\"hdr\":false,\"features\":{\"hdr\":false}}]"
}

@test "toggle when off: HDR on for every capable output, waybar signal 12" {
  waybar_up
  outputs false
  run "$SWAY/bin/hdr" toggle
  assert_success
  run calls
  assert_output "$(printf '%s\n' 'swaymsg -t get_outputs' 'swaymsg -q output DP-1 hdr on' \
    'swaymsg -q output DP-2 hdr on' 'pgrep -f ^waybar ' 'kill -s RTMIN+12 4242')"
}

@test "toggle when on: HDR off on every capable output" {
  outputs true
  run "$SWAY/bin/hdr" toggle
  assert_success
  run calls
  assert_line 'swaymsg -q output DP-1 hdr off'
  assert_line 'swaymsg -q output DP-2 hdr off'
  refute_line --partial eDP-1
}

@test "toggle with no capable output: says so, exit 1, nothing switched" {
  stub swaymsg '[{"name":"eDP-1","hdr":false,"features":{"hdr":false}}]'
  run "$SWAY/bin/hdr" toggle
  assert_failure 1
  assert_output --partial 'no output can do HDR'
  run calls
  assert_output 'swaymsg -t get_outputs'
}

@test "status: icon only while on" {
  outputs false
  run "$SWAY/bin/hdr" status
  run jq -e '.text == ""' <<<"$output"
  assert_success
  outputs true
  run "$SWAY/bin/hdr" status
  run jq -e '.class == "on" and .text != ""' <<<"$output"
  assert_success
}

@test "no argument: usage, exit 2" {
  outputs false
  run "$SWAY/bin/hdr"
  assert_failure 2
  assert_output --partial 'hdr toggle'
}
