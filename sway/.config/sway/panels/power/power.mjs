// Power panel text, kept out of power.qml so tests/unit can check it with fixed values. The status line under the
// percentage: ../common/battery.mjs, shared with the bar.

// Battery glyph (Nerd Font, Material Design) for a 0..1 charge: eleven steps, with a plug while on AC.
export function icon(fraction, plugged) {
  const discharging = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"];
  const onAc = ["󰢟", "󰢜", "󰂆", "󰂇", "󰂈", "󰢝", "󰂉", "󰢞", "󰂊", "󰂋", "󰂅"];
  const step = Math.max(0, Math.min(10, Math.round(fraction * 10)));
  return (plugged ? onAc : discharging)[step];
}

// Line under the charge bar: draw in watts while above zero, battery health when the battery reports it (null when it
// does not): "11.5 W  ·  health 98%". "" when neither.
export function detail(changeRate, health) {
  const parts = [];
  if (changeRate > 0) parts.push(`${changeRate.toFixed(1)} W`);
  if (health !== null) parts.push(`health ${Math.round(health)}%`);
  return parts.join("  ·  ");
}
