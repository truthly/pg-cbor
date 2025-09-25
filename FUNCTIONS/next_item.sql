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
