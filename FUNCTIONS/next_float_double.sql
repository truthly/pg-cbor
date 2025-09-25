CREATE OR REPLACE FUNCTION cbor.next_float_double(cbor BYTEA)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
/*
0000000001111111111222222222233333333334444444444555555555566666
1234567890123456789012345678901234567890123456789012345678901234
seeeeeeeeeeeffffffffffffffffffffffffffffffffffffffffffffffffffff
^-sign (1 bit)
 ^-exponent (11 bits)
            ^-fraction (52 bits)
*/
WITH
q1(double) AS 
(
    VALUES
    (
        get_byte(cbor,0)::bit(8) ||
        get_byte(cbor,1)::bit(8) ||
        get_byte(cbor,2)::bit(8) ||
        get_byte(cbor,3)::bit(8) ||
        get_byte(cbor,4)::bit(8) ||
        get_byte(cbor,5)::bit(8) ||
        get_byte(cbor,6)::bit(8) ||
        get_byte(cbor,7)::bit(8)
    )
),
q2(double,sign,exponent,fraction) AS
(
    SELECT
        *,
        get_bit(double, 0)::integer::boolean,
        substring(double from 2 for 11)::integer,
        substring(double from 13 for 52)::bigint
    FROM q1
),
vars(double,sign,exponent,fraction,frac) AS
(
    SELECT
        *,
        (fraction | (1::bigint << 52))::float8 / (2::bigint << 52)::float8
    FROM q2
)
SELECT
    CASE
        WHEN exponent = b'11111111111'::integer
        THEN
            CASE
                WHEN fraction = b'0000000000000000000000000000000000000000000000000000'::bigint
                THEN (substring(cbor,9), cbor.infinity_value(sign))::cbor.next_state
                ELSE (substring(cbor,9), cbor.nan_value())::cbor.next_state
            END
        ELSE
            (
                substring(cbor,9),
                pg_catalog.to_jsonb
                (
                    CASE
                        WHEN sign
                        THEN -(frac * 2::float8^(exponent-1022))
                        ELSE (frac * 2::float8^(exponent-1022))
                    END
                )
            )::cbor.next_state
    END
FROM vars;
END;
