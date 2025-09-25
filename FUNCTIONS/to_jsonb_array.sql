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
