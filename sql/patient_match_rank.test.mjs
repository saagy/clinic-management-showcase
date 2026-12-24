// The database must rank every case exactly as the Dart version does.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { after, before, test } from 'node:test';
import { openDatabase } from './database.mjs';

const cases = JSON.parse(readFileSync(new URL('../cases/patient_search.json', import.meta.url), 'utf8'));
let db;
before(async () => { db = await openDatabase(); });
after(() => db.close());

const rank = async (schema, c) => (await db.query(
  `SELECT ${schema}.patient_match_rank($1, $2, $3, $4, $5) AS rank`,
  [c.name, c.phone, c.phone2 ?? null, c.number, c.query],
)).rows[0].rank;

for (const c of cases) {
  test(`"${c.query}" against ${c.name} gives ${c.rank}`, async () => {
    assert.equal(await rank('public', c), c.rank, 'current version');
    assert.equal(await rank('before', c), c.rank, 'first version');
  });
}
