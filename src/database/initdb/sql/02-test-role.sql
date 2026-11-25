-- Rol de pruebas (.claude/rules/stack/database.md §1, Roles, Pruebas). Ámbito: clúster.
-- SOLO desarrollo y pruebas: ../10-fleet-roles.sh lo ejecuta únicamente si recibe
-- FLEET_TEST_PASSWORD, que solo pasa compose.override.yaml. En producción no existe y
-- ningún rol de la aplicación tiene CREATEDB.
-- Requiere 01-roles.sql. Idempotente.
--
-- Uso: pytest-django inicia sesión con fleet_test, que crea y borra las bases test_*
-- (CREATEDB; se copian de template1). En cada conexión a una base test_* la configuración
-- de pruebas ejecuta SET ROLE fleet_owner, para que las migraciones creen los objetos con
-- el mismo propietario que en producción; las pruebas de privilegios usan SET ROLE fleet_app.
-- NOINHERIT y pertenencias con INHERIT FALSE: sin SET ROLE, fleet_test no tiene los
-- privilegios de fleet_owner ni de fleet_app.

\set ON_ERROR_STOP on

SET log_statement = 'none';
SET log_min_duration_statement = -1;
SET log_min_error_statement = 'panic';
SET pg_stat_statements.track_utility = off;

\getenv fleet_test_password FLEET_TEST_PASSWORD

\if :{?fleet_test_password}
\else
DO $$ BEGIN RAISE EXCEPTION 'fleet-initdb: falta FLEET_TEST_PASSWORD'; END $$;
\endif

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'fleet_test') THEN
        CREATE ROLE fleet_test NOLOGIN;
    END IF;
END
$$;

ALTER ROLE fleet_test WITH
    LOGIN NOSUPERUSER CREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS NOINHERIT
    PASSWORD :'fleet_test_password';

GRANT fleet_owner TO fleet_test WITH INHERIT FALSE, SET TRUE;
GRANT fleet_app TO fleet_test WITH INHERIT FALSE, SET TRUE;
