// power-profiles-daemon profiles, in order, shared by the menu (../menu), the power panel (../power) and the bar
// (../bar): `name` as the daemon and powerprofilesctl spell it, glyph, power panel label. The QML side maps `name` to
// Quickshell's PowerProfile enum.
export const PROFILES = [
  { name: "power-saver", icon: "󰌪", label: "Saver" },
  { name: "balanced", icon: "󰗶", label: "Balanced" },
  { name: "performance", icon: "󱐋", label: "Performance" },
];
