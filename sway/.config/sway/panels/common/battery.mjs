// Battery status line shared by the power panel (../power) and the bar's battery tooltip (../bar). `state` = UPower's
// device state number (D-Bus and Quickshell's UPowerDeviceState): 1 Charging, 2 Discharging, 3 Empty, 4 FullyCharged,
// 5 PendingCharge (plugged in, not charging), 6 PendingDischarge.

// "2 h 05 min", "45 min", "under 1 min"; "" when UPower has no estimate (0).
export function duration(seconds) {
  if (!(seconds > 0)) return "";
  const minutes = Math.floor(seconds / 60);
  if (minutes < 1) return "under 1 min";
  const h = Math.floor(minutes / 60);
  const m = minutes % 60;
  return h > 0 ? `${h} h ${String(m).padStart(2, "0")} min` : `${m} min`;
}

// The line under the percentage.
export function status(state, timeToEmpty, timeToFull) {
  switch (state) {
    case 1: {
      const t = duration(timeToFull);
      return t ? `Charging, full in ${t}` : "Charging";
    }
    case 2:
    case 3:
    case 6: {
      const t = duration(timeToEmpty);
      return t ? `On battery, ${t} left` : "On battery";
    }
    case 4:
      return "Fully charged";
    case 5:
      return "Plugged in, not charging";
    default:
      return "";
  }
}
