CREATE OR REPLACE FUNCTION cbor.bytea_to_numeric(val BYTEA)
RETURNS NUMERIC
IMMUTABLE
STRICT
LANGUAGE SQL
BEGIN ATOMIC
WITH RECURSIVE w(i, n) AS
(
    -- seed: before reading any bytes, value is 0
    SELECT 0, 0::NUMERIC
    UNION ALL
    -- step: multiply by 256 and add next byte
    SELECT
        i + 1,
        n * 256 + get_byte(val, i)
    FROM w
    WHERE i < length(val)
)
-- result after consuming all bytes
SELECT n FROM w WHERE i = length(val);
END;
