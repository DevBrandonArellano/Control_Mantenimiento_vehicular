-- Roles de la aplicación (.claude/rules/stack/database.md §1, Roles). Ámbito: clúster.
-- Lo ejecuta ../10-fleet-roles.sh como superusuario, en una sola transacción.
-- Idempotente: crea el rol si falta y, en cada ejecución, vuelve a fijar sus atributos,
-- su credencial y sus pertenencias (corrige una deriva manual de atributos).
-- Este directorio no lo procesa docker-entrypoint.sh (solo lee el primer nivel).

-- search_path fijo, sin registro de sentencias y password_encryption = scram-sha-256.
\ir session-secrets.sql

-- Se leen del entorno del proceso psql (no de la línea de órdenes, visible en ps).
-- fleet_owner: solo su verificador SCRAM; la contraseña en claro solo la tiene el servicio
-- migrate (database.md §1 e infra.md §1). ../10-fleet-roles.sh ya validó su formato.
\getenv fleet_owner_password_scram FLEET_OWNER_PASSWORD_SCRAM
\getenv fleet_app_password FLEET_APP_PASSWORD

\if :{?fleet_owner_password_scram}
\else
DO $$ BEGIN RAISE EXCEPTION 'fleet-initdb: falta FLEET_OWNER_PASSWORD_SCRAM'; END $$;
\endif
\if :{?fleet_app_password}
\else
DO $$ BEGIN RAISE EXCEPTION 'fleet-initdb: falta FLEET_APP_PASSWORD'; END $$;
\endif

DO $$
BEGIN
    -- Se crean sin LOGIN; los atributos definitivos se fijan abajo en cada ejecución.
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'fleet_owner') THEN
        CREATE ROLE fleet_owner NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'fleet_app') THEN
        CREATE ROLE fleet_app NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'fleet_odometer_writer') THEN
        CREATE ROLE fleet_odometer_writer NOLOGIN;
    END IF;
END
$$;

-- Propietario del esquema y de todas las tablas; solo lo usan las migraciones (servicio
-- puntual migrate, infra.md §1). NOINHERIT: es el valor por defecto de sus pertenencias
-- nuevas; la única que tiene la fija abajo de forma explícita.
ALTER ROLE fleet_owner WITH
    LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS NOINHERIT
    PASSWORD :'fleet_owner_password_scram';

-- Si el texto no fuera un verificador que PostgreSQL reconoce, lo trataría como una
-- contraseña en claro y guardaría su hash sin avisar: el rol quedaría con una credencial
-- que migrate no conoce. Se comprueba que se guardó tal cual (el resultado no se imprime).
SELECT a.rolpassword = :'fleet_owner_password_scram' AS fleet_owner_verifier_stored
  FROM pg_catalog.pg_authid AS a
 WHERE a.rolname = 'fleet_owner'
\gset
\if :fleet_owner_verifier_stored
\else
DO $$ BEGIN RAISE EXCEPTION 'fleet-initdb: FLEET_OWNER_PASSWORD_SCRAM no es un verificador SCRAM-SHA-256 que PostgreSQL acepte'; END $$;
\endif

-- Rol de ejecución de backend, worker y scheduler. No posee objetos ni es miembro de
-- ningún rol; sus privilegios son explícitos (04-schema-privileges.sql y migraciones).
ALTER ROLE fleet_app WITH
    LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS NOINHERIT
    PASSWORD :'fleet_app_password';

-- Dueño de la única función SECURITY DEFINER (vehicles_odometer_reading_apply_km_fn).
-- Nadie inicia sesión con él.
ALTER ROLE fleet_odometer_writer WITH
    NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS NOINHERIT
    PASSWORD NULL;

-- fleet_owner es el único miembro de fleet_odometer_writer (database.md §1: GRANT
-- fleet_odometer_writer TO fleet_owner). Lo necesita para:
--   - ALTER FUNCTION ... OWNER TO fleet_odometer_writer (exige SET sobre ese rol);
--   - actuar como dueño de esa función después (DROP FUNCTION del reverse_sql, REVOKE
--     EXECUTE, CREATE OR REPLACE): desde PostgreSQL 16 la propiedad exige heredar.
-- INHERIT TRUE explícito: como fleet_owner es NOINHERIT, sin él la pertenencia nacería sin
-- herencia, y repetir el GRANT corrige una pertenencia creada antes con INHERIT FALSE.
-- Heredar no amplía nada: los privilegios de columna de fleet_odometer_writer son un
-- subconjunto de los que fleet_owner ya tiene como dueño de las tablas.
GRANT fleet_odometer_writer TO fleet_owner WITH INHERIT TRUE, SET TRUE;
