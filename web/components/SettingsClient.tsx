"use client";

import { useRef, useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import {
  setCurrencyAction,
  setAppearanceAction,
  setMonthStartDayAction,
} from "@/app/actions";
import { Appearance } from "@/lib/data/store";

export function SettingsClient({
  currencyCode,
  appearance,
  monthStartDay,
  currencies,
}: {
  currencyCode: string;
  appearance: Appearance;
  monthStartDay: number;
  currencies: string[];
}) {
  const router = useRouter();
  const [, startTransition] = useTransition();
  const [message, setMessage] = useState<string | null>(null);

  function run(action: () => Promise<{ ok: boolean; error?: string; message?: string }>) {
    startTransition(async () => {
      const result = await action();
      setMessage(result.ok ? (result.message ?? "Saved.") : (result.error ?? "Something went wrong."));
      router.refresh();
    });
  }

  return (
    <div style={{ display: "flex", flexDirection: "column", gap: 16 }}>
      <div className="field">
        <label htmlFor="currency">Display currency</label>
        <select
          id="currency"
          className="input"
          style={{ maxWidth: 240 }}
          value={currencyCode}
          onChange={(e) => run(() => setCurrencyAction(e.target.value))}
        >
          {currencies.map((code) => (
            <option key={code} value={code}>
              {code}
            </option>
          ))}
        </select>
      </div>

      <div className="field">
        <label>Appearance</label>
        <div className="segmented">
          {([Appearance.SYSTEM, Appearance.LIGHT, Appearance.DARK] as const).map((mode) => (
            <button
              key={mode}
              className={appearance === mode ? "active" : ""}
              onClick={() => run(() => setAppearanceAction(mode))}
            >
              {mode === Appearance.SYSTEM ? "System" : mode === Appearance.LIGHT ? "Light" : "Dark"}
            </button>
          ))}
        </div>
      </div>

      <div className="field">
        <label htmlFor="month-start">Month starts on day (1–28)</label>
        <input
          id="month-start"
          className="input"
          style={{ maxWidth: 120 }}
          type="number"
          min={1}
          max={28}
          value={monthStartDay}
          onChange={(e) => {
            const day = Number(e.target.value);
            if (Number.isInteger(day) && day >= 1 && day <= 28) {
              run(() => setMonthStartDayAction(day));
            }
          }}
        />
      </div>

      {message && <p className="ok-text">{message}</p>}
    </div>
  );
}
