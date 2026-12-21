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

# What shell/run records at start: the pragma lines of shell.qml, as they are now.
started() { grep '^//@ pragma' "$SWAY/panels/shell.qml" >"$XDG_RUNTIME_DIR/sway-shell-pragmas"; }

@test "check fails (no headless Sway): exit 1, the live process is never asked to reload" {
  started
  run "$reload"
  assert_failure 1
  assert_output --partial 'headless Sway did not start'
  run calls
  refute_output --partial 'call shell reload'
}

@test "pragma lines changed since the live process started: refused before the check, restart named" {
  # A pragma shell.qml never had: the test holds whatever pragmas the file has now.
  printf '%s\n' '//@ pragma Env STALE=1' >"$XDG_RUNTIME_DIR/sway-shell-pragmas"
  run "$reload"
  assert_failure 1
  assert_output --partial 'apply only at start'
  assert_output --partial "pkill -fx 'quickshell -p $HOME/.config/sway/panels/shell.qml'"
  refute_output --partial 'headless Sway'
  run calls
  refute_output --partial 'call shell reload'
}

@test "start of the live process not recorded: refused the same way" {
  run "$reload"
  assert_failure 1
  assert_output --partial 'not recorded'
  run calls
  refute_output --partial 'call shell reload'
}

@test "TERM or Ctrl-C during the check: the headless Sway's process group killed, exit 130" {
  # The real setsid on a Sway that never opens its socket, so the check waits for it; its PID kept for the test.
  echo 'echo $$ >"$STUBS/sway.pid"; exec "$(type -Pa setsid | sed -n 2p)" sleep 300' >"$STUBS/setsid.sh"
  "$reload" --check 2>/dev/null &
  pid=$!
  for _ in $(seq 50); do
    [[ -s $STUBS/sway.pid ]] && break
    sleep 0.1
  done
  sway=$(cat "$STUBS/sway.pid")
  sleep 0.3 # past the exec into setsid
  kill -TERM "$pid"
  rc=0
  wait "$pid" || rc=$?
  ((rc == 130))
  for _ in $(seq 20); do
    kill -0 "$sway" 2>/dev/null || break
    sleep 0.1
  done
  run kill -0 "$sway"
  assert_failure
}
