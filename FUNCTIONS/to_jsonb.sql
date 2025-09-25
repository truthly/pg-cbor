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
