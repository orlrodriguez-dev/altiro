import {
  DataStore,
  QueryFilter,
  StoredDoc,
  TransactionContext,
} from './data_store';

/**
 * Almacén en memoria con transacciones serializables reales (cola de exclusión mutua)
 * para probar concurrencia (Promise.all sobre último cupo), rollback e idempotencia.
 */
export class InMemoryTransactionalStore implements DataStore {
  private readonly docs = new Map<string, Record<string, unknown>>();
  private txChain: Promise<unknown> = Promise.resolve();

  private clone<T>(value: T): T {
    return structuredClone(value);
  }

  seed(path: string, data: Record<string, unknown>): void {
    this.docs.set(path, this.clone(data));
  }

  async get<T = Record<string, unknown>>(path: string): Promise<T | null> {
    const existing = this.docs.get(path);
    return existing ? (this.clone(existing) as T) : null;
  }

  async set(
    path: string,
    data: Record<string, unknown>,
    merge = false,
  ): Promise<void> {
    if (merge && this.docs.has(path)) {
      this.docs.set(path, {
        ...this.clone(this.docs.get(path)!),
        ...this.clone(data),
      });
    } else {
      this.docs.set(path, this.clone(data));
    }
  }

  async update(path: string, data: Record<string, unknown>): Promise<void> {
    const existing = this.docs.get(path);
    if (!existing) {
      throw new Error(`Document not found for update: ${path}`);
    }
    this.docs.set(path, { ...this.clone(existing), ...this.clone(data) });
  }

  async query<T = Record<string, unknown>>(
    collectionPath: string,
    filters: QueryFilter[],
  ): Promise<Array<StoredDoc<T>>> {
    const prefix = `${collectionPath}/`;
    const results: Array<StoredDoc<T>> = [];
    for (const [path, raw] of this.docs.entries()) {
      if (!path.startsWith(prefix)) continue;
      const rest = path.slice(prefix.length);
      if (rest.includes('/')) continue; // solo documentos directos de la colección
      if (this.matches(raw, filters)) {
        results.push({ id: rest, data: this.clone(raw) as T });
      }
    }
    return results;
  }

  async runTransaction<R>(
    fn: (tx: TransactionContext) => Promise<R>,
  ): Promise<R> {
    // Serializa transacciones concurrentes y aplica escrituras atómicamente solo si fn() tiene éxito.
    const run = async (): Promise<R> => {
      const stagedOps: Array<() => void> = [];
      const tx: TransactionContext = {
        get: async <T = Record<string, unknown>>(path: string): Promise<T | null> => {
          const existing = this.docs.get(path);
          return existing ? (this.clone(existing) as T) : null;
        },
        set: (path: string, data: Record<string, unknown>, merge = false) => {
          const copy = this.clone(data);
          stagedOps.push(() => {
            if (merge && this.docs.has(path)) {
              this.docs.set(path, {
                ...this.clone(this.docs.get(path)!),
                ...copy,
              });
            } else {
              this.docs.set(path, copy);
            }
          });
        },
        update: (path: string, data: Record<string, unknown>) => {
          const copy = this.clone(data);
          stagedOps.push(() => {
            const current = this.docs.get(path);
            if (!current) {
              throw new Error(`Document not found in tx update: ${path}`);
            }
            this.docs.set(path, { ...this.clone(current), ...copy });
          });
        },
        delete: (path: string) => {
          stagedOps.push(() => {
            this.docs.delete(path);
          });
        },
      };

      const result = await fn(tx);
      for (const op of stagedOps) {
        op();
      }
      return result;
    };

    const next = this.txChain.then(run, run);
    this.txChain = next.then(
      () => undefined,
      () => undefined,
    );
    return next;
  }

  private matches(
    doc: Record<string, unknown>,
    filters: QueryFilter[],
  ): boolean {
    for (const f of filters) {
      const v = doc[f.field];
      switch (f.op) {
        case '==':
          if (v !== f.value) return false;
          break;
        case '<=':
          if (typeof v !== 'number' || typeof f.value !== 'number' || v > f.value) {
            return false;
          }
          break;
        case '>=':
          if (typeof v !== 'number' || typeof f.value !== 'number' || v < f.value) {
            return false;
          }
          break;
        case '<':
          if (typeof v !== 'number' || typeof f.value !== 'number' || v >= f.value) {
            return false;
          }
          break;
        case '>':
          if (typeof v !== 'number' || typeof f.value !== 'number' || v <= f.value) {
            return false;
          }
          break;
      }
    }
    return true;
  }
}
