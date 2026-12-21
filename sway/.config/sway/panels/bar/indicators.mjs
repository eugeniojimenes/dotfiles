// Toggle icons left of the clock, in bar order: glyph, tooltip (what a click does, not the state), what a click runs.
// Spec: docs/specs/bar.md.
// offTip null = no off icon: HDR shows only while on, only the desktop can turn it on.
export const INDICATORS = [
  {
    name: "record",
    icon: "󰑋",
    onTip: "Stop recording",
    offTip: "Record an area",
    onRun: ["record", "stop"],
    offRun: ["record", "area"],
  },
  { name: "idle", icon: "󰅶", onTip: "Allow idle lock and screensaver", offTip: "Stay awake" },
  { name: "nightlight", icon: "󰖔", onTip: "Day light", offTip: "Night light" },
  { name: "dnd", icon: "󰂛", onTip: "Allow notifications", offTip: "Silence notifications" },
  { name: "hdr", icon: "󰵽", onTip: "Turn HDR off", offTip: null },
];

// Names whose state comes from `bin/<name> status`; dnd comes from the daemon's modes file instead.
export const SCRIPTED = ["record", "idle", "nightlight", "hdr"];

// Script and args a click runs, under bin/: the off icon's action while off, the on icon's while on.
export function run(ind, on) {
  return (on ? ind.onRun : ind.offRun) ?? [ind.name, "toggle"];
}

// `<script> status` output: on = JSON whose text is not empty. Anything else (script down, no JSON) = off.
export function isOn(status) {
  try {
    return (JSON.parse(status).text ?? "") !== "";
  } catch (e) {
    return false;
  }
}

// Daemon's mode list ("dnd recording screenshare", space separated): dnd on even while recording or sharing hides the bell's.
export function dndOn(modes) {
  return String(modes ?? "")
    .trim()
    .split(/\s+/)
    .includes("dnd");
}
