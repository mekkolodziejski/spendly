import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";
import { StorePersistence } from "../data/persistence";
import { SpendlyStore } from "../data/store";

/** JSON file persistence under web/data/spendly.json (gitignored). */
export class FileStorePersistence implements StorePersistence {
  private readonly file: string;

  constructor(dir: string) {
    this.file = path.join(dir, "spendly.json");
  }

  read(): Record<string, unknown> | null {
    if (!existsSync(this.file)) return null;
    try {
      return JSON.parse(readFileSync(this.file, "utf8")) as Record<
        string,
        unknown
      >;
    } catch {
      return null;
    }
  }

  write(data: Record<string, unknown>): void {
    mkdirSync(path.dirname(this.file), { recursive: true });
    writeFileSync(this.file, JSON.stringify(data, null, 2));
  }
}

let store: SpendlyStore | null = null;

/** Process-wide store singleton (the Next server is a single process). */
export function getStore(): SpendlyStore {
  if (store === null) {
    store = new SpendlyStore(
      new FileStorePersistence(path.join(process.cwd(), "data")),
    );
  }
  return store;
}