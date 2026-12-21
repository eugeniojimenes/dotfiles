import QtQuick
import QtTest
import "../../../../../../../sway/.config/sway/panels/bar/indicators.mjs" as Ind

// indicators.mjs with plain values. Run one function at a time by indicators.bats.
TestCase {
  name: "indicators"

  function byName(name) { return Ind.INDICATORS.find(i => i.name === name) }

  function test_order() {
    compare(Ind.INDICATORS.map(i => i.name), ["record", "idle", "nightlight", "dnd", "hdr"])
    compare(Ind.INDICATORS.filter(i => i.offTip === null).map(i => i.name), ["hdr"])
    compare(Ind.SCRIPTED, ["record", "idle", "nightlight", "hdr"])
  }

  function test_run() {
    compare(Ind.run(byName("record"), true), ["record", "stop"])
    compare(Ind.run(byName("record"), false), ["record", "area"])
    compare(Ind.run(byName("idle"), true), ["idle", "toggle"])
    compare(Ind.run(byName("nightlight"), false), ["nightlight", "toggle"])
    compare(Ind.run(byName("dnd"), false), ["dnd", "toggle"])
    compare(Ind.run(byName("hdr"), true), ["hdr", "toggle"])
  }

  function test_isOn() {
    compare(Ind.isOn('{"text": "󰅶", "tooltip": "Staying awake", "class": "awake"}\n'), true)
    compare(Ind.isOn('{"text": ""}\n'), false)
    compare(Ind.isOn('{"tooltip": "no text"}'), false)
    compare(Ind.isOn("hdr: no output\n"), false)
    compare(Ind.isOn(""), false)
  }

  function test_dndOn() {
    compare(Ind.dndOn("dnd"), true)
    compare(Ind.dndOn("recording dnd screenshare\n"), true)
    compare(Ind.dndOn("recording screenshare"), false)
    compare(Ind.dndOn(""), false)
    compare(Ind.dndOn(undefined), false)
  }
}
