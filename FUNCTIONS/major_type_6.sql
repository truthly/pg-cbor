CREATE OR REPLACE FUNCTION cbor.major_type_6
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
        WHEN additional_type = 2
        THEN
        (
            SELECT (tag_item.remainder, pg_catalog.to_jsonb(cbor.bytea_to_numeric(decode(tag_item.item#>>'{}','hex'))))::cbor.next_state
            FROM cbor.next_item(substring(cbor,2), encode_binary_format) AS tag_item
        )
        WHEN additional_type = 3
        THEN
        (
            SELECT (tag_item.remainder, pg_catalog.to_jsonb(-1-cbor.bytea_to_numeric(decode(tag_item.item#>>'{}','hex'))))::cbor.next_state
            FROM cbor.next_item(substring(cbor,2), encode_binary_format) AS tag_item
        )
        WHEN additional_type = 21
        THEN cbor.next_item(substring(cbor,2), 'base64url')
        WHEN additional_type = 22
        THEN cbor.next_item(substring(cbor,2), 'base64')
        WHEN additional_type = 23
        THEN cbor.next_item(substring(cbor,2), 'hex')
        WHEN additional_type = ANY(ARRAY[0,1,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,24,25,26,27])
        THEN cbor.next_tag(substring(cbor,2+length_bytes), data_value, encode_binary_format)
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
        WHEN additional_type = 31
        THEN cbor.raise
        (
            'additional information 31 used with major type 6',
            NULL::json,
            NULL::cbor.next_state
        )
        ELSE cbor.raise
        (
            'not implemented',
            json_build_object
            (
                'major_type',
                6,
                'additional_type',
                additional_type
            ),
            NULL::cbor.next_state
        )
    END;
