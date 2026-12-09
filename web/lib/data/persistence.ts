/** Abstraction over the JSON file backing the store, so tests can inject memory. */
export interface StorePersistence {
  read(): Record<string, unknown> | null;
  write(data: Record<string, unknown>): void;
}

export class MemoryStorePersistence implements StorePersistence {
  private data: Record<string, unknown> | null = null;

  read(): Record<string, unknown> | null {
    return this.data;
  }

  write(data: Record<string, unknown>): void {
    this.data = data;
  }
}