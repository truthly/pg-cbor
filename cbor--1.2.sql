-- complain if script is sourced in psql, rather than via CREATE EXTENSION
\echo Use "CREATE EXTENSION cbor" to load this file. \quit
CREATE TYPE cbor.next_state AS (remainder bytea, item jsonb);
CREATE OR REPLACE FUNCTION cbor.next_item
(
  cbor BYTEA,
  encode_binary_format TEXT
)
RETURNS cbor.next_state
IMMUTABLE
RETURN NULL::cbor.next_state;

CREATE OR REPLACE FUNCTION cbor.next_tag
(
    cbor BYTEA,
    tag_number NUMERIC,
    encode_binary_format TEXT
)
RETURNS cbor.next_state
IMMUTABLE
RETURN NULL::cbor.next_state;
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
CREATE OR REPLACE FUNCTION cbor.decode
(
    string TEXT,
    format TEXT
)
RETURNS BYTEA
IMMUTABLE
STRICT
RETURN
CASE decode.format
    WHEN 'base64url' THEN pg_catalog.decode(rpad(translate(decode.string,'-_','+/'),length(decode.string) + (4 - length(decode.string) % 4) % 4, '='),'base64')
    ELSE pg_catalog.decode(decode.string,decode.format)
END;
CREATE OR REPLACE FUNCTION cbor.encode
(
    data BYTEA,
    format TEXT
)
RETURNS TEXT
IMMUTABLE
STRICT
RETURN
CASE encode.format
    WHEN 'base64url' THEN translate(trim(trailing '=' from replace(pg_catalog.encode(encode.data,'base64'),E'\n','')),'+/','-_')
    ELSE pg_catalog.encode(encode.data,encode.format)
END;
--
-- This function is meant to be replaced by the user if necessary,
-- to allow user-defined handling of CBOR types with no direct analogs in JSON.
--
-- https://tools.ietf.org/html/rfc8949#section-6.1
--
CREATE OR REPLACE FUNCTION cbor.infinity_value(sign BOOLEAN)
RETURNS JSONB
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
CREATE OR REPLACE FUNCTION cbor.infinity_value(sign BOOLEAN)
RETURNS JSONB
LANGUAGE sql
AS $$
SELECT 'null'::JSONB;
$$;
*/

/*
CREATE OR REPLACE FUNCTION cbor.infinity_value(sign BOOLEAN)
RETURNS JSONB
LANGUAGE sql
AS $$
SELECT CASE WHEN sign THEN '"-Infinity"'::JSONB ELSE '"Infinity"'::JSONB END
$$;
*/
--
-- This function is meant to be replaced by the user if necessary,
-- to allow user-defined handling of CBOR types with no direct analogs in JSON.
--
-- https://tools.ietf.org/html/rfc8949#section-6.1
--
CREATE OR REPLACE FUNCTION cbor.nan_value()
RETURNS JSONB
LANGUAGE plpgsql AS
$$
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
RETURNS JSONB
LANGUAGE sql
AS $$
SELECT 'null'::JSONB;
$$;
*/

/*
CREATE OR REPLACE FUNCTION cbor.nan_value()
RETURNS JSONB
LANGUAGE sql
AS $$
SELECT '"NaN"'::JSONB;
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

/*
For inspiration, below are some alternative handlers for Undefined values.

WARNING:
Please understand that returning a substitute value will introduce
a new class of possible bugs due to ambiguity, which might be OK
or dangerous, depending on the situation.

CREATE OR REPLACE FUNCTION cbor.undefined_value()
RETURNS JSONB
RETURN 'null'::JSONB;

CREATE OR REPLACE FUNCTION cbor.undefined_value()
RETURNS JSONB
RETURN '"Undefined"'::JSONB;

*/--
-- This function is meant to be replaced by the user,
-- to allow special handling of CBOR types with no direct analogs in JSON.
--
-- https://tools.ietf.org/html/rfc8949#section-6.1
--
CREATE OR REPLACE FUNCTION cbor.substitute_value
(
    cbor BYTEA,
    major_type INTEGER,
    additional_type INTEGER
)
RETURNS JSONB
LANGUAGE plpgsql
AS $$
BEGIN
RAISE EXCEPTION 'major_type % additional_type % has no direct analog in JSON.', major_type, additional_type
USING HINT = 'Replace cbor.substitute_value() with user-defined function returning a substitue value, e.g. JSON null, if such values are expected and needs to be handled.',
      DETAIL = 'See: https://github.com/truthly/pg-cbor/blob/master/FUNCTIONS/substitute_value.sql for examples on such user-defined functions.';
END;
$$;

/*
For inspiration, below are some alternative handlers for Undefined values.

WARNING:
Please understand that returning a substitute value will introduce
a new class of possible bugs due to ambiguity, which might be OK
or dangerous, depending on the situation.

CREATE OR REPLACE FUNCTION cbor.substitute_value
(
    cbor BYTEA,
    major_type INTEGER,
    additional_type INTEGER
)
RETURNS JSONB
RETURN 'null'::JSONB;

CREATE OR REPLACE FUNCTION cbor.substitute_value
(
    cbor BYTEA,
    major_type INTEGER,
    additional_type INTEGER
)
RETURNS JSONB
RETURN jsonb_build_object('major_type',major_type,'additional_type',additional_type);

*/CREATE OR REPLACE FUNCTION cbor.bytea_to_numeric(val BYTEA)
RETURNS NUMERIC
IMMUTABLE
STRICT
LANGUAGE SQL
BEGIN ATOMIC
WITH RECURSIVE w(i, n) AS
(
    -- seed: before reading any bytes, value is 0
    SELECT 0, 0::NUMERIC
    UNION ALL
    -- step: multiply by 256 and add next byte
    SELECT
        i + 1,
        n * 256 + get_byte(val, i)
    FROM w
    WHERE i < length(val)
)
-- result after consuming all bytes
SELECT n FROM w WHERE i = length(val);
END;
CREATE OR REPLACE FUNCTION cbor.numeric_to_bytea(n NUMERIC)
RETURNS BYTEA
IMMUTABLE
STRICT
LANGUAGE SQL
BEGIN ATOMIC
WITH RECURSIVE w(n, b) AS
(
    -- seed
    SELECT n, '\x'::BYTEA
    UNION ALL
    -- peel off least-significant byte and prepend it
    SELECT
        (n - ((n % 256)::INTEGER)) / 256,
        set_byte('\x00'::BYTEA || b, 0, (n % 256)::INTEGER)
    FROM w
    WHERE n > 0
)
SELECT b FROM w WHERE n = 0;
END;
CREATE OR REPLACE FUNCTION cbor.next_float_half(cbor BYTEA)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
-- https://tools.ietf.org/html/rfc7049#appendix-D
WITH
q1(half) AS
(
    VALUES
    (
        (get_byte(cbor,0) << 8) + get_byte(cbor,1)
    )
),
vars(half,sign,exp,mant) AS
(
    SELECT
        half,
        (half & x'8000'::INTEGER) != 0,
        (half >> 10) & x'1f'::INTEGER,
        half & x'3ff'::INTEGER
    FROM q1
)
SELECT
    CASE
        WHEN exp = 0 AND NOT sign
        THEN (substring(cbor,3), pg_catalog.to_jsonb(mant * 2^(-24)))::cbor.next_state
        WHEN exp = 0 AND sign
        THEN (substring(cbor,3), pg_catalog.to_jsonb(-(mant * 2^(-24))))::cbor.next_state
        WHEN exp != 31 AND NOT sign
        THEN (substring(cbor,3), pg_catalog.to_jsonb((mant + 1024) * 2^(exp-25)))::cbor.next_state
        WHEN exp != 31 AND sign
        THEN (substring(cbor,3), pg_catalog.to_jsonb(-((mant + 1024) * 2^(exp-25))))::cbor.next_state
        WHEN mant = 0
        THEN (substring(cbor,3), cbor.infinity_value(sign))::cbor.next_state
        ELSE (substring(cbor,3), cbor.nan_value())::cbor.next_state
    END
FROM vars;
END;
CREATE OR REPLACE FUNCTION cbor.next_float_single(cbor BYTEA)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
/*
00000000011111111112222222222333
12345678901234567890123456789012
seeeeeeeefffffffffffffffffffffff
^-sign (1 bit)
 ^-exponent (8 bits)
         ^-fraction (23 bits)
*/
WITH
q1(single) AS
(
    VALUES
    (
        get_byte(cbor,0)::BIT(8) ||
        get_byte(cbor,1)::BIT(8) ||
        get_byte(cbor,2)::BIT(8) ||
        get_byte(cbor,3)::BIT(8)
    )
),
q2(sign,exponent,fraction) AS
(
    SELECT
        get_bit(single, 0)::INTEGER::BOOLEAN,
        substring(single from 2 for 8)::INTEGER,
        substring(single from 10 for 23)::INTEGER
    FROM q1
),
vars(sign,exponent,fraction,frac) AS
(
    SELECT
        *,
        (fraction | (1::INTEGER << 23))::FLOAT8 / (2::INTEGER << 23)::FLOAT8
    FROM q2
)
SELECT
    CASE
        WHEN exponent = b'11111111'::INTEGER
        THEN
            CASE
                WHEN fraction = b'00000000000000000000000'::INTEGER
                THEN (substring(cbor,5), cbor.infinity_value(sign))::cbor.next_state
                ELSE (substring(cbor,5), cbor.nan_value())::cbor.next_state
            END
        ELSE
        CASE
            WHEN sign
            THEN (substring(cbor,5), pg_catalog.to_jsonb(-(frac * 2::FLOAT8^(exponent-126))))::cbor.next_state
            ELSE (substring(cbor,5), pg_catalog.to_jsonb(frac * 2::FLOAT8^(exponent-126)))::cbor.next_state
        END
    END
FROM vars;
END;
CREATE OR REPLACE FUNCTION cbor.next_float_double(cbor BYTEA)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
/*
0000000001111111111222222222233333333334444444444555555555566666
1234567890123456789012345678901234567890123456789012345678901234
seeeeeeeeeeeffffffffffffffffffffffffffffffffffffffffffffffffffff
^-sign (1 bit)
 ^-exponent (11 bits)
            ^-fraction (52 bits)
*/
WITH
q1(double) AS 
(
    VALUES
    (
        get_byte(cbor,0)::bit(8) ||
        get_byte(cbor,1)::bit(8) ||
        get_byte(cbor,2)::bit(8) ||
        get_byte(cbor,3)::bit(8) ||
        get_byte(cbor,4)::bit(8) ||
        get_byte(cbor,5)::bit(8) ||
        get_byte(cbor,6)::bit(8) ||
        get_byte(cbor,7)::bit(8)
    )
),
q2(double,sign,exponent,fraction) AS
(
    SELECT
        *,
        get_bit(double, 0)::integer::boolean,
        substring(double from 2 for 11)::integer,
        substring(double from 13 for 52)::bigint
    FROM q1
),
vars(double,sign,exponent,fraction,frac) AS
(
    SELECT
        *,
        (fraction | (1::bigint << 52))::float8 / (2::bigint << 52)::float8
    FROM q2
)
SELECT
    CASE
        WHEN exponent = b'11111111111'::integer
        THEN
            CASE
                WHEN fraction = b'0000000000000000000000000000000000000000000000000000'::bigint
                THEN (substring(cbor,9), cbor.infinity_value(sign))::cbor.next_state
                ELSE (substring(cbor,9), cbor.nan_value())::cbor.next_state
            END
        ELSE
            (
                substring(cbor,9),
                pg_catalog.to_jsonb
                (
                    CASE
                        WHEN sign
                        THEN -(frac * 2::float8^(exponent-1022))
                        ELSE (frac * 2::float8^(exponent-1022))
                    END
                )
            )::cbor.next_state
    END
FROM vars;
END;
CREATE OR REPLACE FUNCTION cbor.next_indefinite_byte_string
(
    cbor BYTEA,
    encode_binary_format TEXT
)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
WITH RECURSIVE x AS
(
    SELECT
        0 AS i,
        next_indefinite_byte_string.cbor AS remainder,
        '\x'::BYTEA AS bytes
    UNION ALL
    SELECT
        x.i + 1,
        next_item.remainder,
        x.bytes || CASE
        WHEN (get_byte(x.remainder,0)>>5)&'111'::BIT(3)::INTEGER = 2
        THEN cbor.decode((next_item.item#>>'{}'),encode_binary_format)
        ELSE cbor.raise('incorrect substructure of indefinite-length byte string (may only contain definite-length strings of the same major type)',NULL,NULL::bytea)
        END
    FROM x
    JOIN LATERAL cbor.next_item(x.remainder, encode_binary_format) ON TRUE
    WHERE get_byte(x.remainder,0) <> 255
)
SELECT
    (
        substring(x.remainder,2),
        to_jsonb(cbor.encode(x.bytes,encode_binary_format))
    )::cbor.next_state
FROM x
ORDER BY i DESC
FETCH FIRST ROW ONLY;
END;
CREATE OR REPLACE FUNCTION cbor.next_indefinite_text_string
(
    cbor BYTEA,
    encode_binary_format TEXT
)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
WITH RECURSIVE x AS
(
    SELECT
        0 AS i,
        next_indefinite_text_string.cbor AS remainder,
        ''::TEXT AS text_string
    UNION ALL
    SELECT
        x.i + 1,
        next_item.remainder,
        x.text_string ||
        CASE
            WHEN (get_byte(x.remainder,0)>>5)&'111'::BIT(3)::INTEGER = 3
            THEN (next_item.item#>>'{}')
            ELSE cbor.raise('incorrect substructure of indefinite-length text string (may only contain definite-length strings of the same major type)',NULL,NULL::text)
        END
    FROM x
    JOIN LATERAL cbor.next_item(x.remainder, encode_binary_format) ON TRUE
    WHERE get_byte(x.remainder,0) <> 255
)
SELECT
    (
        substring(x.remainder,2),
        to_jsonb(x.text_string)
    )::cbor.next_state
FROM x
ORDER BY i DESC
FETCH FIRST ROW ONLY;
END;
CREATE OR REPLACE FUNCTION cbor.next_array
(
    cbor BYTEA,
    item_count INTEGER,
    encode_binary_format TEXT
)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
    WITH RECURSIVE x AS
    (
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
    SELECT (x.remainder, x.jsonb_array)::cbor.next_state FROM x WHERE x.item_count = 0;
END;
CREATE OR REPLACE FUNCTION cbor.next_indefinite_array
(
    cbor BYTEA,
    encode_binary_format TEXT
)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
WITH RECURSIVE x AS
(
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
SELECT
    (
        substring(x.remainder,2),
        x.jsonb_array
    )::cbor.next_state
FROM x
ORDER BY i DESC
FETCH FIRST ROW ONLY;
END;
CREATE OR REPLACE FUNCTION cbor.next_map
(
    cbor BYTEA,
    item_count INTEGER,
    encode_binary_format TEXT
)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
WITH RECURSIVE x AS
(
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
    CROSS JOIN LATERAL cbor.next_item(x.remainder, encode_binary_format) AS map_key
    CROSS JOIN LATERAL cbor.next_item(map_key.remainder, encode_binary_format) AS map_value
    WHERE x.item_count > 0
)
SELECT (x.remainder, x.map)::cbor.next_state FROM x WHERE x.item_count = 0;
END;
CREATE OR REPLACE FUNCTION cbor.next_indefinite_map
(
    cbor BYTEA,
    encode_binary_format TEXT
)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
WITH RECURSIVE x AS
(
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
SELECT
    (
        substring(x.remainder,2),
        x.map
    )::cbor.next_state
FROM x
ORDER BY i DESC
FETCH FIRST ROW ONLY;
END;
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
                ELSE
                (
                    substring(cbor,2+length_bytes+data_value::integer),
                    pg_catalog.to_jsonb
                    (
                        cbor.encode
                        (
                            data => substring(cbor,2+length_bytes,data_value::integer),
                            format => encode_binary_format
                        )
                    )
                )::cbor.next_state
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
CREATE OR REPLACE FUNCTION cbor.major_type_4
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
        THEN cbor.next_array(substring(cbor,2+length_bytes), data_value::integer, encode_binary_format)
        WHEN additional_type = 31
        THEN cbor.next_indefinite_array(substring(cbor,2), encode_binary_format)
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
                4,
                'additional_type',
                additional_type
            ),
            NULL::cbor.next_state
        )
    END;
CREATE OR REPLACE FUNCTION cbor.major_type_5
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
        THEN cbor.next_map(substring(cbor,2+length_bytes), data_value::integer, encode_binary_format)
        WHEN additional_type = 31
        THEN cbor.next_indefinite_map(substring(cbor,2), encode_binary_format)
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
                5,
                'additional_type',
                additional_type
            ),
            NULL::cbor.next_state
        )
    END;
CREATE OR REPLACE FUNCTION cbor.major_type_6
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
        WHEN additional_type = 2
        THEN
        (
            SELECT (tag_item.remainder, pg_catalog.to_jsonb(cbor.bytea_to_numeric(decode(tag_item.item#>>'{}','hex'))))::cbor.next_state
            FROM cbor.next_item(substring(cbor,2), encode_binary_format) AS tag_item
        )
        WHEN additional_type = 3
        THEN
        (
            SELECT (tag_item.remainder, pg_catalog.to_jsonb(-1-cbor.bytea_to_numeric(decode(tag_item.item#>>'{}','hex'))))::cbor.next_state
            FROM cbor.next_item(substring(cbor,2), encode_binary_format) AS tag_item
        )
        WHEN additional_type = 21
        THEN cbor.next_item(substring(cbor,2), 'base64url')
        WHEN additional_type = 22
        THEN cbor.next_item(substring(cbor,2), 'base64')
        WHEN additional_type = 23
        THEN cbor.next_item(substring(cbor,2), 'hex')
        WHEN additional_type = ANY(ARRAY[0,1,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,24,25,26,27])
        THEN cbor.next_tag(substring(cbor,2+length_bytes), data_value, encode_binary_format)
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
        WHEN additional_type = 31
        THEN cbor.raise
        (
            'additional information 31 used with major type 6',
            NULL::json,
            NULL::cbor.next_state
        )
        ELSE cbor.raise
        (
            'not implemented',
            json_build_object
            (
                'major_type',
                6,
                'additional_type',
                additional_type
            ),
            NULL::cbor.next_state
        )
    END;
CREATE OR REPLACE FUNCTION cbor.major_type_7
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
        WHEN additional_type = 20
        THEN (substring(cbor,2), pg_catalog.to_jsonb(false))::cbor.next_state
        WHEN additional_type = 21
        THEN (substring(cbor,2), pg_catalog.to_jsonb(true))::cbor.next_state
        WHEN additional_type = 22
        THEN (substring(cbor,2), 'null'::jsonb)::cbor.next_state
        WHEN additional_type = 25
        THEN cbor.next_float_half(substring(cbor,2))::cbor.next_state
        WHEN additional_type = 26
        THEN cbor.next_float_single(substring(cbor,2))::cbor.next_state
        WHEN additional_type = 27
        THEN cbor.next_float_double(substring(cbor,2))::cbor.next_state
        WHEN additional_type = 23
        THEN (substring(cbor,2), cbor.undefined_value())::cbor.next_state
        WHEN additional_type = 24 AND data_value >= 32
        THEN (substring(cbor,2+length_bytes), pg_catalog.to_jsonb(data_value))::cbor.next_state
        WHEN additional_type <= 19
        THEN (substring(cbor,2+length_bytes), pg_catalog.to_jsonb(data_value))::cbor.next_state
        WHEN additional_type > 27 AND additional_type < 31
        THEN (substring(cbor,2), cbor.substitute_value(substring(cbor,2), 7, additional_type))::cbor.next_state
        WHEN additional_type = 31
        THEN cbor.raise
        (
            '"break" stop code appeared where a data item is expected, the enclosing item is not well-formed',
            NULL::json,
            NULL::cbor.next_state
        )
        WHEN additional_type = 24 AND data_value < 32
        THEN cbor.raise
        (
            'incorrect data_value, less than 32',
            json_build_object
            (
                'major_type',
                7,
                'additional_type',
                24,
                'data_value',
                data_value
            ),
            NULL::cbor.next_state
        )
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
                7,
                'additional_type',
                additional_type
            ),
            NULL::cbor.next_state
        )
    END;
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
CREATE OR REPLACE FUNCTION cbor.next_tag
(
    cbor BYTEA,
    tag_number NUMERIC,
    encode_binary_format TEXT
)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
SELECT
    CASE
    WHEN tag_number = 0 AND (next_item.item#>>'{}')::timestamptz IS NOT NULL
    THEN next_item
    ELSE next_item
    END
FROM cbor.next_item(cbor, encode_binary_format);
END;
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
CREATE OR REPLACE FUNCTION cbor.to_jsonb_array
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
        WHEN length(cbor) = 0
        THEN jsonb_build_array()
        ELSE
        (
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
            CROSS JOIN LATERAL cbor.next_item(x.remainder, encode_binary_format)
            WHERE length(x.remainder) > 0
        )
        SELECT jsonb_agg(x.item ORDER BY i) FROM x
        )
    END;
END;
COMMENT ON COLUMN cbor.next_state.remainder IS 'The remainder after decoding a CBOR item';
COMMENT ON COLUMN cbor.next_state.item IS 'A single decoded CBOR item';
