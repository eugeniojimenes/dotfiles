import QtQuick
import QtTest
import "../../../../../../../sway/.config/sway/panels/bar/modules.mjs" as M

// modules.mjs with plain values. Run one function at a time by modules.bats.
TestCase {
  name: "modules"

  function test_media() {
    compare(M.media(null), null)
    compare(M.media({ isPlaying: false, trackTitle: "", trackArtist: "X" }), null)
    compare(M.media({ isPlaying: true, trackTitle: "Song", trackArtist: "Band" }), { text: "󰐊 Band - Song", playing: true })
    compare(M.media({ isPlaying: false, trackTitle: "Song", trackArtist: "" }), { text: "󰏤 Song", playing: false })
    const long = M.media({ isPlaying: true, trackTitle: "A".repeat(60), trackArtist: "" })
    compare(long.text, "󰐊 " + "A".repeat(M.MEDIA_MAX - 3) + "…")
    // An emoji at the cut stays whole: 37 characters of title, the 38th an emoji, cut there.
    const emoji = M.media({ isPlaying: true, trackTitle: "C".repeat(M.MEDIA_MAX - 3) + "🎵🎵", trackArtist: "" })
    compare(emoji.text, "󰐊 " + "C".repeat(M.MEDIA_MAX - 3) + "…")
    const cutEmoji = M.media({ isPlaying: true, trackTitle: "C".repeat(M.MEDIA_MAX - 4) + "🎵🎵🎵", trackArtist: "" })
    compare(cutEmoji.text, "󰐊 " + "C".repeat(M.MEDIA_MAX - 4) + "🎵…")
    const exact = M.media({ isPlaying: true, trackTitle: "B".repeat(M.MEDIA_MAX - 2), trackArtist: "" })
    compare(exact.text, "󰐊 " + "B".repeat(M.MEDIA_MAX - 2))
  }

  function test_clearsPick() {
    compare(M.clearsPick([], ["brave"], "spotify"), true)
    compare(M.clearsPick(["brave"], ["brave"], "spotify"), false)
    compare(M.clearsPick([], ["spotify"], "spotify"), false)
    compare(M.clearsPick([], ["brave"], ""), false)
    compare(M.clearsPick(["brave"], [], "spotify"), false)
    compare(M.clearsPick(null, ["brave"], "spotify"), false)
  }

  function test_network() {
    compare(M.network({ wifiEnabled: true, wired: true, wifi: true, strength: 1 }), { icon: "󰈀", off: false })
    compare(M.network({ wifiEnabled: true, wired: false, wifi: true, strength: 0 }), { icon: "󰤯", off: false })
    compare(M.network({ wifiEnabled: true, wired: false, wifi: true, strength: 0.5 }), { icon: "󰤢", off: false })
    compare(M.network({ wifiEnabled: true, wired: false, wifi: true, strength: 1 }), { icon: "󰤨", off: false })
    compare(M.network({ wifiEnabled: false, wired: false, wifi: false, strength: 0 }), { icon: "󰖪", off: false })
    compare(M.network({ wifiEnabled: true, wired: false, wifi: false, strength: 0 }), { icon: "󰤮", off: true })
  }

  function test_bluetooth() {
    compare(M.bluetooth({ enabled: false, connected: false, battery: null }), { text: "󰂲", off: true })
    compare(M.bluetooth({ enabled: true, connected: false, battery: null }), { text: "󰂯", off: false })
    compare(M.bluetooth({ enabled: true, connected: true, battery: null }), { text: "󰂱", off: false })
    compare(M.bluetooth({ enabled: true, connected: true, battery: 0.8 }), { text: "󰂱 80%", off: false })
  }

  function test_volume() {
    compare(M.volume(0.5, true), { text: "󰝟", off: true })
    compare(M.volume(0.1, false), { text: "󰕿 10%", off: false })
    compare(M.volume(0.45, false), { text: "󰖀 45%", off: false })
    compare(M.volume(1, false), { text: "󰕾 100%", off: false })
  }

  function test_nextProfile() {
    const all = ["power-saver", "balanced", "performance"]
    compare(M.nextProfile(all, "power-saver"), "balanced")
    compare(M.nextProfile(all, "performance"), "power-saver")
    compare(M.nextProfile(["power-saver", "balanced"], "balanced"), "power-saver")
  }

  function test_battery() {
    compare(M.battery(0.5, 1), { text: "󰂄 50%", level: "charging" })
    compare(M.battery(1, 4), { text: "󰚥 100%", level: "charging" })
    compare(M.battery(0.79, 5), { text: "󰚥 79%", level: "charging" })
    compare(M.battery(1, 2), { text: "󰁹 100%", level: "" })
    compare(M.battery(0.5, 2), { text: "󰁾 50%", level: "" })
    compare(M.battery(0.25, 2), { text: "󰁻 25%", level: "warning" })
    compare(M.battery(0.1, 2), { text: "󰁺 10%", level: "critical" })
    compare(M.battery(0.05, 2), { text: "󰂎 5%", level: "critical" })
    compare(M.battery(0.05, 1), { text: "󰂄 5%", level: "charging" })
  }

  function test_tips() {
    compare(M.mediaTip(null), "")
    compare(M.mediaTip({ trackTitle: "Song", trackArtist: "Band", identity: "Spotify" }), "Spotify: Band - Song")
    compare(M.mediaTip({ trackTitle: "A".repeat(60), trackArtist: "", identity: "" }), "A".repeat(60))
    compare(M.networkTip({ wifiEnabled: true, wired: true, wifi: true, ssid: "Home", strength: 1, ip: "10.0.0.2" }), "Wired, 10.0.0.2")
    compare(M.networkTip({ wifiEnabled: true, wired: false, wifi: true, ssid: "Home", strength: 0.734, ip: "" }), "Wi-Fi Home (73%)")
    compare(M.networkTip({ wifiEnabled: true, wired: false, wifi: true, ssid: "Home", strength: 0.5, ip: "192.168.0.12" }), "Wi-Fi Home (50%), 192.168.0.12")
    compare(M.networkTip({ wifiEnabled: false, wired: false, wifi: false, ssid: "", strength: 0, ip: "" }), "Wi-Fi off")
    compare(M.networkTip({ wifiEnabled: true, wired: false, wifi: false, ssid: "", strength: 0, ip: "" }), "Disconnected")
    compare(M.bluetoothTip({ enabled: false, names: [] }), "Bluetooth off")
    compare(M.bluetoothTip({ enabled: true, names: [] }), "Bluetooth on, nothing connected")
    compare(M.bluetoothTip({ enabled: true, names: ["Headphones", "Mouse"] }), "Connected: Headphones, Mouse")
    compare(M.volumeTip(0.456, false, "Speakers"), "Speakers: 46%")
    compare(M.volumeTip(0.5, true, "Speakers"), "Speakers: muted")
  }

  function test_ipv4() {
    compare(M.ipv4("3: wlp2s0    inet 192.168.0.12/24 brd 192.168.0.255 scope global dynamic wlp2s0\\       valid_lft 86000sec"), "192.168.0.12")
    compare(M.ipv4(""), "")
    compare(M.ipv4("3: wlp2s0    inet6 fe80::1/64 scope link"), "")
  }
}
