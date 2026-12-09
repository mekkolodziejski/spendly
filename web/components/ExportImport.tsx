"use client";

import { useRef, useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { importBackupAction, resetDemoDataAction } from "@/app/actions";

/** JSON backup export link + import file picker. */
export function ExportImport() {
  const router = useRouter();
  const fileInput = useRef<HTMLInputElement>(null);
  const [pending, startTransition] = useTransition();
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  function handleFile(file: File) {
    setError(null);
    setMessage(null);
    const reader = new FileReader();
    reader.onload = () => {
      const text = String(reader.result ?? "");
      startTransition(async () => {
        const result = await importBackupAction(text);
        if (result.ok) {
          setMessage(result.message);
          router.refresh();
        } else {
          setError(result.error);
        }
      });
    };
    reader.readAsText(file);
  }

  return (
    <div style={{ display: "flex", gap: 10, flexWrap: "wrap", alignItems: "center" }}>
      <a className="btn" href="/api/export">
        Export JSON backup
      </a>
      <button
        className="btn"
        disabled={pending}
        onClick={() => fileInput.current?.click()}
      >
        {pending ? "Importing…" : "Import backup"}
      </button>
      <input
        ref={fileInput}
        type="file"
        accept="application/json,.json"
        style={{ display: "none" }}
        onChange={(e) => {
          const file = e.target.files?.[0];
          if (file) handleFile(file);
          e.target.value = "";
        }}
      />
      {message && <p className="ok-text">{message}</p>}
      {error && <p className="error-text">{error}</p>}
    </div>
  );
}

/** Destructive reset of all data back to the demo sample. */
export function ResetDemo() {
  const router = useRouter();
  const [pending, startTransition] = useTransition();

  function reset() {
    if (!confirm("Reset all data to the demo sample? This cannot be undone.")) return;
    startTransition(async () => {
      await resetDemoDataAction();
      router.refresh();
    });
  }

  return (
    <button className="btn btn-danger" onClick={reset} disabled={pending}>
      {pending ? "Resetting…" : "Reset demo data"}
    </button>
  );
}