CREATE OR REPLACE FUNCTION cbor.decode
(
    string TEXT,
    format TEXT
)
RETURNS BYTEA
IMMUTABLE
STRICT
RETURN
CASE decode.format
    WHEN 'base64url' THEN pg_catalog.decode(rpad(translate(decode.string,'-_','+/'),length(decode.string) + (4 - length(decode.string) % 4) % 4, '='),'base64')
    ELSE pg_catalog.decode(decode.string,decode.format)
END;
