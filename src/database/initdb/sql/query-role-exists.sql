-- Consulta de solo lectura que usa ../10-fleet-roles.sh: imprime t si existe el rol de la
-- variable de psql role_name y f si no. No cambia nada.

-- search_path fijo (CVE-2018-1058).
\ir session-base.sql

\if :{?role_name}
\else
DO $$ BEGIN RAISE EXCEPTION 'fleet-initdb: falta la variable role_name'; END $$;
\endif

SELECT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = :'role_name');
