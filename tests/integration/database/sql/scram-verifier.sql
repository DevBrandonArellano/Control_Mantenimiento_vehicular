-- Calcula el verificador SCRAM-SHA-256 que PostgreSQL guardaría para la contraseña de la
-- variable de entorno FLEET_IT_SCRAM_SOURCE (datos de prueba V_OK: "leyendo rolpassword de
-- un rol desechable en un PostgreSQL efímero aparte"). Se ejecuta en el contenedor de
-- referencia del arnés, nunca en un clúster bajo prueba, y se deshace: no queda ningún rol.
-- Imprime solo el verificador; el arnés no lo muestra.

\set ON_ERROR_STOP on
SET search_path = pg_catalog, pg_temp;

\getenv source_password FLEET_IT_SCRAM_SOURCE
\if :{?source_password}
\else
DO $$ BEGIN RAISE EXCEPTION 'scram-verifier: falta FLEET_IT_SCRAM_SOURCE'; END $$;
\endif

SET log_statement = 'none';
SET log_min_error_statement = 'panic';
SET password_encryption = 'scram-sha-256';

BEGIN;
CREATE ROLE fleet_it_scram_probe NOLOGIN PASSWORD :'source_password';
SELECT a.rolpassword FROM pg_catalog.pg_authid AS a WHERE a.rolname = 'fleet_it_scram_probe';
ROLLBACK;
