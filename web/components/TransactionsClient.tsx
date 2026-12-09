"use client";

import { useMemo, useState, useTransition } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { Category, Transaction } from "@/lib/data/models";
import { TransactionType, TransactionSort, isCredit } from "@/lib/domain/models";
import { saveTransactionAction } from "@/app/actions";
import { CategoryBadge } from "@/components/CategoryBadge";
import { formatterFor } from "@/components/ui";

/** Dialog for creating or editing a transaction. */
export function TransactionEditor({
  transaction,
  categories,
  currencyCode,
  onClose,
}: {
  transaction: Transaction | null;
  categories: Category[];
  currencyCode: string;
  onClose: () => void;
}) {
  const router = useRouter();
  const [pending, startTransition] = useTransition();
  const [error, setError] = useState<string | null>(null);
  const [type, setType] = useState<TransactionType>(
    transaction?.type ?? TransactionType.EXPENSE,
  );
  const [amountText, setAmountText] = useState(
    transaction ? (transaction.amountCents / 100).toFixed(2) : "",
  );
  const [description, setDescription] = useState(transaction?.description ?? "");
  const [notes, setNotes] = useState(transaction?.notes ?? "");
  const [categoryId, setCategoryId] = useState<string | null>(
    transaction?.categoryId ?? null,
  );
  const [date, setDate] = useState(
    transaction?.date ?? new Date().toISOString().slice(0, 10),
  );

  const visibleCategories = useMemo(
    () => categories.filter((c) => c.type === type),
    [categories, type],
  );

  function submit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    startTransition(async () => {
      const result = await saveTransactionAction({
        id: transaction?.id ?? null,
        type,
        amountText,
        description,
        notes,
        categoryId,
        date,
      });
      if (result.ok) {
        onClose();
        router.refresh();
      } else {
        setError(result.error);
      }
    });
  }

  return (
    <div className="dialog-backdrop" onClick={onClose}>
      <form className="dialog" onClick={(e) => e.stopPropagation()} onSubmit={submit}>
        <h2>{transaction ? "Edit transaction" : "New transaction"}</h2>

        <div className="segmented">
          <button
            type="button"
            className={type === TransactionType.EXPENSE ? "active" : ""}
            onClick={() => {
              setType(TransactionType.EXPENSE);
              setCategoryId(null);
            }}
          >
            Expense
          </button>
          <button
            type="button"
            className={type === TransactionType.INCOME ? "active" : ""}
            onClick={() => {
              setType(TransactionType.INCOME);
              setCategoryId(null);
            }}
          >
            Income
          </button>
        </div>

        <div className="field">
          <label htmlFor="amount">Amount ({currencyCode})</label>
          <input
            id="amount"
            className="input"
            inputMode="decimal"
            placeholder="0.00"
            value={amountText}
            onChange={(e) => setAmountText(e.target.value)}
            autoFocus
          />
        </div>

        <div className="field">
          <label htmlFor="description">Description</label>
          <input
            id="description"
            className="input"
            value={description}
            onChange={(e) => setDescription(e.target.value)}
          />
        </div>

        <div className="field">
          <label>Category</label>
          <div className="chips">
            {visibleCategories.map((category) => (
              <button
                key={category.id}
                type="button"
                className={`chip${categoryId === category.id ? " active" : ""}`}
                onClick={() =>
                  setCategoryId(categoryId === category.id ? null : category.id)
                }
              >
                {category.name}
              </button>
            ))}
          </div>
        </div>

        <div className="field">
          <label htmlFor="date">Date</label>
          <input
            id="date"
            className="input"
            type="date"
            value={date}
            onChange={(e) => setDate(e.target.value)}
          />
        </div>

        <div className="field">
          <label htmlFor="notes">Notes (optional)</label>
          <textarea
            id="notes"
            className="input"
            rows={2}
            value={notes}
            onChange={(e) => setNotes(e.target.value)}
          />
        </div>

        {error && <p className="error-text">{error}</p>}

        <div className="dialog-actions">
          <button type="button" className="btn" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn-primary" disabled={pending}>
            {pending ? "Saving…" : "Save"}
          </button>
        </div>
      </form>
    </div>
  );
}

/** Transactions list with search, filter, sort and the add FAB. */
export function TransactionsClient({
  transactions,
  categories,
  query,
  type,
  categoryId,
  sort,
  currencyCode,
}: {
  transactions: Transaction[];
  categories: Category[];
  query: string;
  type: TransactionType | null;
  categoryId: string;
  sort: TransactionSort;
  currencyCode: string;
}) {
  const router = useRouter();
  const searchParams = useSearchParams();
  const [editing, setEditing] = useState<Transaction | null>(null);
  const [adding, setAdding] = useState(false);

  function updateParam(key: string, value: string | null) {
    const params = new URLSearchParams(searchParams.toString());
    if (value === null || value === "" || value === "all") params.delete(key);
    else params.set(key, value);
    const qs = params.toString();
    router.push(qs ? `/transactions?${qs}` : "/transactions");
  }

  const categoryById = new Map(categories.map((c) => [c.id, c]));
  const fmt = formatterFor(currencyCode);

  return (
    <>
      <div className="card toolbar">
        <input
          className="input"
          placeholder="Search description, category or notes…"
          defaultValue={query}
          onChange={(e) => updateParam("q", e.target.value)}
        />
        <div className="segmented">
          <button
            className={type === null ? "active" : ""}
            onClick={() => updateParam("type", null)}
          >
            All
          </button>
          <button
            className={type === TransactionType.INCOME ? "active" : ""}
            onClick={() => updateParam("type", TransactionType.INCOME)}
          >
            Income
          </button>
          <button
            className={type === TransactionType.EXPENSE ? "active" : ""}
            onClick={() => updateParam("type", TransactionType.EXPENSE)}
          >
            Expenses
          </button>
        </div>
        <select
          className="input"
          style={{ flex: "0 0 auto", minWidth: 160 }}
          value={categoryId}
          onChange={(e) => updateParam("category", e.target.value)}
        >
          <option value="all">All categories</option>
          {categories.map((c) => (
            <option key={c.id} value={c.id}>
              {c.name}
            </option>
          ))}
        </select>
        <select
          className="input"
          style={{ flex: "0 0 auto", minWidth: 150 }}
          value={sort}
          onChange={(e) => updateParam("sort", e.target.value)}
        >
          <option value="date-desc">Newest first</option>
          <option value="date-asc">Oldest first</option>
          <option value="amount-desc">Largest amount</option>
          <option value="amount-asc">Smallest amount</option>
        </select>
      </div>

      <div className="card">
        <div className="row-list">
          {transactions.length === 0 && (
            <p className="empty">No transactions match your filters.</p>
          )}
          {transactions.map((t) => {
            const category = t.categoryId
              ? categoryById.get(t.categoryId) ?? null
              : null;
            return (
              <button
                key={t.id}
                className="row-item clickable"
                style={{
                  background: "none",
                  border: "none",
                  borderBottom: "1px solid var(--border)",
                  width: "100%",
                  textAlign: "left",
                }}
                onClick={() => setEditing(t)}
              >
                {category && <CategoryBadge category={category} />}
                <span className="row-main">
                  <span className="row-title">{t.description}</span>
                  <br />
                  <span className="row-sub">
                    {category?.name ?? "Uncategorized"} · {t.date}
                  </span>
                </span>
                <span
                  className={`row-amount ${isCredit(t.type) ? "text-income" : "text-expense"}`}
                >
                  {isCredit(t.type) ? "+" : "−"}
                  {fmt.format(t.amountCents)}
                </span>
              </button>
            );
          })}
        </div>
      </div>

      <button className="fab" aria-label="Add transaction" onClick={() => setAdding(true)}>
        +
      </button>

      {adding && (
        <TransactionEditor
          transaction={null}
          categories={categories}
          currencyCode={currencyCode}
          onClose={() => setAdding(false)}
        />
      )}
      {editing && (
        <TransactionEditor
          transaction={editing}
          categories={categories}
          currencyCode={currencyCode}
          onClose={() => setEditing(null)}
        />
      )}
    </>
  );
}