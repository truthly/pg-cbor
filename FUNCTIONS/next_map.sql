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
