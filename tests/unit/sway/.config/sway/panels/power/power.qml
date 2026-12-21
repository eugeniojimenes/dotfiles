import QtQuick
import QtTest
import "../../../../../../../sway/.config/sway/panels/power/power.mjs" as Power

// power.mjs with fixed values. Run one function at a time by power.bats.
TestCase {
  name: "power"

  function test_icon() {
    compare(Power.icon(0, false), "󰂎")
    compare(Power.icon(1, false), "󰁹")
    compare(Power.icon(1, true), "󰂅")
    compare(Power.icon(0.04, false), Power.icon(0, false))
    compare(Power.icon(0.97, true), Power.icon(1, true))
    compare(Power.icon(1.5, false), Power.icon(1, false))
  }

  function test_detail() {
    compare(Power.detail(11.53, 98.4), "11.5 W  ·  health 98%")
    compare(Power.detail(0, 98.4), "health 98%")
    compare(Power.detail(7, null), "7.0 W")
    compare(Power.detail(0, null), "")
  }
}
