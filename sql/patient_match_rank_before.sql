-- The first version, kept for the benchmark: one SQL expression. It reads well,
-- but every phone and name is worked out for every rule, for every patient.

CREATE SCHEMA before;

CREATE OR REPLACE FUNCTION before.phone_digits(p text) RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = '' AS $$
  SELECT regexp_replace(
    translate(coalesce(p, ''), '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789'),
    '[^0-9]', '', 'g');
$$;

CREATE OR REPLACE FUNCTION before.phone_key(p text) RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = '' AS $$
  WITH d AS (
    SELECT regexp_replace(before.phone_digits(p), '^00', '') AS v,
      btrim(coalesce(p, '')) ~ '^(\+|00|٠٠|۰۰)' AS intl
  )
  SELECT regexp_replace(
    CASE WHEN v ~ '^20' AND (intl OR length(v) >= 12) THEN substr(v, 3) ELSE v END,
    '^0', '')
  FROM d;
$$;

CREATE OR REPLACE FUNCTION before.arabic_fold(p text) RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = '' AS $$
  SELECT CASE WHEN p ~ '[\u0600-\u06FF]' THEN regexp_replace(
    translate(regexp_replace(p, '[\u0610-\u061A\u0640\u064B-\u065F\u0670]', '', 'g'),
      'أإآٱىیئةؤک', 'اااايييهوك'),
    '(^| )عبد +(?=ال)', '\1عبد', 'g') ELSE p END;
$$;

CREATE OR REPLACE FUNCTION before.patient_match_rank(
  p_name text, p_phone text, p_phone2 text, p_number bigint, p_query text
) RETURNS integer
LANGUAGE sql IMMUTABLE PARALLEL SAFE SET search_path = '' AS $$
  WITH q AS (
    SELECT before.arabic_fold(lower(btrim(regexp_replace(
      translate(coalesce(p_query, ''), '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789'),
      '\s+', ' ', 'g')))) AS raw
  ), k AS (
    SELECT raw,
      raw ~ '^(#|id) ?[0-9]{1,18}$' AS id_only,
      raw ~ '^[+0-9() .-]+$' AND before.phone_digits(raw) <> '' AS numeric,
      raw ~ '^[+0]' AS phone_like,
      before.phone_digits(raw) AS digits,
      before.phone_key(raw) AS key,
      before.phone_key(p_phone) AS pk,
      coalesce(before.phone_key(p_phone2), '') AS pk2,
      before.arabic_fold(lower(btrim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g')))) AS name
    FROM q
  )
  SELECT CASE
    WHEN raw = '' THEN 0
    WHEN id_only THEN CASE WHEN p_number = before.phone_digits(raw)::bigint THEN 0 END
    WHEN numeric AND NOT phone_like AND length(digits) <= 5 THEN CASE
      WHEN p_number = digits::bigint THEN 0
      WHEN length(digits) >= 3 AND (right(pk, length(digits)) = digits
        OR (pk2 <> '' AND right(pk2, length(digits)) = digits)) THEN 5
    END
    WHEN numeric THEN CASE
      WHEN key = '' THEN NULL
      WHEN pk = key OR pk2 = key THEN 2
      WHEN phone_like AND length(key) >= 2 AND (left(pk, length(key)) = key
        OR left(pk2, length(key)) = key) THEN 3
      WHEN length(key) >= 6 AND (strpos(pk, key) > 0 OR strpos(pk2, key) > 0) THEN 4
    END
    WHEN EXISTS (
      SELECT 1 FROM regexp_split_to_table(raw, ' ') w(word)
      WHERE NOT (strpos(name, w.word) > 0
        OR (w.word ~ '^[0-9]{3,}$' AND (strpos(pk, ltrim(w.word, '0')) > 0
          OR (pk2 <> '' AND strpos(pk2, ltrim(w.word, '0')) > 0))))
    ) THEN NULL
    WHEN left(name, length(raw)) = raw THEN 6
    WHEN NOT EXISTS (
      SELECT 1 FROM regexp_split_to_table(raw, ' ') w(word)
      WHERE NOT EXISTS (
        SELECT 1 FROM regexp_split_to_table(name, '\s+') n(part)
        WHERE left(n.part, length(w.word)) = w.word)
    ) THEN 7
    ELSE 8
  END FROM k;
$$;
