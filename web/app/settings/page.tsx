import { getStore } from "@/lib/server/db";
import { CURRENCY_SYMBOLS } from "@/lib/core/currency-formatter";
import { Appearance } from "@/lib/data/store";
import { SettingsClient } from "@/components/SettingsClient";
import { ExportImport, ResetDemo } from "@/components/ExportImport";

export const dynamic = "force-dynamic";

export default function SettingsPage() {
  const store = getStore();
  const settings = store.snapshot.settings;

  return (
    <main className="container">
      <div>
        <h1 className="page-title">Settings</h1>
        <p className="page-subtitle">Preferences, backup and demo data.</p>
      </div>

      <div className="card">
        <h2>Currency</h2>
        <SettingsClient
          currencyCode={settings.currencyCode}
          appearance={settings.appearance}
          monthStartDay={settings.monthStartDay}
          currencies={Object.keys(CURRENCY_SYMBOLS)}
        />
      </div>

      <div className="card">
        <h2>Backup</h2>
        <p className="stat-note" style={{ marginTop: 0 }}>
          Export a JSON backup of all data, or import one. Importing skips
          entries that already exist.
        </p>
        <ExportImport />
      </div>

      <div className="card">
        <h2>CSV export</h2>
        <p className="stat-note" style={{ marginTop: 0 }}>
          Download all transactions as a CSV spreadsheet.
        </p>
        <a className="btn" href="/api/export?format=csv">
          Download CSV
        </a>
      </div>

      <div className="card">
        <h2>Demo data</h2>
        <p className="stat-note" style={{ marginTop: 0 }}>
          Reset removes all transactions, budgets and custom categories, then
          reseeds the demonstration data.
        </p>
        <ResetDemo />
      </div>
    </main>
  );
}