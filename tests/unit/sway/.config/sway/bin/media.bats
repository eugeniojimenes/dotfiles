#!/usr/bin/env bats
# playerctl stubbed: $STUBS/players holds the `playerctl -a metadata` lines (status, instance, name, artist, title).

setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  # Players listed by `-a metadata`.
  echo '[[ $1 == -a ]] && cat "$STUBS/players"' >"$STUBS/playerctl.sh"
}

players() {
  local line
  : >"$STUBS/players"
  for line in "$@"; do printf '%s\n' "${line//|/$'\x1f'}" >>"$STUBS/players"; done
}

@test "toggle, next, previous: on the playing player" {
  players 'Paused|spotify|spotify|A|Song' 'Playing|brave.instance1|brave|B|Video'
  for action in toggle next previous; do run "$SWAY/bin/media" "$action"; done
  run grep -v -e ' -a ' -e '^quickshell' "$STUBS/calls"
  assert_output "$(printf '%s\n' 'playerctl -p brave.instance1 play-pause' 'playerctl -p brave.instance1 next' \
    'playerctl -p brave.instance1 previous')"
}

@test "toggle without a player holding a track: playerctl's own pick" {
  players 'Stopped|spotify|spotify||'
  run "$SWAY/bin/media" toggle
  run grep -v -e ' -a ' -e '^quickshell' "$STUBS/calls"
  assert_output 'playerctl play-pause'
}

@test "pick: that player wins while it has a track" {
  players 'Playing|brave.instance1|brave|B|Video' 'Paused|spotify|spotify|A|Song'
  run "$SWAY/bin/media" pick spotify
  assert_success
  run "$SWAY/bin/media" toggle
  run grep -v -e ' -a ' -e '^quickshell' "$STUBS/calls"
  assert_output 'playerctl -p spotify play-pause'
}

@test "pick: a picked player without a track is skipped" {
  players 'Playing|brave.instance1|brave|B|Video' 'Stopped|spotify|spotify||'
  echo spotify >"$XDG_RUNTIME_DIR/sway-media-player"
  run "$SWAY/bin/media" toggle
  run grep -v -e ' -a ' -e '^quickshell' "$STUBS/calls"
  assert_output 'playerctl -p brave.instance1 play-pause'
}

@test "pick without a player: usage error, exit 2" {
  run "$SWAY/bin/media" pick
  assert_failure 2
}

@test "no argument: usage, exit 2" {
  run "$SWAY/bin/media"
  assert_failure 2
  assert_output --partial 'media toggle'
}

@test "toggle, next, previous: track popup asked for the player and the action, none without a player" {
  players 'Playing|brave.instance1|brave|B|Video'
  run "$SWAY/bin/media" next
  run grep '^quickshell' "$STUBS/calls"
  assert_output "quickshell ipc -p $HOME/.config/sway/panels/shell.qml call osd track brave.instance1 next"
  : >"$STUBS/calls"
  players 'Stopped|spotify|spotify||'
  run "$SWAY/bin/media" toggle
  run grep -c '^quickshell' "$STUBS/calls"
  assert_output 0
}
