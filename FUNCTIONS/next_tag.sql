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
