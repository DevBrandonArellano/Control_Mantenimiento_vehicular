-- Roles de la aplicación (.claude/rules/stack/database.md §1, Roles). Ámbito: clúster.
-- Lo ejecuta ../10-fleet-roles.sh como superusuario, en una sola transacción.
-- Idempotente: crea el rol si falta y, en cada ejecución, vuelve a fijar sus atributos,
-- su contraseña y sus pertenencias (corrige una deriva manual de atributos).
-- Este directorio no lo procesa docker-entrypoint.sh (solo lee el primer nivel).

\set ON_ERROR_STOP on

-- Las contraseñas viajan en ALTER ROLE: que ninguna sentencia de esta sesión quede en el
-- log del servidor ni en pg_stat_statements, tampoco si falla.
SET log_statement = 'none';
SET log_min_duration_statement = -1;
SET log_min_error_statement = 'panic';
SET pg_stat_statements.track_utility = off;

-- Se leen del entorno del proceso psql (no de la línea de órdenes, visible en ps).
\getenv fleet_owner_password FLEET_OWNER_PASSWORD
\getenv fleet_app_password FLEET_APP_PASSWORD

\if :{?fleet_owner_password}
\else
DO $$ BEGIN RAISE EXCEPTION 'fleet-initdb: falta FLEET_OWNER_PASSWORD'; END $$;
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
-- puntual migrate, infra.md §1). NOINHERIT: usa los privilegios de otro rol solo con
-- SET ROLE explícito.
ALTER ROLE fleet_owner WITH
    LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS NOINHERIT
    PASSWORD :'fleet_owner_password';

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

-- fleet_owner es el único miembro de fleet_odometer_writer: lo necesita para
-- ALTER FUNCTION ... OWNER TO fleet_odometer_writer (exige poder hacer SET ROLE a ese rol).
-- INHERIT FALSE: fleet_owner no hereda sus privilegios de columna sin SET ROLE.
GRANT fleet_odometer_writer TO fleet_owner WITH INHERIT FALSE, SET TRUE;
