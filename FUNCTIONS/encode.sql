CREATE OR REPLACE FUNCTION cbor.encode
(
    data BYTEA,
    format TEXT
)
RETURNS TEXT
IMMUTABLE
STRICT
RETURN
CASE encode.format
    WHEN 'base64url' THEN translate(trim(trailing '=' from replace(pg_catalog.encode(encode.data,'base64'),E'\n','')),'+/','-_')
    ELSE pg_catalog.encode(encode.data,encode.format)
END;
