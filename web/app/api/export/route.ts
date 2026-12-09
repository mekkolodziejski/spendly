import { NextRequest, NextResponse } from "next/server";
import { getStore } from "@/lib/server/db";
import { CSVExporter } from "@/lib/data/import-export";

export const dynamic = "force-dynamic";

/** Downloads the full JSON backup. */
export async function GET(request: NextRequest) {
  const format = request.nextUrl.searchParams.get("format");
  const store = getStore();
  const data = store.snapshot;

  if (format === "csv") {
    const csv = CSVExporter.export(data.transactions, data.categories);
    return new NextResponse(csv, {
      headers: {
        "Content-Type": "text/csv; charset=utf-8",
        "Content-Disposition": 'attachment; filename="spendly-transactions.csv"',
      },
    });
  }

  const backup = store.exportBackup();
  return new NextResponse(JSON.stringify(backup, null, 2), {
    headers: {
      "Content-Type": "application/json",
      "Content-Disposition": 'attachment; filename="spendly-backup.json"',
    },
  });
}