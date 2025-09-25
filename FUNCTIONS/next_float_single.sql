CREATE OR REPLACE FUNCTION cbor.next_float_single(cbor BYTEA)
RETURNS cbor.next_state
IMMUTABLE
BEGIN ATOMIC
/*
00000000011111111112222222222333
12345678901234567890123456789012
seeeeeeeefffffffffffffffffffffff
^-sign (1 bit)
 ^-exponent (8 bits)
         ^-fraction (23 bits)
*/
WITH
q1(single) AS
(
    VALUES
    (
        get_byte(cbor,0)::BIT(8) ||
        get_byte(cbor,1)::BIT(8) ||
        get_byte(cbor,2)::BIT(8) ||
        get_byte(cbor,3)::BIT(8)
    )
),
q2(sign,exponent,fraction) AS
(
    SELECT
        get_bit(single, 0)::INTEGER::BOOLEAN,
        substring(single from 2 for 8)::INTEGER,
        substring(single from 10 for 23)::INTEGER
    FROM q1
),
vars(sign,exponent,fraction,frac) AS
(
    SELECT
        *,
        (fraction | (1::INTEGER << 23))::FLOAT8 / (2::INTEGER << 23)::FLOAT8
    FROM q2
)
SELECT
    CASE
        WHEN exponent = b'11111111'::INTEGER
        THEN
            CASE
                WHEN fraction = b'00000000000000000000000'::INTEGER
                THEN (substring(cbor,5), cbor.infinity_value(sign))::cbor.next_state
                ELSE (substring(cbor,5), cbor.nan_value())::cbor.next_state
            END
        ELSE
        CASE
            WHEN sign
            THEN (substring(cbor,5), pg_catalog.to_jsonb(-(frac * 2::FLOAT8^(exponent-126))))::cbor.next_state
            ELSE (substring(cbor,5), pg_catalog.to_jsonb(frac * 2::FLOAT8^(exponent-126)))::cbor.next_state
        END
    END
FROM vars;
END;
