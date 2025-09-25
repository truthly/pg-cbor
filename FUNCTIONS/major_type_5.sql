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
