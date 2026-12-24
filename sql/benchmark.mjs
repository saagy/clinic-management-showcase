// Times one search over 10,000 made-up patients, before and after the rewrite.
import { openDatabase } from './database.mjs';

const PATIENTS = 10_000;
const searches = { name: 'mona', phone: '01012345678', 'phone ending': '5678', ID: '#1234' };

const db = await openDatabase();
await db.exec(`
  CREATE TABLE patients AS
  SELECT n AS number,
    (ARRAY['Mona','Ahmed','أحمد','Salma','فاطمة','Omar'])[1 + n % 6] || ' '
      || (ARRAY['Samir','Hatem','علي','Nabil','Gaber'])[1 + n % 5] AS name,
    '010' || lpad((n * 7919 % 100000000)::text, 8, '0') AS phone,
    CASE WHEN n % 4 = 0 THEN '+2012' || lpad((n * 104729 % 100000000)::text, 8, '0') END AS phone2
  FROM generate_series(1, ${PATIENTS}) n;
  ANALYZE patients;
`);

async function run(schema, query) {
  const started = performance.now();
  const { rows } = await db.query(
    `SELECT number, ${schema}.patient_match_rank(name, phone, phone2, number, $1) AS rank
     FROM patients ORDER BY number`, [query]);
  return { ms: Math.round(performance.now() - started), found: JSON.stringify(rows) };
}

const results = [];
for (const [search, query] of Object.entries(searches)) {
  const first = await run('before', query);
  const current = await run('public', query);
  if (first.found !== current.found) throw new Error(`Results differ for "${query}"`);
  results.push({ search, 'before (ms)': first.ms, 'after (ms)': current.ms, faster: `${(first.ms / current.ms).toFixed(1)}x` });
}
console.table(results);
await db.close();
