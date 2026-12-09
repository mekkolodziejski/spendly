import Link from "next/link";
import { notFound } from "next/navigation";
import { getStore } from "@/lib/server/db";
import { isCredit } from "@/lib/domain/models";
import { CategoryBadge } from "@/components/CategoryBadge";
import { formatterFor } from "@/components/ui";
import { TransactionDetailsClient } from "@/components/TransactionDetailsClient";

export const dynamic = "force-dynamic";

export default async function TransactionDetailsPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const store = getStore();
  const data = store.snapshot;
  const transaction = data.transactions.find((t) => t.id === id);
  if (!transaction) notFound();

  const category = store.categoryById(transaction.categoryId);
  const fmt = formatterFor(data.settings.currencyCode);
  const credit = isCredit(transaction.type);

  return (
    <main className="container">
      <Link href="/transactions" className="btn btn-ghost" style={{ alignSelf: "flex-start" }}>
        ← Transactions
      </Link>

      <div className="card" style={{ display: "flex", flexDirection: "column", gap: 16 }}>
        <div style={{ display: "flex", alignItems: "center", gap: 14 }}>
          {category && <CategoryBadge category={category} />}
          <div>
            <h1 className="page-title" style={{ fontSize: 22 }}>
              {transaction.description}
            </h1>
            <p className="page-subtitle">
              {credit ? "Income" : "Expense"} · {category?.name ?? "Uncategorized"}
            </p>
          </div>
        </div>

        <p
          className={`stat-value ${credit ? "text-income" : "text-expense"}`}
          style={{ fontSize: 36 }}
        >
          {credit ? "+" : "−"}
          {fmt.format(transaction.amountCents)}
        </p>

        <dl className="detail-grid">
          <dt>Date</dt>
          <dd>{transaction.date}</dd>
          <dt>Currency</dt>
          <dd>{transaction.currencyCode}</dd>
          <dt>Category</dt>
          <dd>{category?.name ?? "Uncategorized"}</dd>
          {transaction.notes && (
            <>
              <dt>Notes</dt>
              <dd style={{ textAlign: "left", fontWeight: 400 }}>{transaction.notes}</dd>
            </>
          )}
          <dt>Created</dt>
          <dd>{transaction.createdAt}</dd>
        </dl>

        <TransactionDetailsClient
          transaction={transaction}
          categories={data.categories}
          currencyCode={data.settings.currencyCode}
        />
      </div>
    </main>
  );
}