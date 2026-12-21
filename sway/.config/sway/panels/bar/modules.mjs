// Right side of the bar: text and state of each module from plain values, so tests/unit can check them.
// Spec: docs/specs/bar.md. Glyphs and steps as waybar had them.

// Text past this many characters ends in "…" (waybar's max-length): the track never pushes the rest off the bar.
export const MEDIA_MAX = 40;

// Track line: play or pause glyph, "artist - title" or the title alone. null without a track (module hidden).
// `player` = an Mpris player or a fake one: isPlaying, trackTitle, trackArtist.
export function media(player) {
  if (!player || !player.trackTitle) return null;
  const track = player.trackArtist ? `${player.trackArtist} - ${player.trackTitle}` : player.trackTitle;
  const chars = codePoints(`${player.isPlaying ? "󰐊" : "󰏤"} ${track}`);
  const text = chars.length > MEDIA_MAX ? chars.slice(0, MEDIA_MAX - 1).join("") + "…" : chars.join("");
  return { text, playing: player.isPlaying };
}

// String split by code point: the glyphs and emoji are two UTF-16 units, never cut in half.
// WARN: not Array.from: Qt's JS engine splits a string into UTF-16 units there.
function codePoints(text) {
  const out = [];
  for (let i = 0; i < text.length; i++) {
    const unit = text.charCodeAt(i);
    const pair = unit >= 0xd800 && unit < 0xdc00 && i + 1 < text.length;
    out.push(pair ? text.slice(i, i + 2) : text[i]);
    if (pair) i++;
  }
  return out;
}

// A player that starts playing ends the pick (bin/media pick) of another one: the bar follows what plays again.
// `before`, `now` = instances playing; `chosen` = the picked one, "" for none. `before` null = first reading since
// the bar started or reloaded: players found playing then did not just start.
export function clearsPick(before, now, chosen) {
  if (before === null) return false;
  return chosen !== "" && now.some((instance) => instance !== chosen && !before.includes(instance));
}

// Network glyph: wired first, then Wi-Fi bars by the connected network's strength (0..1).
// off = dimmed (disconnected); Wi-Fi off with no cable is a state of its own, not dimmed.
export function network({ wifiEnabled, wired, wifi, strength }) {
  if (wired) return { icon: "󰈀", off: false };
  if (wifi) return { icon: ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"][Math.min(4, Math.floor(strength * 5))], off: false };
  if (!wifiEnabled) return { icon: "󰖪", off: false };
  return { icon: "󰤮", off: true };
}

// Bluetooth glyph: off (or no adapter) dimmed, a connected device with its battery (0..1, null when unknown).
export function bluetooth({ enabled, connected, battery }) {
  if (!enabled) return { text: "󰂲", off: true };
  if (!connected) return { text: "󰂯", off: false };
  return { text: battery === null ? "󰂱" : `󰂱 ${Math.round(battery * 100)}%`, off: false };
}

// Volume of the default output (0..1): three glyph steps and the percentage; muted = the mute glyph alone, dimmed.
export function volume(level, muted) {
  if (muted) return { text: "󰝟", off: true };
  const percent = Math.round(level * 100);
  return { text: `${["󰕿", "󰖀", "󰕾"][Math.min(2, Math.floor(percent / 33))]} ${percent}%`, off: false };
}

// power-profiles-daemon names, in click order, with their glyphs.
export const PROFILES = [
  { name: "power-saver", icon: "󰌪" },
  { name: "balanced", icon: "󰗶" },
  { name: "performance", icon: "󱐋" },
];

// Profile a click moves to: the next one the machine has, wrapping around. `names` = the available ones, in order.
export function nextProfile(names, current) {
  return names[(names.indexOf(current) + 1) % names.length];
}

// Battery: charge (0..1) and UPower state number (1 Charging, 4 FullyCharged, 5 PendingCharge = plugged in, not
// charging). level: "charging" (charging or plugged), "critical" at 10% or less, "warning" at 25% or less, else "".
export function battery(charge, state) {
  const percent = Math.round(charge * 100);
  if (state === 1) return { text: `󰂄 ${percent}%`, level: "charging" };
  if (state === 4 || state === 5) return { text: `󰚥 ${percent}%`, level: "charging" };
  const icons = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"];
  const level = percent <= 10 ? "critical" : percent <= 25 ? "warning" : "";
  return { text: `${icons[Math.min(10, Math.floor(percent / 9))]} ${percent}%`, level };
}

// Tooltips, shown after the pointer rests on a module (BarTip.qml). Plain text: track, SSID and device names come
// from other programs.

// Whole track, not cut, with the player's name when it has one.
export function mediaTip(player) {
  if (!player || !player.trackTitle) return "";
  const track = player.trackArtist ? `${player.trackArtist} - ${player.trackTitle}` : player.trackTitle;
  return player.identity ? `${player.identity}: ${track}` : track;
}

// Connection, Wi-Fi name and signal, IPv4 address once read ("" = not read yet or none).
export function networkTip({ wifiEnabled, wired, wifi, ssid, strength, ip }) {
  const address = ip ? `, ${ip}` : "";
  if (wired) return `Wired${address}`;
  if (wifi) return `Wi-Fi ${ssid} (${Math.round(strength * 100)}%)${address}`;
  if (!wifiEnabled) return "Wi-Fi off";
  return "Disconnected";
}

// First IPv4 address in `ip -4 -o addr show dev X` output, without the prefix length. "" when there is none.
export function ipv4(output) {
  const match = /\binet (\d+\.\d+\.\d+\.\d+)/.exec(output);
  return match ? match[1] : "";
}

// `names` = connected devices.
export function bluetoothTip({ enabled, names }) {
  if (!enabled) return "Bluetooth off";
  if (names.length === 0) return "Bluetooth on, nothing connected";
  return `Connected: ${names.join(", ")}`;
}

// Default output's name with its volume (0..1).
export function volumeTip(level, muted, output) {
  return `${output}: ${muted ? "muted" : `${Math.round(level * 100)}%`}`;
}
