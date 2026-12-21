#!/usr/bin/env bats
# common/media.mjs through qmltestrunner (QtTest, offscreen: no Wayland). One @test per function in media.qml.

setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  QML=$(dirname "$(readlink -f "$(command -v qmltestrunner)")")/../lib/qt-6/qml
  export QT_QPA_PLATFORM=offscreen
}

qt() {
  run qmltestrunner -import "$QML" -input "$BATS_TEST_DIRNAME/media.qml" "media::$1"
  assert_success
  assert_output --partial "PASS   : qmltestrunner::media::$1()"
}

@test "media card: the chosen player, else the playing one, else a paused one with a track; stale ones skipped" { qt test_media_player; }
@test "player instance: D-Bus name without the MPRIS prefix, as playerctl names it" { qt test_instance; }
