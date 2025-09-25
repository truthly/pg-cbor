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
