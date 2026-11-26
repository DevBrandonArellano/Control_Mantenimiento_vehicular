-- Privilegios sobre la base de la aplicación (denegar por defecto). Ámbito: la base cuyo
-- nombre llega en la variable de psql app_database (la fija ../10-fleet-roles.sh con
-- POSTGRES_DB, que nunca es postgres ni una plantilla). Requiere 01-roles.sql. Idempotente.
--
-- Por defecto PUBLIC tiene CONNECT y TEMPORARY en toda base nueva. Aquí solo se conecta
-- quien lo necesita y nadie de la aplicación crea objetos temporales: así el esquema
-- pg_temp de una sesión de fleet_app no puede existir (defensa adicional a la de
-- search_path de la función SECURITY DEFINER). fleet_owner no recibe CREATE en la base:
-- las migraciones crean objetos en public, del que es propietario; no crean esquemas.
-- Las bases test_* (desarrollo y pruebas) no heredan esto: los privilegios de base no se
-- copian de la plantilla (docs/database/README.md §9.5).

-- search_path fijo (CVE-2018-1058).
\ir session-base.sql

\if :{?app_database}
\else
DO $$ BEGIN RAISE EXCEPTION 'fleet-initdb: falta la variable app_database'; END $$;
\endif

REVOKE ALL ON DATABASE :"app_database" FROM PUBLIC;
GRANT CONNECT ON DATABASE :"app_database" TO fleet_owner, fleet_app;
