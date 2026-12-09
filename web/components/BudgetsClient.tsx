"use client";

import { useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { Category } from "@/lib/data/models";
import {
  deleteBudgetAction,
  saveBudgetAction,
} from "@/app/actions";

/**
 * Edit/delete controls for one budget, plus the "new budget" form when
 * `budgetId` is null.
 */
export function BudgetsClient({
  budgetId,
  limitCents,
  categoryId,
  categories = [],
}: {
  budgetId: string | null;
  limitCents: number | null;
  categoryId: string | null;
  categories?: Category[];
}) {
  const router = useRouter();
  const [pending, startTransition] = useTransition();
  const [editing, setEditing] = useState(false);
  const [adding, setAdding] = useState(budgetId === null);
  const [limitText, setLimitText] = useState(
    limitCents !== null ? (limitCents / 100).toFixed(2) : "",
  );
  const [targetCategoryId, setTargetCategoryId] = useState<string | null>(
    categoryId ??
      categories.find((c) => c.type === "EXPENSE")?.id ??
      null,
  );
  const [error, setError] = useState<string | null>(null);

  function submit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    startTransition(async () => {
      const result = await saveBudgetAction({
        id: budgetId,
        limitText,
        categoryId: budgetId === null ? targetCategoryId : categoryId,
      });
      if (result.ok) {
        setEditing(false);
        setAdding(false);
        router.refresh();
      } else {
        setError(result.error);
      }
    });
  }

  function remove() {
    if (budgetId === null) return;
    if (!confirm("Delete this budget?")) return;
    startTransition(async () => {
      await deleteBudgetAction(budgetId);
      router.refresh();
    });
  }

  if (budgetId === null) {
    if (!adding) {
      return (
        <button className="btn btn-primary" onClick={() => setAdding(true)}>
          + {categories.length > 0 ? "New category budget" : "Set overall budget"}
        </button>
      );
    }
    return (
      <form className="card" onSubmit={submit} style={{ display: "flex", gap: 10, alignItems: "flex-end", flexWrap: "wrap" }}>
        {categories.length > 0 && (
          <div className="field" style={{ flex: 1, minWidth: 180 }}>
            <label htmlFor="budget-category">Category</label>
            <select
              id="budget-category"
              className="input"
              value={targetCategoryId ?? ""}
              onChange={(e) =>
                setTargetCategoryId(e.target.value.length > 0 ? e.target.value : null)
              }
            >
              <option value="">Overall (all spending)</option>
              {categories.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.name}
                </option>
              ))}
            </select>
          </div>
        )}
        <div className="field" style={{ flex: 1, minWidth: 140 }}>
          <label htmlFor="budget-limit">Monthly limit</label>
          <input
            id="budget-limit"
            className="input"
            inputMode="decimal"
            value={limitText}
            onChange={(e) => setLimitText(e.target.value)}
            autoFocus
          />
        </div>
        {error && <p className="error-text">{error}</p>}
        <button type="submit" className="btn btn-primary" disabled={pending}>
          {pending ? "Saving…" : "Save"}
        </button>
        <button
          type="button"
          className="btn"
          onClick={() => {
            setAdding(false);
            setError(null);
          }}
        >
          Cancel
        </button>
      </form>
    );
  }

  if (editing) {
    return (
      <form onSubmit={submit} style={{ display: "flex", gap: 8, alignItems: "center" }}>
        <input
          className="input"
          style={{ width: 120 }}
          inputMode="decimal"
          value={limitText}
          onChange={(e) => setLimitText(e.target.value)}
          autoFocus
        />
        <button type="submit" className="btn btn-primary" disabled={pending}>
          Save
        </button>
        <button
          type="button"
          className="btn"
          onClick={() => {
            setEditing(false);
            setLimitText((limitCents !== null ? limitCents / 100 : 0).toFixed(2));
            setError(null);
          }}
        >
          Cancel
        </button>
        {error && <p className="error-text">{error}</p>}
      </form>
    );
  }

  return (
    <div style={{ display: "flex", gap: 8 }}>
      <button className="btn" onClick={() => setEditing(true)}>
        Edit
      </button>
      <button className="btn btn-danger" onClick={remove} disabled={pending}>
        Delete
      </button>
    </div>
  );
}