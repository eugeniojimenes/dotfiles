#!/usr/bin/env bats
# bar/indicators.mjs through qmltestrunner (QtTest, offscreen: no Wayland). One @test per function in indicators.qml.

setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  QML=$(dirname "$(readlink -f "$(command -v qmltestrunner)")")/../lib/qt-6/qml
  export QT_QPA_PLATFORM=offscreen
}

qt() {
  run qmltestrunner -import "$QML" -input "$BATS_TEST_DIRNAME/indicators.qml" "indicators::$1"
  assert_success
  assert_output --partial "PASS   : qmltestrunner::indicators::$1()"
}

@test "order: record, idle, night light, dnd, hdr; hdr has no off icon" { qt test_order; }
@test "run: record stops while on and asks for an area while off, the rest toggle" { qt test_run; }
@test "isOn: status JSON with text = on, empty text, no JSON or no output = off" { qt test_isOn; }
@test "dndOn: dnd in the daemon's mode list, also next to record or share" { qt test_dndOn; }
