import { test } from "node:test";
import assert from "node:assert/strict";
import {
  centsFromDecimalString,
  decimalStringFromCents,
} from "../lib/core/money";

test("parses plain decimal strings", () => {
  assert.equal(centsFromDecimalString("12.34"), 1234);
  assert.equal(centsFromDecimalString("0.01"), 1);
  assert.equal(centsFromDecimalString("100"), 10000);
  assert.equal(centsFromDecimalString("-5.50"), -550);
});

test("rounds half-up beyond two decimals", () => {
  assert.equal(centsFromDecimalString("1.005"), 101);
  assert.equal(centsFromDecimalString("1.004"), 100);
  assert.equal(centsFromDecimalString("1.999"), 200);
});

test("rejects malformed input", () => {
  assert.equal(centsFromDecimalString(""), null);
  assert.equal(centsFromDecimalString("abc"), null);
  assert.equal(centsFromDecimalString("1.2.3"), null);
  assert.equal(centsFromDecimalString("--1"), null);
});

test("formats cents back to decimal strings", () => {
  assert.equal(decimalStringFromCents(1234), "12.34");
  assert.equal(decimalStringFromCents(5), "0.05");
  assert.equal(decimalStringFromCents(0), "0.00");
  assert.equal(decimalStringFromCents(-1234), "-12.34");
});

test("round-trips", () => {
  for (const text of ["0.00", "0.01", "9.99", "1234.56", "-42.10"]) {
    const cents = centsFromDecimalString(text);
    assert.notEqual(cents, null);
    assert.equal(decimalStringFromCents(cents as number), text);
  }
});