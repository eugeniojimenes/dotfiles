#!/usr/bin/env bats

setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  export SWAYSOCK=/run/user/1000/sway-ipc.test.sock
  paused=$XDG_RUNTIME_DIR/sway-nightlight.paused
}

# get_tree with one window: $1 = app_id, $2 = fullscreen_mode, $3 = visible.
tree() { printf '{"nodes": [{"app_id": "%s", "fullscreen_mode": %s, "visible": %s}]}\n' "$@"; }

popup() { echo "quickshell ipc -p $HOME/.config/sway/panels/shell.qml call osd switched nightlight $1"; }

@test "toggle when off: gammastep holds 5500 K, bar refresh, popup" {
  stub pgrep --rc 1
  run "$SWAY/bin/nightlight" toggle
  assert_success
  run calls
  assert_output "$(printf '%s\n' 'pgrep -f (^|/)gammastep -m wayland -O' 'pgrep -f (^|/)gammastep -m wayland -O' \
    'swaymsg -t get_tree' \
    "setsid -f sh -c gammastep -m wayland -O 5500; rc=\$?; echo \"\$(date +%T) exit \$rc\"; \"\$1\" nightlight sh $SWAY/bin/bar-refresh" \
    "quickshell ipc -p $HOME/.config/sway/panels/shell.qml call bar refresh nightlight" \
    "quickshell ipc -p $HOME/.config/sway/panels/bar-dev.qml call bar refresh nightlight" "$(popup on)")"
}

@test "toggle when on: gammastep ended, nothing new starts, popup" {
  stub pgrep --rc 0
  run "$SWAY/bin/nightlight" toggle
  assert_success
  run calls
  assert_line 'pkill -f (^|/)gammastep -m wayland -O'
  refute_line --partial setsid
  assert_line "$(popup off)"
}

@test "on and off: already in that state, nothing runs, no popup" {
  stub pgrep --rc 0
  run "$SWAY/bin/nightlight" on
  assert_success
  stub pgrep --rc 1
  run "$SWAY/bin/nightlight" off
  assert_success
  run calls
  refute_line --partial setsid
  refute_line --partial pkill
  refute_line --partial quickshell
}

@test "auto: on from 19:00 to 06:59, off from 07:00 to 18:59" {
  export WAYLAND_DISPLAY=wayland-1
  stub pgrep --rc 1
  for h in 19 23 00 06; do NIGHTLIGHT_HOUR=$h run "$SWAY/bin/nightlight" auto; done
  stub pgrep --rc 0
  for h in 07 08 12 18; do NIGHTLIGHT_HOUR=$h run "$SWAY/bin/nightlight" auto; done
  run calls
  run grep -c 'setsid -f sh -c gammastep' <<<"$output"
  assert_output 4
  run calls
  run grep -c 'pkill -f (^|/)gammastep' <<<"$output"
  assert_output 4
}

@test "auto without a Wayland session (timer before login): nothing runs" {
  unset WAYLAND_DISPLAY
  NIGHTLIGHT_HOUR=20 run "$SWAY/bin/nightlight" auto
  assert_success
  run calls
  assert_output ''
}

@test "status: icon only while on" {
  stub pgrep --rc 1
  run "$SWAY/bin/nightlight" status
  run jq -e '.text == ""' <<<"$output"
  assert_success
  stub pgrep --rc 0
  run "$SWAY/bin/nightlight" status
  run jq -e '.class == "on" and .text != ""' <<<"$output"
  assert_success
}

@test "no argument: usage, exit 2" {
  run "$SWAY/bin/nightlight"
  assert_failure 2
  assert_output --partial 'nightlight toggle'
  assert_output --partial 'nightlight auto'
}

@test "on: gammastep's error text and exit code logged in the runtime dir, then the bar reads the state again" {
  stub pgrep --rc 1
  stub gammastep --rc 1 'Failed to set gamma ramps'
  # setsid runs its command here, in the foreground.
  echo '[[ $1 == -f ]] && shift; "$@"; exit' >"$STUBS/setsid.sh"
  run "$SWAY/bin/nightlight" on
  assert_success
  run cat "$XDG_RUNTIME_DIR/sway-nightlight.log"
  assert_line 'Failed to set gamma ramps'
  assert_line --regexp '^[0-9]{2}:[0-9]{2}:[0-9]{2} exit 1$'
  # Once on the switch, once when gammastep ended.
  run grep -c "^quickshell ipc -p $HOME/.config/sway/panels/shell.qml call bar refresh nightlight$" "$STUBS/calls"
  assert_output 2
}

@test "on with a video app fullscreen and shown: on but paused, gammastep not started, popup" {
  stub pgrep --rc 1
  tree mpv 1 true >"$STUBS/swaymsg.out"
  run "$SWAY/bin/nightlight" on
  assert_success
  run cat "$paused"
  assert_output "$SWAYSOCK"
  run calls
  refute_line --partial setsid
  assert_line "$(popup on)"
  run "$SWAY/bin/nightlight" status
  run jq -e '.class == "on"' <<<"$output"
  assert_success
}

@test "on with a terminal fullscreen, or a video on a hidden workspace: gammastep starts" {
  stub pgrep --rc 1
  tree Alacritty 1 true >"$STUBS/swaymsg.out"
  run "$SWAY/bin/nightlight" on
  tree mpv 1 false >"$STUBS/swaymsg.out"
  run "$SWAY/bin/nightlight" on
  run calls
  run grep -c 'setsid -f sh -c gammastep' <<<"$output"
  assert_output 2
}

@test "watch: video fullscreen pauses silently, its end resumes, title events skipped" {
  stub pgrep --rc 0
  # get_tree answers in turn: start (no fullscreen), fullscreen_mode event (mpv), close event (nothing).
  {
    tree mpv 0 true
    tree mpv 1 true
    tree mpv 0 true
  } >"$BATS_TEST_TMPDIR/trees"
  cat >"$STUBS/swaymsg.sh" <<'SH'
if [[ $* == *subscribe* ]]; then
  echo '{ "change": "fullscreen_mode", "container": {} }'
  echo '{ "change": "title", "container": {} }'
  echo '{ "change": "close", "container": {} }'
  exit 0
fi
n=$(($(cat "$STUBS/n" 2>/dev/null || echo 0) + 1))
echo $n >"$STUBS/n"
sed -n "${n}p" "$BATS_TEST_TMPDIR/trees"
exit 0
SH
  run "$SWAY/bin/nightlight" watch
  assert_success
  [[ ! -e $paused ]]
  run calls
  run grep -c 'swaymsg -t get_tree' <<<"$output"
  assert_output 3
  run calls
  run grep -E -o '^(pkill|setsid)' <<<"$output"
  assert_output "$(printf 'pkill\nsetsid')"
  run calls
  refute_line --partial quickshell
}

@test "off while paused: pause cleared, popup, a later fullscreen end starts nothing" {
  stub pgrep --rc 1
  echo "$SWAYSOCK" >"$paused"
  run "$SWAY/bin/nightlight" off
  assert_success
  [[ ! -e $paused ]]
  run calls
  assert_line "$(popup off)"
  refute_line --partial pkill
  tree mpv 0 true >"$STUBS/swaymsg.out"
  run "$SWAY/bin/nightlight" watch
  run calls
  refute_line --partial setsid
}

@test "pause file from an earlier session: off, nothing resumed" {
  stub pgrep --rc 1
  echo /run/user/1000/sway-ipc.old.sock >"$paused"
  run "$SWAY/bin/nightlight" status
  run jq -e '.text == ""' <<<"$output"
  assert_success
}
