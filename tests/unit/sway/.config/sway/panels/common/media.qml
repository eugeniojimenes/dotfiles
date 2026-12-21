import QtQuick
import QtTest
import "../../../../../../../sway/.config/sway/panels/common/media.mjs" as Media

// media.mjs with fake Mpris players. Run one function at a time by media.bats.
TestCase {
  name: "media"

  function player(dbusName, isPlaying, trackTitle) {
    return { dbusName: "org.mpris.MediaPlayer2." + dbusName, isPlaying: isPlaying, trackTitle: trackTitle }
  }

  function test_media_player() {
    var spotify = player("spotify", false, "Song")
    var brave = player("brave", true, "Video")
    var stale = player("chromium", false, "")
    compare(Media.mediaPlayers([spotify, stale, brave]), [spotify, brave])
    compare(Media.mediaPlayer([spotify, brave], ""), brave)
    compare(Media.mediaPlayer([spotify, brave], "spotify"), spotify)
    compare(Media.mediaPlayer([spotify, brave], "gone"), brave)
    compare(Media.mediaPlayer([stale, spotify], ""), spotify)
    compare(Media.mediaPlayer([stale], "chromium"), null)
    compare(Media.mediaPlayer([], ""), null)
  }

  function test_instance() {
    compare(Media.instance(player("brave.instance123", true, "Video")), "brave.instance123")
  }
}
