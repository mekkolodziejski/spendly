import { test } from "node:test";
import assert from "node:assert/strict";
import { SpendlyStore } from "../lib/data/store";
import { MemoryStorePersistence } from "../lib/data/persistence";
import { IMPORT_EXPORT, CSVExporter, parseBackup } from "../lib/data/import-export";
import { TransactionType } from "../lib/domain/models";

test("export produces a spendly.backup document", () => {
  const store = new SpendlyStore(new MemoryStorePersistence());
  const backup = store.exportBackup();
  assert.equal(backup.format, "spendly.backup");
  assert.ok(Array.isArray(backup.transactions));
  assert.ok(Array.isArray(backup.categories));
  assert.ok(Array.isArray(backup.budgets));
});

test("round-trips through export and import", () => {
  const store = new SpendlyStore(new MemoryStorePersistence());
  const backup = store.exportBackup();
  const text = JSON.stringify(backup);

  const fresh = new SpendlyStore(new MemoryStorePersistence());
  // Wipe everything, then import.
  for (const t of [...fresh.snapshot.transactions]) fresh.deleteTransaction(t.id);
  const parsed = parseBackup(text);
  assert.notEqual(parsed, null);
  const summary = fresh.importBackup(parsed!);
  assert.equal(fresh.snapshot.transactions.length, parsed!.transactions.length);
  assert.ok(summary.transactions > 0);
});

test("import skips duplicate ids", () => {
  const store = new SpendlyStore(new MemoryStorePersistence());
  const backup = store.exportBackup();
  const parsed = parseBackup(JSON.stringify(backup))!;
  const summary = store.importBackup(parsed);
  assert.equal(summary.transactions, 0);
  assert.equal(summary.categories, 0);
  assert.equal(summary.budgets, 0);
});

test("rejects non-backup documents", () => {
  assert.equal(parseBackup(JSON.stringify({ hello: "world" })), null);
  assert.equal(parseBackup("not json"), null);
  assert.equal(
    parseBackup(JSON.stringify({ format: "spendly.backup", version: 99 })),
    null,
  );
});

test("invalid entries produce warnings, valid ones import", () => {
  const document = {
    format: "spendly.backup",
    version: 1,
    transactions: [
      {
        id: "ok",
        amount: "5.00",
        type: "EXPENSE",
        currencyCode: "USD",
        description: "Fine",
        date: "2026-01-01",
      },
      { id: "bad", amount: "not-a-number" },
    ],
  };
  const parsed = IMPORT_EXPORT.parse(document);
  assert.notEqual(parsed, null);
  assert.equal(parsed!.transactions.length, 1);
  assert.ok(parsed!.warnings.length > 0);
});

test("null categoryID decodes as overall budget", () => {
  const parsed = IMPORT_EXPORT.parse({
    format: "spendly.backup",
    version: 1,
    budgets: [{ id: "b1", monthlyLimit: "10.00", categoryID: null }],
  });
  assert.notEqual(parsed, null);
  assert.equal(parsed!.budgets.length, 1);
  assert.equal(parsed!.budgets[0].categoryId, null);
});

test("CSV export includes header and rows", () => {
  const store = new SpendlyStore(new MemoryStorePersistence());
  const csv: string = CSVExporter.export(
    store.snapshot.transactions,
    store.snapshot.categories,
  );
  const lines = csv.split("\n");
  assert.equal(lines[0], "Date,Type,Amount,Currency,Description,Category,Notes");
  assert.ok(lines.length > 1);
});