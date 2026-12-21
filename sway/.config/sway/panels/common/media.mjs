// Media player choice shared by the sound panel's card (../sound) and the bar (../bar), so both show the same player.
// `players` = Mpris.players.values (isPlaying, trackTitle, dbusName), or fake ones in tests. `chosen` = instance picked
// with the card's arrows, shared with bin/media through $XDG_RUNTIME_DIR/sway-media-player, "" when none.

// Players the card can show: playing, or holding a track. A browser keeps a stopped player with no track after its
// media ends; the card skips it.
export function mediaPlayers(players) {
  return players.filter((player) => player.isPlaying || player.trackTitle);
}

// playerctl's name for a player ("spotify", "brave.instance123"): its D-Bus name without the MPRIS prefix.
export function instance(player) {
  return player.dbusName.replace("org.mpris.MediaPlayer2.", "");
}

// Player the card shows: the chosen one while it still has a track, else the first playing, else the first with a
// track (paused), else null (card hidden).
export function mediaPlayer(players, chosen) {
  const list = mediaPlayers(players);
  return (
    list.find((player) => instance(player) === chosen) || list.find((player) => player.isPlaying) || list[0] || null
  );
}
