"use server";

import { revalidatePath } from "next/cache";
import { getStore } from "@/lib/server/db";
import {
  Appearance,
} from "@/lib/data/store";
import { Category, Transaction } from "@/lib/data/models";
import { TransactionType } from "@/lib/domain/models";
import { parseCents, validateTransaction } from "@/lib/core/amount-parser";
import { parseBackup } from "@/lib/data/import-export";
import { randomUUID } from "node:crypto";

function revalidateAll(): void {
  revalidatePath("/", "layout");
}

export interface TransactionFormInput {
  id: string | null;
  type: TransactionType;
  amountText: string;
  description: string;
  notes: string;
  categoryId: string | null;
  date: string;
}

export type ActionResult = { ok: true } | { ok: false; error: string };

export async function saveTransactionAction(
  input: TransactionFormInput,
): Promise<ActionResult> {
  const store = getStore();
  const error = validateTransaction({
    amountText: input.amountText,
    description: input.description,
    hasCategory: input.categoryId !== null,
    date: input.date,
  });
  if (error !== null) return { ok: false, error };

  const cents = parseCents(input.amountText);
  if (cents === null || cents <= 0) {
    return { ok: false, error: "Amount must be a positive number." };
  }

  const existing =
    input.id !== null
      ? store.snapshot.transactions.find((t) => t.id === input.id)
      : undefined;

  const transaction: Transaction = {
    id: existing?.id ?? randomUUID(),
    amountCents: cents,
    type: input.type,
    currencyCode: store.snapshot.settings.currencyCode,
    description: input.description.trim(),
    date: input.date,
    notes: input.notes.trim().length > 0 ? input.notes.trim() : null,
    categoryId: input.categoryId,
    createdAt: existing?.createdAt ?? input.date,
  };

  if (existing) store.updateTransaction(transaction);
  else store.addTransaction(transaction);

  revalidateAll();
  return { ok: true };
}

export async function deleteTransactionAction(id: string): Promise<ActionResult> {
  getStore().deleteTransaction(id);
  revalidateAll();
  return { ok: true };
}

export interface CategoryFormInput {
  id: string | null;
  name: string;
  iconName: string;
  colorHex: string;
  type: TransactionType;
}

export async function saveCategoryAction(
  input: CategoryFormInput,
): Promise<ActionResult> {
  const store = getStore();
  const name = input.name.trim();
  if (name.length === 0) return { ok: false, error: "Name can't be empty." };

  const existing =
    input.id !== null
      ? store.snapshot.categories.find((c) => c.id === input.id)
      : undefined;

  const category: Category = {
    id: existing?.id ?? randomUUID(),
    name,
    iconName: input.iconName,
    colorHex: input.colorHex,
    type: input.type,
    isSystem: existing?.isSystem ?? false,
  };

  if (existing) store.updateCategory(category);
  else store.addCategory(category);

  revalidateAll();
  return { ok: true };
}

export async function deleteCategoryAction(
  id: string,
): Promise<ActionResult> {
  const result = getStore().deleteCategory(id);
  revalidateAll();
  if (result === "SYSTEM_PROTECTED") {
    return { ok: false, error: "System categories cannot be deleted." };
  }
  if (result === "IN_USE") {
    return {
      ok: false,
      error: "Category is used by transactions and cannot be deleted.",
    };
  }
  return { ok: true };
}

export interface BudgetFormInput {
  id: string | null;
  limitText: string;
  categoryId: string | null;
}

export async function saveBudgetAction(
  input: BudgetFormInput,
): Promise<ActionResult> {
  const store = getStore();
  const cents = parseCents(input.limitText);
  if (cents === null || cents <= 0) {
    return { ok: false, error: "Enter a positive limit." };
  }
  const existing =
    input.id !== null
      ? store.snapshot.budgets.find((b) => b.id === input.id)
      : undefined;
  const budget = {
    id: existing?.id ?? randomUUID(),
    monthlyLimitCents: cents,
    categoryId: input.categoryId,
  };
  if (existing) store.updateBudget(budget);
  else store.addBudget(budget);
  revalidateAll();
  return { ok: true };
}

export async function deleteBudgetAction(id: string): Promise<ActionResult> {
  getStore().deleteBudget(id);
  revalidateAll();
  return { ok: true };
}

export async function setCurrencyAction(code: string): Promise<ActionResult> {
  getStore().setCurrencyCode(code);
  revalidateAll();
  return { ok: true };
}

export async function setAppearanceAction(
  appearance: Appearance,
): Promise<ActionResult> {
  getStore().setAppearance(appearance);
  revalidateAll();
  return { ok: true };
}

export async function setMonthStartDayAction(
  day: number,
): Promise<ActionResult> {
  getStore().setMonthStartDay(day);
  revalidateAll();
  return { ok: true };
}

export async function importBackupAction(
  text: string,
): Promise<{ ok: true; message: string } | { ok: false; error: string }> {
  const store = getStore();
  const parsed = parseBackup(text);
  if (parsed === null) {
    return { ok: false, error: "That file is not a Spendly backup." };
  }
  const summary = store.importBackup(parsed);
  revalidateAll();
  return {
    ok: true,
    message:
      `Imported ${summary.transactions} transactions, ` +
      `${summary.categories} categories and ${summary.budgets} budgets.` +
      (summary.skipped > 0 ? ` (${summary.skipped} skipped.)` : ""),
  };
}

export async function resetDemoDataAction(): Promise<ActionResult> {
  getStore().resetDemoData();
  revalidateAll();
  return { ok: true };
}