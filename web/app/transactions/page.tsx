import { getStore } from "@/lib/server/db";
import { TransactionSort, TransactionType } from "@/lib/domain/models";
import { TransactionsClient } from "@/components/TransactionsClient";

export const dynamic = "force-dynamic";

interface PageProps {
  searchParams: Promise<{
    q?: string;
    type?: string;
    category?: string;
    sort?: string;
  }>;
}

export default async function TransactionsPage({ searchParams }: PageProps) {
  const params = await searchParams;
  const store = getStore();
  const data = store.snapshot;

  const query = (params.q ?? "").trim().toLowerCase();
  const type =
    params.type === "INCOME" || params.type === "EXPENSE"
      ? (params.type as TransactionType)
      : null;
  const categoryId = params.category ?? "all";
  const sort =
    params.sort === "amount-desc" || params.sort === "amount-asc"
      ? (params.sort as TransactionSort)
      : ((params.sort as TransactionSort) ?? "date-desc");

  let transactions = [...data.transactions];
  if (query) {
    transactions = transactions.filter((t) => {
      const category = store.categoryById(t.categoryId)?.name.toLowerCase() ?? "";
      return (
        t.description.toLowerCase().includes(query) ||
        (t.notes?.toLowerCase().includes(query) ?? false) ||
        category.includes(query)
      );
    });
  }
  if (type) transactions = transactions.filter((t) => t.type === type);
  if (categoryId !== "all") {
    transactions = transactions.filter((t) => t.categoryId === categoryId);
  }
  transactions.sort((a, b) => {
    switch (sort) {
      case "date-asc":
        return a.date.localeCompare(b.date);
      case "amount-desc":
        return b.amountCents - a.amountCents;
      case "amount-asc":
        return a.amountCents - b.amountCents;
      default:
        return b.date.localeCompare(a.date);
    }
  });

  return (
    <main className="container">
      <div>
        <h1 className="page-title">Transactions</h1>
        <p className="page-subtitle">
          {transactions.length} of {data.transactions.length} shown
        </p>
      </div>
      <TransactionsClient
        transactions={transactions}
        categories={data.categories}
        query={params.q ?? ""}
        type={type}
        categoryId={categoryId}
        sort={sort}
        currencyCode={data.settings.currencyCode}
      />
    </main>
  );
}