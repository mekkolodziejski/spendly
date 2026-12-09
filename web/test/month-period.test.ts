import { test } from "node:test";
import assert from "node:assert/strict";
import {
  MonthPeriod,
  parseISODate,
  toISODate,
  utcDate,
} from "../lib/core/month-period";

test("calendar month contains expected dates", () => {
  const period = new MonthPeriod(parseISODate("2026-06-15")!);
  assert.equal(toISODate(period.startDate), "2026-06-01");
  assert.equal(toISODate(period.endDate), "2026-07-01");
  assert.ok(period.contains(parseISODate("2026-06-01")!));
  assert.ok(period.contains(parseISODate("2026-06-30")!));
  assert.ok(!period.contains(parseISODate("2026-07-01")!));
  assert.ok(!period.contains(parseISODate("2026-05-31")!));
});

test("configurable start day shifts the window", () => {
  const period = new MonthPeriod(parseISODate("2026-12-10")!, 25);
  assert.equal(toISODate(period.startDate), "2026-11-25");
  assert.equal(toISODate(period.endDate), "2026-12-25");
  assert.ok(period.contains(parseISODate("2026-12-24")!));
  assert.ok(!period.contains(parseISODate("2026-12-25")!));
});

test("start day 25 on the 25th belongs to the new period", () => {
  const period = new MonthPeriod(parseISODate("2026-12-25")!, 25);
  assert.equal(toISODate(period.startDate), "2026-12-25");
});

test("previous walks backwards", () => {
  const period = new MonthPeriod(parseISODate("2026-03-10")!);
  const previous = MonthPeriod.previous(period);
  assert.equal(toISODate(previous.startDate), "2026-02-01");
});

test("series returns consecutive periods oldest first", () => {
  const series = MonthPeriod.series(parseISODate("2026-06-15")!, 3);
  assert.equal(series.length, 3);
  assert.equal(toISODate(series[0].startDate), "2026-04-01");
  assert.equal(toISODate(series[2].startDate), "2026-06-01");
});

test("rejects invalid start days", () => {
  assert.throws(() => new MonthPeriod(new Date(), 0));
  assert.throws(() => new MonthPeriod(new Date(), 29));
});

test("utc date helpers", () => {
  assert.equal(toISODate(utcDate(2026, 0, 1)), "2026-01-01");
  assert.equal(parseISODate("2026-13-01"), null);
  assert.equal(parseISODate("nope"), null);
});