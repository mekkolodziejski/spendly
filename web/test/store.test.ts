import { test } from "node:test";
import assert from "node:assert/strict";
import { SpendlyStore, Appearance } from "../lib/data/store";
import { MemoryStorePersistence } from "../lib/data/persistence";
import { TransactionType } from "../lib/domain/models";
import { CSVExporter } from "../lib/data/import-export";

function makeStore(): SpendlyStore {
  return new SpendlyStore(new MemoryStorePersistence());
}

test("seeds sample data on first launch", () => {
  const store = makeStore();
  assert.ok(store.snapshot.categories.length > 0);
  assert.ok(store.snapshot.transactions.length > 0);
  assert.ok(store.snapshot.budgets.length > 0);
});

test("seeding persists and does not repeat", () => {
  const persistence = new MemoryStorePersistence();
  const first = new SpendlyStore(persistence);
  const count = first.snapshot.transactions.length;
  const second = new SpendlyStore(persistence);
  assert.equal(second.snapshot.transactions.length, count);
});

test("transaction CRUD", () => {
  const store = makeStore();
  const category = store.snapshot.categories[0];
  const transaction = {
    id: "t1",
    amountCents: 4200,
    type: TransactionType.EXPENSE,
    currencyCode: "USD",
    description: "Test",
    date: "2026-06-01",
    notes: null,
    categoryId: category.id,
    createdAt: "2026-06-01",
  };
  store.addTransaction(transaction);
  assert.ok(store.snapshot.transactions.some((t) => t.id === "t1"));

  store.updateTransaction({ ...transaction, description: "Updated" });
  assert.equal(
    store.snapshot.transactions.find((t) => t.id === "t1")?.description,
    "Updated",
  );

  store.deleteTransaction("t1");
  assert.ok(!store.snapshot.transactions.some((t) => t.id === "t1"));
});

test("system categories cannot be deleted", () => {
  const store = makeStore();
  const system = store.snapshot.categories.find((c) => c.isSystem)!;
  assert.equal(store.deleteCategory(system.id), "SYSTEM_PROTECTED");
});

test("in-use categories cannot be deleted", () => {
  const store = makeStore();
  store.addCategory({
    id: "custom1",
    name: "Custom",
    iconName: "circle",
    colorHex: "#123456",
    type: TransactionType.EXPENSE,
    isSystem: false,
  });
  const category = store.categoryById("custom1")!;
  const used = store.snapshot.transactions[0];
  store.updateTransaction({ ...used, categoryId: "custom1" });
  assert.equal(store.deleteCategory("custom1"), "IN_USE");

  // Free it and delete succeeds.
  store.updateTransaction({ ...used, categoryId: null });
  assert.equal(store.deleteCategory("custom1"), "DELETED");
  assert.equal(store.categoryById("custom1"), null);
});

test("settings persist", () => {
  const persistence = new MemoryStorePersistence();
  const store = new SpendlyStore(persistence);
  store.setCurrencyCode("EUR");
  store.setAppearance(Appearance.DARK);
  store.setMonthStartDay(15);

  const reloaded = new SpendlyStore(persistence);
  assert.equal(reloaded.snapshot.settings.currencyCode, "EUR");
  assert.equal(reloaded.snapshot.settings.appearance, Appearance.DARK);
  assert.equal(reloaded.snapshot.settings.monthStartDay, 15);
});

test("month start day is clamped to 1..28", () => {
  const store = makeStore();
  store.setMonthStartDay(0);
  assert.equal(store.snapshot.settings.monthStartDay, 1);
  store.setMonthStartDay(99);
  assert.equal(store.snapshot.settings.monthStartDay, 28);
});

test("reset demo data removes custom entries", () => {
  const store = makeStore();
  store.addCategory({
    id: "custom1",
    name: "Custom",
    iconName: "circle",
    colorHex: "#123456",
    type: TransactionType.EXPENSE,
    isSystem: false,
  });
  store.resetDemoData();
  assert.ok(!store.snapshot.categories.some((c) => c.id === "custom1"));
  assert.ok(store.snapshot.transactions.length > 0);
});

test("CSV escaping follows RFC 4180", () => {
  assert.equal(CSVExporter.escape("plain"), "plain");
  assert.equal(CSVExporter.escape("a,b"), '"a,b"');
  assert.equal(CSVExporter.escape('say "hi"'), '"say ""hi"""');
  assert.equal(CSVExporter.escape("line\nbreak"), '"line\nbreak"');
});