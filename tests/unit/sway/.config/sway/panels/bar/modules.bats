#!/usr/bin/env bats
# bar/modules.mjs through qmltestrunner (QtTest, offscreen: no Wayland). One @test per function in modules.qml.

setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  QML=$(dirname "$(readlink -f "$(command -v qmltestrunner)")")/../lib/qt-6/qml
  export QT_QPA_PLATFORM=offscreen
}

qt() {
  run qmltestrunner -import "$QML" -input "$BATS_TEST_DIRNAME/modules.qml" "modules::$1"
  assert_success
  assert_output --partial "PASS   : qmltestrunner::modules::$1()"
}

@test "media: play or pause glyph, artist - title, cut to 40 characters with an ellipsis, hidden without a track" { qt test_media; }
@test "clearsPick: another player starting to play ends the pick, the picked one, one already playing or one found at start does not" { qt test_clearsPick; }
@test "network: cable first, Wi-Fi bars by strength, Wi-Fi off, disconnected dimmed" { qt test_network; }
@test "bluetooth: off dimmed, on, connected with the device's battery when known" { qt test_bluetooth; }
@test "volume: three glyph steps with the percentage, muted glyph alone dimmed" { qt test_volume; }
@test "nextProfile: the next available profile, wrapping around, performance skipped when missing" { qt test_nextProfile; }
@test "battery: charging and plugged glyphs, eleven charge steps, warning at 25% and critical at 10% on battery" { qt test_battery; }
@test "tips: whole track with the player, connection with Wi-Fi name, signal and address, Bluetooth devices, output and volume" { qt test_tips; }
@test "ipv4: first IPv4 address of ip -o output, none for IPv6 only or no output" { qt test_ipv4; }
