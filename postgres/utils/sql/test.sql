CREATE OR REPLACE FUNCTION fn_test(a smallint, b integer)
RETURNS integer
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN a + b;
END;
$$;
