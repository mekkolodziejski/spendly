import { getStore } from "@/lib/server/db";
import { CategoriesClient } from "@/components/CategoriesClient";

export const dynamic = "force-dynamic";

export default function CategoriesPage() {
  const store = getStore();
  const data = store.snapshot;
  const usage = new Map<string, number>();
  for (const t of data.transactions) {
    if (t.categoryId) {
      usage.set(t.categoryId, (usage.get(t.categoryId) ?? 0) + 1);
    }
  }

  return (
    <main className="container">
      <div>
        <h1 className="page-title">Categories</h1>
        <p className="page-subtitle">
          System categories are protected; custom categories can be edited or
          deleted when unused.
        </p>
      </div>
      <CategoriesClient
        categories={data.categories}
        usage={Object.fromEntries(usage)}
      />
    </main>
  );
}