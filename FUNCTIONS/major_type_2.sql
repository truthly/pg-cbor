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
