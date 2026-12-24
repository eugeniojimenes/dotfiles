import QtQuick
import QtTest
import "../../../../../../../sway/.config/sway/panels/calendar/calendar.mjs" as Cal

// calendar.mjs on fixed dates. Run one function at a time by calendar.bats (TZ set there).
TestCase {
  name: "calendar"

  function ymd(d) { return [d.getFullYear(), d.getMonth() + 1, d.getDate()] }

  function test_step_across_year_edges() {
    compare(Cal.step(2026, 11, 1), { year: 2027, month: 0 })
    compare(Cal.step(2026, 0, -1), { year: 2025, month: 11 })
    compare(Cal.step(2026, 5, 12), { year: 2027, month: 5 })
    compare(Cal.step(2026, 5, -12), { year: 2025, month: 5 })
    compare(Cal.step(2026, 1, -25), { year: 2024, month: 0 })
  }

  function test_grid_starts_on_sunday() {
    var c = Cal.cells(2026, 11)   // December 2026, the 1st is a Tuesday
    compare(c.length, 42)
    compare(ymd(c[0]), [2026, 11, 29])
    compare(c[0].getDay(), 0)
    compare(ymd(c[2]), [2026, 12, 1])
    var j = Cal.cells(2026, 10)   // November 2026, the 1st is a Sunday: no days from October
    compare(ymd(j[0]), [2026, 11, 1])
  }

  // TZ with DST from calendar.bats: 8 March 2026 has 23 hours. Every cell still one day after the previous, at noon.
  function test_grid_across_dst_change() {
    var c = Cal.cells(2026, 2)
    for (var i = 1; i < c.length; i++) {
      compare(c[i].getHours(), 12)
      var prev = new Date(c[i - 1].getFullYear(), c[i - 1].getMonth(), c[i - 1].getDate() + 1, 12)
      compare(ymd(c[i]), ymd(prev))
    }
    verify(c[13].getTimezoneOffset() !== c[0].getTimezoneOffset(), "TZ without DST: test proves nothing")
  }

  function test_same_day_ignores_time() {
    verify(Cal.sameDay(new Date(2026, 10, 16, 0, 1), new Date(2026, 10, 16, 23, 59)))
    verify(!Cal.sameDay(new Date(2026, 10, 16, 23, 59), new Date(2026, 10, 17, 0, 1)))
  }

  function test_year_progress() {
    compare(Cal.yearDone(new Date(2026, 0, 1)), 0)
    fuzzyCompare(Cal.yearDone(new Date(2026, 6, 2, 12)), 0.5, 0.001)
  }
}
