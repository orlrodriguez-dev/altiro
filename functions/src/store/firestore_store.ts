import * as admin from 'firebase-admin';
import {
  DataStore,
  QueryFilter,
  StoredDoc,
  TransactionContext,
} from './data_store';

/** Adaptador real de Cloud Firestore usando Firebase Admin SDK. */
export class FirestoreAdminDataStore implements DataStore {
  constructor(private readonly db: admin.firestore.Firestore) {}

  async get<T = Record<string, unknown>>(path: string): Promise<T | null> {
    const snap = await this.db.doc(path).get();
    if (!snap.exists) return null;
    return snap.data() as T;
  }

  async set(
    path: string,
    data: Record<string, unknown>,
    merge = false,
  ): Promise<void> {
    await this.db.doc(path).set(data, { merge });
  }

  async update(path: string, data: Record<string, unknown>): Promise<void> {
    await this.db.doc(path).update(data);
  }

  async query<T = Record<string, unknown>>(
    collectionPath: string,
    filters: QueryFilter[],
  ): Promise<Array<StoredDoc<T>>> {
    let ref: admin.firestore.Query = this.db.collection(collectionPath);
    for (const f of filters) {
      ref = ref.where(f.field, f.op, f.value);
    }
    const snap = await ref.get();
    return snap.docs.map((d) => ({ id: d.id, data: d.data() as T }));
  }

  async runTransaction<R>(
    fn: (tx: TransactionContext) => Promise<R>,
  ): Promise<R> {
    return this.db.runTransaction(async (fsTx) => {
      const ctx: TransactionContext = {
        get: async <T = Record<string, unknown>>(path: string): Promise<T | null> => {
          const snap = await fsTx.get(this.db.doc(path));
          if (!snap.exists) return null;
          return snap.data() as T;
        },
        set: (path: string, data: Record<string, unknown>, merge = false) => {
          fsTx.set(this.db.doc(path), data, { merge });
        },
        update: (path: string, data: Record<string, unknown>) => {
          fsTx.update(this.db.doc(path), data);
        },
        delete: (path: string) => {
          fsTx.delete(this.db.doc(path));
        },
      };
      return fn(ctx);
    });
  }
}
