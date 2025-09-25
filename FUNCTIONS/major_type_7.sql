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
