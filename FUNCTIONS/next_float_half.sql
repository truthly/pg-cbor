CREATE OR REPLACE FUNCTION cbor.next_float_half(cbor BYTEA)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
-- https://tools.ietf.org/html/rfc7049#appendix-D
WITH
q1(half) AS
(
    VALUES
    (
        (get_byte(cbor,0) << 8) + get_byte(cbor,1)
    )
),
vars(half,sign,exp,mant) AS
(
    SELECT
        half,
        (half & x'8000'::INTEGER) != 0,
        (half >> 10) & x'1f'::INTEGER,
        half & x'3ff'::INTEGER
    FROM q1
)
SELECT
    CASE
        WHEN exp = 0 AND NOT sign
        THEN (substring(cbor,3), pg_catalog.to_jsonb(mant * 2^(-24)))::cbor.next_state
        WHEN exp = 0 AND sign
        THEN (substring(cbor,3), pg_catalog.to_jsonb(-(mant * 2^(-24))))::cbor.next_state
        WHEN exp != 31 AND NOT sign
        THEN (substring(cbor,3), pg_catalog.to_jsonb((mant + 1024) * 2^(exp-25)))::cbor.next_state
        WHEN exp != 31 AND sign
        THEN (substring(cbor,3), pg_catalog.to_jsonb(-((mant + 1024) * 2^(exp-25))))::cbor.next_state
        WHEN mant = 0
        THEN (substring(cbor,3), cbor.infinity_value(sign))::cbor.next_state
        ELSE (substring(cbor,3), cbor.nan_value())::cbor.next_state
    END
FROM vars;
END;
