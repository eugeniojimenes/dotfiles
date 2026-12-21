import QtQuick
import QtTest
import "../../../../../../../sway/.config/sway/panels/common/battery.mjs" as Battery

// battery.mjs with fixed values. Run one function at a time by battery.bats.
TestCase {
  name: "battery"

  function test_duration() {
    compare(Battery.duration(0), "")
    compare(Battery.duration(-5), "")
    compare(Battery.duration(30), "under 1 min")
    compare(Battery.duration(45 * 60), "45 min")
    compare(Battery.duration(2 * 3600 + 5 * 60 + 59), "2 h 05 min")
  }

  // UPower states: 1 Charging, 2 Discharging, 4 FullyCharged, 5 PendingCharge, 0 Unknown.
  function test_status() {
    compare(Battery.status(1, 0, 1800), "Charging, full in 30 min")
    compare(Battery.status(1, 0, 0), "Charging")
    compare(Battery.status(2, 7500, 0), "On battery, 2 h 05 min left")
    compare(Battery.status(2, 0, 0), "On battery")
    compare(Battery.status(4, 0, 0), "Fully charged")
    compare(Battery.status(5, 0, 0), "Plugged in, not charging")
    compare(Battery.status(0, 0, 0), "")
  }
}
