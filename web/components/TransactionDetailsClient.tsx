"use client";

import { useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { Category, Transaction } from "@/lib/data/models";
import { deleteTransactionAction } from "@/app/actions";
import { TransactionEditor } from "@/components/TransactionsClient";

export function TransactionDetailsClient({
  transaction,
  categories,
  currencyCode,
}: {
  transaction: Transaction;
  categories: Category[];
  currencyCode: string;
}) {
  const router = useRouter();
  const [pending, startTransition] = useTransition();
  const [editing, setEditing] = useState(false);

  function remove() {
    if (!confirm("Delete this transaction? This cannot be undone.")) return;
    startTransition(async () => {
      await deleteTransactionAction(transaction.id);
      router.push("/transactions");
    });
  }

  return (
    <>
      <div style={{ display: "flex", gap: 10 }}>
        <button className="btn" onClick={() => setEditing(true)}>
          Edit
        </button>
        <button className="btn btn-danger" onClick={remove} disabled={pending}>
          {pending ? "Deleting…" : "Delete"}
        </button>
      </div>
      {editing && (
        <TransactionEditor
          transaction={transaction}
          categories={categories}
          currencyCode={currencyCode}
          onClose={() => {
            setEditing(false);
            router.refresh();
          }}
        />
      )}
    </>
  );
}