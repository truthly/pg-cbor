CREATE OR REPLACE FUNCTION cbor.next_item
(
  cbor BYTEA,
  encode_binary_format TEXT
)
RETURNS cbor.next_state
IMMUTABLE
RETURN NULL::cbor.next_state;

CREATE OR REPLACE FUNCTION cbor.next_tag
(
    cbor BYTEA,
    tag_number NUMERIC,
    encode_binary_format TEXT
)
RETURNS cbor.next_state
IMMUTABLE
RETURN NULL::cbor.next_state;
