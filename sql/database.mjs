// An in-memory Postgres with both versions of the search loaded.
import { readFileSync } from 'node:fs';
import { PGlite } from '@electric-sql/pglite';

const read = (name) => readFileSync(new URL(name, import.meta.url), 'utf8');

export async function openDatabase() {
  const db = new PGlite();
  await db.exec(read('./patient_match_rank_before.sql'));
  await db.exec(read('./patient_match_rank.sql'));
  return db;
}
