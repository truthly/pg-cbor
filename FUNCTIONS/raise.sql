CREATE OR REPLACE FUNCTION cbor.raise
(
  message TEXT,
  debug JSON,
  dummy_return_value ANYELEMENT
)
RETURNS ANYELEMENT
LANGUAGE plpgsql
AS $$
BEGIN
IF debug IS NOT NULL THEN
  RAISE '% %', message, debug;
ELSE
  RAISE '%', message;
END IF;
END;
$$;
