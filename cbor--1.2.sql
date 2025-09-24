-- complain if script is sourced in psql, rather than via CREATE EXTENSION
\echo Use "CREATE EXTENSION cbor" to load this file. \quit
CREATE TYPE cbor.next_state AS (remainder bytea, item jsonb);
CREATE OR REPLACE FUNCTION cbor.raise
(
  message TEXT,
  debug JSON,
  dummy_return_value ANYELEMENT
)
RETURNS ANYELEMENT
LANGUAGE plpgsql
AS $$
BEGIN
IF debug IS NOT NULL THEN
  RAISE '% %', message, debug;
ELSE
  RAISE '%', message;
END IF;
END;
$$;
CREATE OR REPLACE FUNCTION cbor.decode(text,text)
RETURNS bytea
IMMUTABLE
STRICT
LANGUAGE sql AS $$
-- Wrapper-function to add base64url support to decode()
SELECT
CASE $1
  WHEN 'base64url' THEN pg_catalog.decode(rpad(translate($1,'-_','+/'),length($1) + (4 - length($1) % 4) % 4, '='),'base64')
  ELSE pg_catalog.decode($1,$2)
END
$$;
CREATE OR REPLACE FUNCTION cbor.encode(bytea,text)
RETURNS text
IMMUTABLE
STRICT
LANGUAGE sql AS $$
-- Wrapper-function to add base64url support to encode()
SELECT
CASE $1
  WHEN 'base64url' THEN translate(trim(trailing '=' from replace(pg_catalog.encode($1,'base64'),E'\n','')),'+/','-_')
  ELSE pg_catalog.encode($1,$2)
END
$$;
--
-- This function is meant to be replaced by the user if necessary,
-- to allow user-defined handling of CBOR types with no direct analogs in JSON.
--
-- https://tools.ietf.org/html/rfc8949#section-6.1
--
CREATE OR REPLACE FUNCTION cbor.infinity_value(sign boolean)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
BEGIN
RAISE EXCEPTION '%Infinity value has no direct analog in JSON.', CASE sign WHEN TRUE THEN '-' ELSE '' END
USING HINT = 'Replace cbor.infinity_value() with user-defined function returning a substitue value, e.g. JSON null, if Infinity values are expected and needs to be handled.',
      DETAIL = 'See: https://github.com/truthly/pg-cbor/blob/master/FUNCTIONS/infinity_value.sql for examples on such user-defined functions.';
END;
$$;

--
-- For inspiration, below are some alternative handlers for Infinity values.
--
-- WARNING:
-- Please understand that returning a substitute value will introduce
-- a new class of possible bugs due to ambiguity, which might be OK
-- or dangerous, depending on the situation.
--

/*
CREATE OR REPLACE FUNCTION cbor.infinity_value(sign boolean)
RETURNS jsonb
LANGUAGE sql
AS $$
SELECT 'null'::jsonb;
$$;
*/

/*
CREATE OR REPLACE FUNCTION cbor.infinity_value(sign boolean)
RETURNS jsonb
LANGUAGE sql
AS $$
SELECT CASE WHEN sign THEN '"-Infinity"'::jsonb ELSE '"Infinity"'::jsonb END
$$;
*/--
-- This function is meant to be replaced by the user if necessary,
-- to allow user-defined handling of CBOR types with no direct analogs in JSON.
--
-- https://tools.ietf.org/html/rfc8949#section-6.1
--
CREATE OR REPLACE FUNCTION cbor.nan_value()
RETURNS jsonb
LANGUAGE plpgsql
AS $$
BEGIN
RAISE EXCEPTION 'NaN value has no direct analog in JSON.'
USING HINT = 'Replace cbor.nan_value() with user-defined function returning a substitue value, e.g. JSON null, if NaN values are expected and needs to be handled.',
      DETAIL = 'See: https://github.com/truthly/pg-cbor/blob/master/FUNCTIONS/nan_value.sql for examples on such user-defined functions.';
END;
$$;

--
-- For inspiration, below are some alternative handlers for NaN values.
--
-- WARNING:
-- Please understand that returning a substitute value will introduce
-- a new class of possible bugs due to ambiguity, which might be OK
-- or dangerous, depending on the situation.
--

/*
CREATE OR REPLACE FUNCTION cbor.nan_value()
RETURNS jsonb
LANGUAGE sql
AS $$
SELECT 'null'::jsonb;
$$;
*/

/*
CREATE OR REPLACE FUNCTION cbor.nan_value()
RETURNS jsonb
LANGUAGE sql
AS $$
SELECT '"NaN"'::jsonb;
$$;
*/
--
-- This function is meant to be replaced by the user if necessary,
-- to allow user-defined handling of CBOR types with no direct analogs in JSON.
--
-- https://tools.ietf.org/html/rfc8949#section-6.1
--
CREATE OR REPLACE FUNCTION cbor.undefined_value()
RETURNS jsonb
LANGUAGE plpgsql
AS $$
BEGIN
RAISE EXCEPTION 'Undefined value has no direct analog in JSON.'
USING HINT = 'Replace cbor.undefined_value() with user-defined function returning a substitue value, e.g. JSON null, if Undefined values are expected and needs to be handled.',
      DETAIL = 'See: https://github.com/truthly/pg-cbor/blob/master/FUNCTIONS/undefined_value.sql for examples on such user-defined functions.';
END;
$$;

--
-- For inspiration, below are some alternative handlers for Undefined values.
--
-- WARNING:
-- Please understand that returning a substitute value will introduce
-- a new class of possible bugs due to ambiguity, which might be OK
-- or dangerous, depending on the situation.
--

/*
CREATE OR REPLACE FUNCTION cbor.undefined_value()
RETURNS jsonb
LANGUAGE sql
AS $$
SELECT 'null'::jsonb;
$$;
*/

/*
CREATE OR REPLACE FUNCTION cbor.undefined_value()
RETURNS jsonb
LANGUAGE sql
AS $$
SELECT '"Undefined"'::jsonb;
$$;
*/--
-- This function is meant to be replaced by the user,
-- to allow special handling of CBOR types with no direct analogs in JSON.
--
-- https://tools.ietf.org/html/rfc8949#section-6.1
--
CREATE OR REPLACE FUNCTION cbor.substitute_value(cbor bytea, major_type integer, additional_type integer)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
BEGIN
RAISE EXCEPTION 'major_type % additional_type % has no direct analog in JSON.', major_type, additional_type
USING HINT = 'Replace cbor.substitute_value() with user-defined function returning a substitue value, e.g. JSON null, if such values are expected and needs to be handled.',
      DETAIL = 'See: https://github.com/truthly/pg-cbor/blob/master/FUNCTIONS/substitute_value.sql for examples on such user-defined functions.';
END;
$$;

--
-- For inspiration, below are some alternative handlers for Undefined values.
--
-- WARNING:
-- Please understand that returning a substitute value will introduce
-- a new class of possible bugs due to ambiguity, which might be OK
-- or dangerous, depending on the situation.
--

/*
CREATE OR REPLACE FUNCTION cbor.substitute_value(cbor bytea, major_type integer, additional_type integer)
RETURNS jsonb
LANGUAGE sql
AS $$
SELECT 'null'::jsonb;
$$;
*/

/*
CREATE OR REPLACE FUNCTION cbor.substitute_value(cbor bytea, major_type integer, additional_type integer)
RETURNS jsonb
LANGUAGE sql
AS $$
SELECT jsonb_build_object('major_type',major_type,'additional_type',additional_type);
$$;
*/CREATE OR REPLACE FUNCTION cbor.bytea_to_numeric(val bytea)
RETURNS numeric
IMMUTABLE STRICT
LANGUAGE plpgsql
AS $$
DECLARE
n numeric := 0;
BEGIN
FOR i IN 0 .. length(val)-1 LOOP
  n := n*256 + get_byte(val,i);
END LOOP;
RETURN n;
END;
$$;
CREATE OR REPLACE FUNCTION cbor.numeric_to_bytea(n numeric)
RETURNS bytea
IMMUTABLE STRICT
LANGUAGE plpgsql
AS $$
DECLARE
b BYTEA := '\x';
v INTEGER;
BEGIN
WHILE n > 0 LOOP
  v := n % 256;
  b := set_byte(('\x00' || b),0,v);
  n := (n-v)/256;
END LOOP;
RETURN b;
END;
$$;
CREATE OR REPLACE FUNCTION cbor.next_float_half(cbor bytea)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE plpgsql
AS $$
-- https://tools.ietf.org/html/rfc7049#appendix-D
DECLARE
sign boolean;
half int := (get_byte(cbor,0) << 8) + get_byte(cbor,1);
exp int := (half >> 10) & x'1f'::int;
mant int := half & x'3ff'::int;
val float8;
BEGIN
sign := (half & x'8000'::int) != 0;
IF exp = 0 THEN
  val := mant * 2^(-24);
ELSIF exp != 31 THEN
  val := (mant + 1024) * 2^(exp-25);
ELSIF mant = 0 THEN
    RETURN ROW(substring(cbor,3), cbor.infinity_value(sign))::cbor.next_state;
ELSE
    RETURN ROW(substring(cbor,3), cbor.nan_value())::cbor.next_state;
END IF;
IF sign THEN
  val := -val;
END IF;
RETURN ROW(substring(cbor,3), pg_catalog.to_jsonb(val))::cbor.next_state;
END;
$$;
CREATE OR REPLACE FUNCTION cbor.next_float_single(cbor bytea)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE plpgsql
AS $$
DECLARE
single bit(32) := get_byte(cbor,0)::bit(8) ||
                  get_byte(cbor,1)::bit(8) ||
                  get_byte(cbor,2)::bit(8) ||
                  get_byte(cbor,3)::bit(8);
/*
00000000011111111112222222222333
12345678901234567890123456789012
seeeeeeeefffffffffffffffffffffff
^-sign (1 bit)
 ^-exponent (8 bits)
         ^-fraction (23 bits)
*/
sign boolean := get_bit(single, 0)::integer::boolean;
exponent integer := substring(single from 2 for 8)::integer;
fraction integer := substring(single from 10 for 23)::integer;
frac float8 := (fraction | (1::integer << 23))::float8 / (2::integer << 23)::float8;
value float8;
BEGIN
IF exponent = b'11111111'::integer THEN
  IF fraction = b'00000000000000000000000'::integer THEN
    RETURN ROW(substring(cbor,5), cbor.infinity_value(sign))::cbor.next_state;
  ELSE
    RETURN ROW(substring(cbor,5), cbor.nan_value())::cbor.next_state;
  END IF;
END IF;
value := frac * 2::float8^(exponent-126);
IF sign THEN
  value := -value;
END IF;
RETURN ROW(substring(cbor,5), pg_catalog.to_jsonb(value))::cbor.next_state;
END;
$$;
CREATE OR REPLACE FUNCTION cbor.next_float_double(cbor bytea)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE plpgsql
AS $$
DECLARE
double bit(64) := get_byte(cbor,0)::bit(8) ||
                  get_byte(cbor,1)::bit(8) ||
                  get_byte(cbor,2)::bit(8) ||
                  get_byte(cbor,3)::bit(8) ||
                  get_byte(cbor,4)::bit(8) ||
                  get_byte(cbor,5)::bit(8) ||
                  get_byte(cbor,6)::bit(8) ||
                  get_byte(cbor,7)::bit(8);
/*
0000000001111111111222222222233333333334444444444555555555566666
1234567890123456789012345678901234567890123456789012345678901234
seeeeeeeeeeeffffffffffffffffffffffffffffffffffffffffffffffffffff
^-sign (1 bit)
 ^-exponent (11 bits)
            ^-fraction (52 bits)
*/
sign boolean := get_bit(double, 0)::integer::boolean;
exponent integer := substring(double from 2 for 11)::integer;
fraction bigint := substring(double from 13 for 52)::bigint;
frac float8 := (fraction | (1::bigint << 52))::float8 / (2::bigint << 52)::float8;
value float8;
BEGIN
IF exponent = b'11111111111'::integer THEN
  IF fraction = b'0000000000000000000000000000000000000000000000000000'::bigint THEN
    RETURN ROW(substring(cbor,9), cbor.infinity_value(sign))::cbor.next_state;
  ELSE
    RETURN ROW(substring(cbor,9), cbor.nan_value())::cbor.next_state;
  END IF;
END IF;
value := frac * 2::float8^(exponent-1022);
IF sign THEN
  value := -value;
END IF;
RETURN ROW(substring(cbor,9), pg_catalog.to_jsonb(value))::cbor.next_state;
END;
$$;
CREATE OR REPLACE FUNCTION cbor.next_indefinite_byte_string(cbor bytea, encode_binary_format text)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE sql
AS $$
WITH RECURSIVE x AS (
  SELECT
    0 AS i,
    next_indefinite_byte_string.cbor AS remainder,
    '\x'::bytea AS bytes
  UNION ALL
  SELECT
    x.i + 1,
    next_item.remainder,
    x.bytes || CASE
      WHEN (get_byte(x.remainder,0)>>5)&'111'::bit(3)::integer = 2
      THEN cbor.decode((next_item.item#>>'{}'),encode_binary_format)
      ELSE cbor.raise('incorrect substructure of indefinite-length byte string (may only contain definite-length strings of the same major type)',NULL,NULL::bytea)
    END
  FROM x
  JOIN LATERAL cbor.next_item(x.remainder, encode_binary_format) ON TRUE
  WHERE get_byte(x.remainder,0) <> 255
)
SELECT ROW(substring(x.remainder,2), to_jsonb(cbor.encode(x.bytes,encode_binary_format)))::cbor.next_state FROM x ORDER BY i DESC LIMIT 1
$$;
CREATE OR REPLACE FUNCTION cbor.next_indefinite_text_string(cbor bytea, encode_binary_format text)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE sql
AS $$
WITH RECURSIVE x AS (
  SELECT
    0 AS i,
    next_indefinite_text_string.cbor AS remainder,
    ''::text AS text_string
  UNION ALL
  SELECT
    x.i + 1,
    next_item.remainder,
    x.text_string || CASE
      WHEN (get_byte(x.remainder,0)>>5)&'111'::bit(3)::integer = 3
      THEN (next_item.item#>>'{}')
      ELSE cbor.raise('incorrect substructure of indefinite-length text string (may only contain definite-length strings of the same major type)',NULL,NULL::text)
    END
  FROM x
  JOIN LATERAL cbor.next_item(x.remainder, encode_binary_format) ON TRUE
  WHERE get_byte(x.remainder,0) <> 255
)
SELECT ROW(substring(x.remainder,2), to_jsonb(x.text_string))::cbor.next_state FROM x ORDER BY i DESC LIMIT 1
$$;
CREATE OR REPLACE FUNCTION cbor.major_type_0
(
  cbor BYTEA,
  encode_binary_format TEXT,
  additional_type INTEGER,
  length_bytes INTEGER,
  data_value NUMERIC
)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
SELECT
    CASE
        WHEN additional_type <= 27
        THEN (substring(cbor,2+length_bytes), pg_catalog.to_jsonb(data_value))::cbor.next_state
        WHEN additional_type BETWEEN 28 AND 30
        THEN
            cbor.raise
            (
                'a reserved value is used for additional information',
                json_build_object('additional_type',additional_type),
                NULL::cbor.next_state
            )
        WHEN additional_type = 31
        THEN
            cbor.raise
            (
                'additional information 31 used with major type 0',
                NULL::JSON,
                NULL::cbor.next_state
            )
        ELSE
            cbor.raise
            (
                'not implemented',
                json_build_object
                (
                    'major_type',
                    0,
                    'additional_type',
                    additional_type
                ),
                NULL::cbor.next_state
            )
    END;
END;
CREATE OR REPLACE FUNCTION cbor.major_type_1
(
  cbor BYTEA,
  encode_binary_format TEXT,
  additional_type INTEGER,
  length_bytes INTEGER,
  data_value NUMERIC
)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
    SELECT
        CASE
            WHEN additional_type <= 27
            THEN (substring(cbor,2+length_bytes), pg_catalog.to_jsonb(-1-data_value))::cbor.next_state
            WHEN additional_type BETWEEN 28 AND 30
            THEN
                cbor.raise
                (
                    'a reserved value is used for additional information',
                    json_build_object('additional_type',additional_type),
                    NULL::cbor.next_state
                )
            WHEN additional_type = 31
            THEN
                cbor.raise
                (
                    'additional information 31 used with major type 1',
                    NULL::JSON,
                    NULL::cbor.next_state
                )
            ELSE
                cbor.raise
                (
                    'not implemented',
                    json_build_object
                    (
                        'major_type',
                        0,
                        'additional_type',
                        additional_type
                    ),
                    NULL::cbor.next_state
                )
        END;
END;
CREATE OR REPLACE FUNCTION cbor.major_type_2
(
  cbor BYTEA,
  encode_binary_format TEXT,
  additional_type INTEGER,
  length_bytes INTEGER,
  data_value NUMERIC
)
RETURNS cbor.next_state
IMMUTABLE
RETURN
    CASE
        WHEN additional_type <= 27
        THEN
            CASE
                WHEN length(cbor) - 1 - length_bytes < data_value
                THEN cbor.raise('too little data', NULL::JSON, NULL::cbor.next_state)
                ELSE (substring(cbor,2+length_bytes+data_value::integer), pg_catalog.to_jsonb(cbor.encode(substring(cbor,2+length_bytes,data_value::integer),encode_binary_format)))::cbor.next_state
            END
        WHEN additional_type = 31
        THEN cbor.next_indefinite_byte_string(substring(cbor,2), encode_binary_format)
        WHEN additional_type BETWEEN 28 AND 30
        THEN cbor.raise
        (
            'a reserved value is used for additional information',
            json_build_object
            (
                'additional_type',
                additional_type
            ),
            NULL::cbor.next_state
        )
        ELSE cbor.raise
        (
            'not implemented',
            json_build_object
            (
                'major_type',
                2,
                'additional_type',
                additional_type
            ),
            NULL::cbor.next_state
        )
    END;
CREATE OR REPLACE FUNCTION cbor.major_type_3
(
  cbor BYTEA,
  encode_binary_format TEXT,
  additional_type INTEGER,
  length_bytes INTEGER,
  data_value NUMERIC
)
RETURNS cbor.next_state
IMMUTABLE
RETURN
    CASE
        WHEN additional_type <= 27
        THEN
            CASE
                WHEN length(cbor) - 1 - length_bytes < data_value
                THEN cbor.raise('too little data', NULL::JSON, NULL::cbor.next_state)
                ELSE (substring(cbor,2+length_bytes+data_value::integer), pg_catalog.to_jsonb(convert_from(substring(cbor,2+length_bytes,data_value::integer),'utf8')))::cbor.next_state
            END
        WHEN additional_type = 31
        THEN cbor.next_indefinite_text_string(substring(cbor,2), encode_binary_format)
        WHEN additional_type BETWEEN 28 AND 30
        THEN cbor.raise
        (
            'a reserved value is used for additional information',
            json_build_object
            (
                'additional_type',
                additional_type
            ),
            NULL::cbor.next_state
        )
        ELSE cbor.raise
        (
            'not implemented',
            json_build_object
            (
                'major_type',
                3,
                'additional_type',
                additional_type
            ),
            NULL::cbor.next_state
        )
    END;
CREATE OR REPLACE FUNCTION cbor.major_type_4(
cbor bytea,
encode_binary_format text,
additional_type integer,
length_bytes integer,
data_value numeric
)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE plpgsql
AS $$
BEGIN
IF additional_type <= 27 THEN
  RETURN cbor.next_array(substring(cbor,2+length_bytes), data_value::integer, encode_binary_format);
ELSIF additional_type = 31 THEN
  RETURN cbor.next_indefinite_array(substring(cbor,2), encode_binary_format);
ELSIF additional_type >= 28 AND additional_type <= 30 THEN
  RAISE EXCEPTION 'a reserved value is used for additional information(%)', additional_type;
ELSE
  RAISE EXCEPTION 'not implemented, major_type %, additional_type %', 4, additional_type;
END IF;
END;
$$;
CREATE OR REPLACE FUNCTION cbor.major_type_5(
cbor bytea,
encode_binary_format text,
additional_type integer,
length_bytes integer,
data_value numeric
)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE plpgsql
AS $$
BEGIN
IF additional_type <= 27 THEN
  RETURN cbor.next_map(substring(cbor,2+length_bytes), data_value::integer, encode_binary_format);
ELSIF additional_type = 31 THEN
  RETURN cbor.next_indefinite_map(substring(cbor,2), encode_binary_format);
ELSIF additional_type >= 28 AND additional_type <= 30 THEN
  RAISE EXCEPTION 'a reserved value is used for additional information(%)', additional_type;
ELSE
  RAISE EXCEPTION 'not implemented, major_type %, additional_type %', 5, additional_type;
END IF;
END;
$$;
CREATE OR REPLACE FUNCTION cbor.major_type_6(
cbor bytea,
encode_binary_format text,
additional_type integer,
length_bytes integer,
data_value numeric
)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE plpgsql
AS $$
BEGIN
IF additional_type = 2 THEN
  RETURN (
    SELECT
      ROW(tag_item.remainder, pg_catalog.to_jsonb(cbor.bytea_to_numeric(decode(tag_item.item#>>'{}','hex'))))
    FROM cbor.next_item(substring(cbor,2), encode_binary_format) AS tag_item
  );
ELSIF additional_type = 3 THEN
  RETURN (
    SELECT ROW(tag_item.remainder, pg_catalog.to_jsonb(-1-cbor.bytea_to_numeric(decode(tag_item.item#>>'{}','hex'))))
    FROM cbor.next_item(substring(cbor,2), encode_binary_format) AS tag_item
  );
ELSIF additional_type = 21 THEN
  RETURN cbor.next_item(substring(cbor,2), 'base64url');
ELSIF additional_type = 22 THEN
  RETURN cbor.next_item(substring(cbor,2), 'base64');
ELSIF additional_type = 23 THEN
  RETURN cbor.next_item(substring(cbor,2), 'hex');
ELSIF additional_type = ANY(ARRAY[0,1,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,24,25,26,27]) THEN
  RETURN cbor.next_tag(substring(cbor,2+length_bytes), data_value, encode_binary_format);
ELSIF additional_type >= 28 AND additional_type <= 30 THEN
  RAISE EXCEPTION 'a reserved value is used for additional information(%)', additional_type;
ELSIF additional_type = 31 THEN
  RAISE EXCEPTION 'additional information 31 used with major type 6';
ELSE
  RAISE EXCEPTION 'not implemented, major_type %, additional_type %', 6, additional_type;
END IF;
END;
$$;
CREATE OR REPLACE FUNCTION cbor.major_type_7(
cbor bytea,
encode_binary_format text,
additional_type integer,
length_bytes integer,
data_value numeric
)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE plpgsql
AS $$
BEGIN
IF additional_type = 20 THEN
  RETURN ROW(substring(cbor,2), pg_catalog.to_jsonb(false));
ELSIF additional_type = 21 THEN
  RETURN ROW(substring(cbor,2), pg_catalog.to_jsonb(true));
ELSIF additional_type = 22 THEN
  RETURN ROW(substring(cbor,2), 'null'::jsonb);
ELSIF additional_type = 25 THEN
  RETURN cbor.next_float_half(substring(cbor,2));
ELSIF additional_type = 26 THEN
  RETURN cbor.next_float_single(substring(cbor,2));
ELSIF additional_type = 27 THEN
  RETURN cbor.next_float_double(substring(cbor,2));
ELSIF additional_type = 23 THEN
  RETURN ROW(substring(cbor,2), cbor.undefined_value());
ELSIF additional_type = 24 AND data_value >= 32 THEN
  RETURN ROW(substring(cbor,2+length_bytes), pg_catalog.to_jsonb(data_value));
ELSIF additional_type <= 19 THEN
  RETURN ROW(substring(cbor,2+length_bytes), pg_catalog.to_jsonb(data_value));
ELSIF additional_type > 27 AND additional_type < 31 THEN
  RETURN ROW(substring(cbor,2), cbor.substitute_value(substring(cbor,2), 7, additional_type));
ELSIF additional_type = 31 THEN
  RAISE EXCEPTION '"break" stop code appeared where a data item is expected, the enclosing item is not well-formed';
ELSIF additional_type = 24 AND data_value < 32 THEN
  RAISE EXCEPTION 'major type 7, additional information 24, data_value(%) < 32 (incorrect)', data_value;
ELSIF additional_type >= 28 AND additional_type <= 30 THEN
  RAISE EXCEPTION 'a reserved value is used for additional information(%)', additional_type;
ELSE
  RAISE EXCEPTION 'not implemented, major_type %, additional_type %', 7, additional_type;
END IF;
END;
$$;
CREATE OR REPLACE FUNCTION cbor.next_item
(
  cbor BYTEA,
  encode_binary_format TEXT
)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
WITH
q1(major_type,additional_type) AS
(
    VALUES
    (
        (get_byte(cbor,0) >> 5) & 0b111,
        get_byte(cbor,0) & 0b11111
    )
),
q2(major_type,additional_type,length_bytes) AS
(
    SELECT
        *,
        (8 >> (27 - additional_type))::INTEGER
    FROM q1
),
vars(major_type,additional_type,length_bytes,data_value) AS
(
    SELECT
        *,
        CASE
            WHEN additional_type <= 23
            THEN additional_type
            WHEN additional_type BETWEEN 24 AND 27
            THEN
            (
                SELECT
                    floor(SUM(get_byte(cbor,byte_pos) * 2::NUMERIC^(8*(length_bytes-byte_pos))))
                FROM generate_series(1,length_bytes) AS byte_pos
            )
        END::NUMERIC
    FROM q2
)
SELECT
    --
    -- Sorted by observed frequency from real-life WebAuthn examples
    -- to hit the matching case as early as possible.
    --
    CASE major_type
    WHEN 3 THEN cbor.major_type_3(cbor,encode_binary_format,additional_type,length_bytes,data_value)
    WHEN 5 THEN cbor.major_type_5(cbor,encode_binary_format,additional_type,length_bytes,data_value)
    WHEN 1 THEN cbor.major_type_1(cbor,encode_binary_format,additional_type,length_bytes,data_value)
    WHEN 2 THEN cbor.major_type_2(cbor,encode_binary_format,additional_type,length_bytes,data_value)
    WHEN 4 THEN cbor.major_type_4(cbor,encode_binary_format,additional_type,length_bytes,data_value)
    WHEN 0 THEN cbor.major_type_0(cbor,encode_binary_format,additional_type,length_bytes,data_value)
    WHEN 6 THEN cbor.major_type_6(cbor,encode_binary_format,additional_type,length_bytes,data_value)
    WHEN 7 THEN cbor.major_type_7(cbor,encode_binary_format,additional_type,length_bytes,data_value)
    ELSE cbor.raise
    (
        'not implemented',
        json_build_object('major_type',major_type,'additional_type',additional_type),
        NULL::cbor.next_state
    )
    END
FROM vars;
END;
CREATE OR REPLACE FUNCTION cbor.next_array(cbor bytea, item_count integer, encode_binary_format text)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE sql
AS $$
WITH RECURSIVE x AS (
  SELECT
    next_array.cbor AS remainder,
    next_array.item_count,
    jsonb_build_array() AS jsonb_array
  UNION ALL
  SELECT
    next_item.remainder,
    x.item_count-1,
    x.jsonb_array || jsonb_build_array(next_item.item)
  FROM x
  JOIN LATERAL cbor.next_item(x.remainder, encode_binary_format) ON TRUE
  WHERE x.item_count > 0
)
SELECT ROW(x.remainder, x.jsonb_array)::cbor.next_state FROM x WHERE x.item_count = 0
$$;
CREATE OR REPLACE FUNCTION cbor.next_map(cbor bytea, item_count integer, encode_binary_format text)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE sql
AS $$
WITH RECURSIVE x AS (
  SELECT
    next_map.cbor AS remainder,
    next_map.item_count,
    jsonb_build_object() AS map
  UNION ALL
  SELECT
    map_value.remainder,
    x.item_count-1,
    x.map || jsonb_build_object(map_key.item#>>'{}', map_value.item)
  FROM x
  JOIN LATERAL cbor.next_item(x.remainder, encode_binary_format) AS map_key ON TRUE
  JOIN LATERAL cbor.next_item(map_key.remainder, encode_binary_format) AS map_value ON TRUE
  WHERE x.item_count > 0
)
SELECT ROW(x.remainder, x.map)::cbor.next_state FROM x WHERE x.item_count = 0
$$;
CREATE OR REPLACE FUNCTION cbor.next_indefinite_array(cbor bytea, encode_binary_format text)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE sql
AS $$
WITH RECURSIVE x AS (
  SELECT
    0 AS i,
    next_indefinite_array.cbor AS remainder,
    jsonb_build_array() AS jsonb_array
  UNION ALL
  SELECT
    x.i + 1,
    next_item.remainder,
    x.jsonb_array || jsonb_build_array(next_item.item)
  FROM x
  JOIN LATERAL cbor.next_item(x.remainder, encode_binary_format) ON TRUE
  WHERE get_byte(x.remainder,0) <> 255
)
SELECT ROW(substring(x.remainder,2), x.jsonb_array)::cbor.next_state FROM x ORDER BY i DESC LIMIT 1
$$;
CREATE OR REPLACE FUNCTION cbor.next_indefinite_map(cbor bytea, encode_binary_format text)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE sql
AS $$
WITH RECURSIVE x AS (
  SELECT
    0 AS i,
    next_indefinite_map.cbor AS remainder,
    jsonb_build_object() AS map
  UNION ALL
  SELECT
    x.i + 1,
    map_value.remainder,
    x.map || jsonb_build_object(map_key.item#>>'{}', map_value.item)
  FROM x
  JOIN LATERAL cbor.next_item(x.remainder, encode_binary_format) AS map_key ON TRUE
  JOIN LATERAL cbor.next_item(map_key.remainder, encode_binary_format) AS map_value ON TRUE
  WHERE get_byte(x.remainder,0) <> 255
)
SELECT ROW(substring(x.remainder,2), x.map)::cbor.next_state FROM x ORDER BY i DESC LIMIT 1
$$;
CREATE OR REPLACE FUNCTION cbor.next_tag(cbor bytea, tag_number numeric, encode_binary_format text)
RETURNS cbor.next_state
IMMUTABLE
LANGUAGE sql
AS $$
SELECT
CASE
WHEN tag_number = 0 AND (next_item.item#>>'{}')::timestamptz IS NOT NULL THEN next_item
ELSE next_item
END
FROM cbor.next_item(cbor, encode_binary_format)
$$;
CREATE OR REPLACE FUNCTION cbor.to_jsonb
(
  cbor BYTEA,
  encode_binary_format TEXT DEFAULT 'hex'
)
RETURNS JSONB
STRICT
IMMUTABLE
BEGIN ATOMIC
SELECT
  CASE
    WHEN length(remainder) = 0
    THEN item
    ELSE cbor.raise('Multiple root level CBOR items. Use to_jsonb_array() instead if this is expected.',NULL,NULL::jsonb)
  END
FROM cbor.next_item(to_jsonb.cbor, encode_binary_format);
END;
CREATE OR REPLACE FUNCTION cbor.to_jsonb_array(
  cbor bytea,
  encode_binary_format text DEFAULT 'hex'
)
RETURNS jsonb
STRICT
IMMUTABLE
LANGUAGE sql
AS $$
SELECT
  CASE
    WHEN length(cbor) = 0
    THEN jsonb_build_array()
    ELSE (
      WITH RECURSIVE x AS (
        SELECT
          0 AS i,
          next_item.remainder,
          next_item.item
        FROM cbor.next_item(to_jsonb_array.cbor, encode_binary_format)
        UNION ALL
        SELECT
          x.i + 1,
          next_item.remainder,
          next_item.item
        FROM x
        JOIN LATERAL cbor.next_item(x.remainder, encode_binary_format) ON TRUE
        WHERE length(x.remainder) > 0
      )
      SELECT jsonb_agg(x.item ORDER BY i) FROM x
    )
  END
$$;
COMMENT ON COLUMN cbor.next_state.remainder IS 'The remainder after decoding a CBOR item';
COMMENT ON COLUMN cbor.next_state.item IS 'A single decoded CBOR item';
