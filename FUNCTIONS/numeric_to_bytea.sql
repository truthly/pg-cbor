CREATE OR REPLACE FUNCTION cbor.numeric_to_bytea(n NUMERIC)
RETURNS BYTEA
IMMUTABLE
STRICT
LANGUAGE SQL
BEGIN ATOMIC
WITH RECURSIVE w(n, b) AS
(
    -- seed
    SELECT n, '\x'::BYTEA
    UNION ALL
    -- peel off least-significant byte and prepend it
    SELECT
        (n - ((n % 256)::INTEGER)) / 256,
        set_byte('\x00'::BYTEA || b, 0, (n % 256)::INTEGER)
    FROM w
    WHERE n > 0
)
SELECT b FROM w WHERE n = 0;
END;
