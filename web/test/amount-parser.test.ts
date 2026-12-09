import { test } from "node:test";
import assert from "node:assert/strict";
import { parseCents, validateTransaction } from "../lib/core/amount-parser";

test("parses US-style amounts", () => {
  assert.equal(parseCents("1,234.56"), 123456);
  assert.equal(parseCents("0.99"), 99);
  assert.equal(parseCents("12"), 1200);
});

test("parses European-style amounts", () => {
  assert.equal(parseCents("1.234,56", "de-DE"), 123456);
  assert.equal(parseCents("12,99", "pl-PL"), 1299);
});

test("rejects invalid amounts", () => {
  assert.equal(parseCents(""), null);
  assert.equal(parseCents("abc"), null);
});

test("validates transaction input", () => {
  const base = {
    amountText: "10.00",
    description: "Coffee",
    hasCategory: true,
    date: "2026-01-01",
  };
  assert.equal(validateTransaction(base), null);
  assert.notEqual(validateTransaction({ ...base, amountText: "" }), null);
  assert.notEqual(validateTransaction({ ...base, amountText: "0" }), null);
  assert.notEqual(validateTransaction({ ...base, description: "  " }), null);
  assert.notEqual(validateTransaction({ ...base, hasCategory: false }), null);
  assert.notEqual(validateTransaction({ ...base, date: null }), null);
});