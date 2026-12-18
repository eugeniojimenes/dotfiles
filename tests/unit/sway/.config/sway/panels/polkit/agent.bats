#!/usr/bin/env bats
# polkit/agent.mjs through qmltestrunner (QtTest, offscreen: no Wayland). One @test per function in agent.qml.

setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  QML=$(dirname "$(readlink -f "$(command -v qmltestrunner)")")/../lib/qt-6/qml
  export QT_QPA_PLATFORM=offscreen
}

qt() {
  run qmltestrunner -import "$QML" -input "$BATS_TEST_DIRNAME/agent.qml" "agent::$1"
  assert_success
  assert_output --partial "PASS   : qmltestrunner::agent::$1()"
}

@test "prompt: PAM's prompt without the colon, Password when empty" { qt test_prompt; }
@test "note: PAM's message first, a retry line after a wrong password, nothing otherwise" { qt test_note; }
