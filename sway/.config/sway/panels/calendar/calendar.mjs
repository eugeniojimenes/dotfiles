// Calendar panel date math, kept out of calendar.qml so tests/unit can check it on fixed dates (year edges, DST)
// instead of whatever today is. Months are 0-based, as in JavaScript's Date: 0 = January.

// The month `delta` months away, crossing year edges both ways: step(2026, 11, 1) = { year: 2027, month: 0 }.
export function step(year, month, delta) {
  const total = month + delta;
  return { year: year + Math.floor(total / 12), month: ((total % 12) + 12) % 12 };
}

export function sameDay(a, b) {
  return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
}

// The 42 days the grid shows: 6 weeks from the Sunday on or before the 1st. Each at noon, so a DST change at midnight
// cannot move a day into the next cell.
export function cells(year, month) {
  const daysBeforeFirst = new Date(year, month, 1, 12).getDay(); // Sunday 0 .. Saturday 6
  const days = [];
  for (let i = 0; i < 42; i++) days.push(new Date(year, month, 1 - daysBeforeFirst + i, 12));
  return days;
}

// Share of the year gone by at `now`, from 0 to 1.
export function yearDone(now) {
  const start = new Date(now.getFullYear(), 0, 1);
  const end = new Date(now.getFullYear() + 1, 0, 1);
  return (now - start) / (end - start);
}
