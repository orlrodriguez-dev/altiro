export interface QueryFilter {
  field: string;
  op: '==' | '<=' | '>=' | '<' | '>';
  value: unknown;
}

export interface StoredDoc<T = Record<string, unknown>> {
  id: string;
  data: T;
}

export interface TransactionContext {
  get<T = Record<string, unknown>>(path: string): Promise<T | null>;
  set(path: string, data: Record<string, unknown>, merge?: boolean): void;
  update(path: string, data: Record<string, unknown>): void;
  delete(path: string): void;
}

export interface DataStore {
  get<T = Record<string, unknown>>(path: string): Promise<T | null>;
  set(path: string, data: Record<string, unknown>, merge?: boolean): Promise<void>;
  update(path: string, data: Record<string, unknown>): Promise<void>;
  query<T = Record<string, unknown>>(
    collectionPath: string,
    filters: QueryFilter[],
  ): Promise<Array<StoredDoc<T>>>;
  runTransaction<R>(fn: (tx: TransactionContext) => Promise<R>): Promise<R>;
}

export type Clock = () => number;
