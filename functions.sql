-- API functions
CREATE OR REPLACE FUNCTION api.login(left TEXT, right TEXT) RETURNS TEXT
AS
$$
BEGIN
	RETURN left;
END;
$$
LANGUAGE PLPGSQL;

-- user role foreign key enforcement
CREATE OR REPLACE FUNCTION basic_auth.check_role_exists() returns trigger as $$
BEGIN
	IF NOT EXISTS (SELECT 1 FROM pg_roles AS r WHERE r.rolname = new.role) THEN
		RAISE foreign_key_violation USING message = 'unknown database role:' || new.role;
		RETURN NULL;
	END IF;
	RETURN new;
END
$$ LANGUAGE plpgsql;

CREATE OR REPLACE CONSTRAINT TRIGGER ensure_user_role_exists
  AFTER INSERT OR UPDATE ON basic_auth.users
  FOR EACH ROW
  EXECUTE PROCEDURE basic_auth.check_role_exists();

-- Password storage
CREATE EXTENSION pgcrypto;

CREATE OR REPLACE FUNCTION basic_auth.encrypt_pass() RETURNS TRIGGER AS $$
BEGIN
	IF tg_op = 'INSERT' OR new.pass <> old.pass THEN
		new.pass = crypt(new.pass, gen_salt('bf'));
	END IF;
	RETURN new;
END
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER encrypt_pass
  BEFORE INSERT OR UPDATE ON basic_auth.users
  FOR EACH ROW
  EXECUTE PROCEDURE basic_auth.encrypt_pass();

-- check password
CREATE OR REPLACE FUNCTION
basic_auth.user_role(username TEXT, pass TEXT) RETURNS NAME
LANGUAGE plpgsql AS $$
BEGIN
	RETURN (
		SELECT role FROM basic_auth.users
		WHERE users.username = user_role.username
		AND users.pass = crypt(user_role.pass, users.pass)
	);
end;
$$;

--pthyon JSON Web Token Signer
CREATE OR REPLACE FUNCTION pyjwt(payload TEXT, secret TEXT) RETURNS TEXT as $$
	import /home/zach/.venvs/psql
$$ LANGUAGE plpython3u;

-- offer JSON Web Tokens
CREATE EXTENSION pgjwt;
CREATE OR REPLACE FUNCTION jwt_test(OUT token TEXT) AS $$
	SELECT public.sign(
		row_to_json(r), 'reallyGoodPassword'
	) AS token
	FROM ( 
		SELECT
			'my_role'::TEXT as role,
			extract(epoch from now())::integer + 300 AS exp
		) r;
	$$ LANGUAGE sql;
