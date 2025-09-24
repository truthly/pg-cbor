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
