-- How well a patient matches a search: lower is better, NULL is no match.
-- PL/pgSQL so it can stop early: it works out only what the typed text needs.
-- lib/src/patient_query.dart is the same rules in Dart.

CREATE OR REPLACE FUNCTION public.phone_digits(p text) RETURNS text
LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = '' AS $$
BEGIN
  RETURN regexp_replace(
    translate(coalesce(p, ''), '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789'),
    '[^0-9]', '', 'g');
END;
$$;

CREATE OR REPLACE FUNCTION public.phone_key(p text) RETURNS text
LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = '' AS $$
DECLARE v text;
BEGIN
  -- An Egyptian mobile as it is saved: 01XXXXXXXXX.
  IF p ~ '^01[0-9]{9}$' THEN RETURN substr(p, 2); END IF;
  v := regexp_replace(public.phone_digits(p), '^00', '');
  IF v ~ '^20' AND (length(v) >= 12 OR btrim(coalesce(p, '')) ~ '^(\+|00|٠٠|۰۰)') THEN
    v := substr(v, 3);
  END IF;
  RETURN regexp_replace(v, '^0', '');
END;
$$;

CREATE OR REPLACE FUNCTION public.arabic_fold(p text) RETURNS text
LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = '' AS $$
BEGIN
  IF p !~ '[\u0600-\u06FF]' THEN RETURN p; END IF;
  RETURN regexp_replace(
    translate(regexp_replace(p, '[\u0610-\u061A\u0640\u064B-\u065F\u0670]', '', 'g'),
      'أإآٱىیئةؤک', 'اااايييهوك'),
    '(^| )عبد +(?=ال)', '\1عبد', 'g');
END;
$$;

CREATE OR REPLACE FUNCTION public.patient_match_rank(
  p_name text, p_phone text, p_phone2 text, p_number bigint, p_query text
) RETURNS integer
LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE SET search_path = '' AS $$
DECLARE
  raw text; digits text; key text; pk text; pk2 text; name text; word text; bare text;
  phone_like boolean;
  starts boolean := true;
BEGIN
  IF p_query IS NULL OR p_query = '' THEN RETURN 0; END IF;
  raw := public.arabic_fold(lower(btrim(regexp_replace(
    translate(p_query, '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789'), '\s+', ' ', 'g'))));
  IF raw = '' THEN RETURN 0; END IF;

  -- "#12" or "ID 12": that ID only.
  IF raw ~ '^(#|id) ?[0-9]{1,18}$' THEN
    RETURN CASE WHEN p_number = public.phone_digits(raw)::bigint THEN 0 END;
  END IF;

  IF raw ~ '^[+0-9() .-]*[0-9][+0-9() .-]*$' THEN
    digits := public.phone_digits(raw);
    phone_like := raw ~ '^[+0]';
    -- Up to five digits: an ID, then phones ending in them.
    IF NOT phone_like AND length(digits) <= 5 THEN
      IF p_number = digits::bigint THEN RETURN 0; END IF;
      IF length(digits) >= 3 AND (right(public.phone_key(p_phone), length(digits)) = digits
          OR right(public.phone_key(p_phone2), length(digits)) = digits) THEN
        RETURN 5;
      END IF;
      RETURN NULL;
    END IF;
    key := public.phone_key(raw);
    IF key = '' THEN RETURN NULL; END IF;
    pk := public.phone_key(p_phone);
    pk2 := public.phone_key(p_phone2);
    RETURN CASE
      WHEN pk = key OR pk2 = key THEN 2
      WHEN phone_like AND length(key) >= 2 AND (left(pk, length(key)) = key
        OR left(pk2, length(key)) = key) THEN 3
      WHEN length(key) >= 6 AND (strpos(pk, key) > 0 OR strpos(pk2, key) > 0) THEN 4
    END;
  END IF;

  -- Words: every one is in the name, or its digits are in a phone.
  name := public.arabic_fold(lower(btrim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'))));
  FOREACH word IN ARRAY string_to_array(raw, ' ') LOOP
    IF strpos(name, word) = 0 THEN
      IF word !~ '^[0-9]{3,}$' THEN RETURN NULL; END IF;
      bare := ltrim(word, '0');
      pk2 := public.phone_key(p_phone2);
      IF strpos(public.phone_key(p_phone), bare) = 0 AND (pk2 = '' OR strpos(pk2, bare) = 0) THEN
        RETURN NULL;
      END IF;
    END IF;
    starts := starts AND strpos(' ' || name, ' ' || word) > 0;
  END LOOP;
  RETURN CASE WHEN left(name, length(raw)) = raw THEN 6 WHEN starts THEN 7 ELSE 8 END;
END;
$$;
