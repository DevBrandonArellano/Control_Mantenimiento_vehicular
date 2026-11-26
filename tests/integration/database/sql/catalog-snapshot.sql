-- Instantánea de catálogos de TASK-008 (§Escenarios de prueba, "Instantánea de catálogos"),
-- para CA-2 (I-06, I-07, I-08, I-09) y CA-7 (I-17). Solo lee.
-- Variable de psql scope: app (clúster + base de la aplicación) o template (solo la base).
-- rolpassword no forma parte de la instantánea: las credenciales se comparan aparte, por
-- huella SHA-256 (harness.sh, password_fingerprint), y nunca se imprimen.
-- Cada línea empieza por su sección; el orden es determinista (COLLATE "C").

\set ON_ERROR_STOP on
SET search_path = pg_catalog, pg_temp;

\if :{?scope}
\else
\set scope app
\endif
SELECT :'scope' = 'app' AS include_cluster
\gset

\if :include_cluster
SELECT s.line FROM (
    SELECT pg_catalog.concat_ws('|', 'role', r.rolname, r.rolsuper, r.rolinherit,
               r.rolcreaterole, r.rolcreatedb, r.rolcanlogin, r.rolreplication, r.rolbypassrls,
               r.rolconnlimit, COALESCE(r.rolvaliduntil::text, 'NULL')) AS line
      FROM pg_catalog.pg_roles AS r) AS s
 ORDER BY s.line COLLATE "C";

SELECT s.line FROM (
    SELECT pg_catalog.concat_ws('|', 'member', m.roleid::pg_catalog.regrole,
               m.member::pg_catalog.regrole, m.grantor::pg_catalog.regrole,
               m.admin_option, m.inherit_option, m.set_option) AS line
      FROM pg_catalog.pg_auth_members AS m) AS s
 ORDER BY s.line COLLATE "C";

SELECT s.line FROM (
    SELECT pg_catalog.concat_ws('|', 'database', d.datname, d.datdba::pg_catalog.regrole,
               d.datallowconn, d.datistemplate,
               CASE WHEN d.datacl IS NULL THEN 'NULL'
                    ELSE COALESCE((SELECT pg_catalog.string_agg(x::text, ',' ORDER BY x::text COLLATE "C")
                                     FROM pg_catalog.unnest(d.datacl) AS x), '') END) AS line
      FROM pg_catalog.pg_database AS d) AS s
 ORDER BY s.line COLLATE "C";
\endif

SELECT pg_catalog.concat_ws('|', 'schema', pg_catalog.current_database(),
           n.nspowner::pg_catalog.regrole,
           CASE WHEN n.nspacl IS NULL THEN 'NULL'
                ELSE COALESCE((SELECT pg_catalog.string_agg(x::text, ',' ORDER BY x::text COLLATE "C")
                                 FROM pg_catalog.unnest(n.nspacl) AS x), '') END)
  FROM pg_catalog.pg_namespace AS n
 WHERE n.nspname = 'public';

SELECT s.line FROM (
    SELECT pg_catalog.concat_ws('|', 'default_acl', pg_catalog.current_database(),
               d.defaclrole::pg_catalog.regrole, COALESCE(n.nspname::text, '*'), d.defaclobjtype,
               COALESCE((SELECT pg_catalog.string_agg(x::text, ',' ORDER BY x::text COLLATE "C")
                           FROM pg_catalog.unnest(d.defaclacl) AS x), '')) AS line
      FROM pg_catalog.pg_default_acl AS d
      LEFT JOIN pg_catalog.pg_namespace AS n ON n.oid = d.defaclnamespace) AS s
 ORDER BY s.line COLLATE "C";

SELECT s.line FROM (
    SELECT pg_catalog.concat_ws('|', 'extension', pg_catalog.current_database(), e.extname,
               e.extversion, e.extnamespace::pg_catalog.regnamespace,
               e.extowner::pg_catalog.regrole) AS line
      FROM pg_catalog.pg_extension AS e) AS s
 ORDER BY s.line COLLATE "C";

SELECT pg_catalog.concat_ws('|', 'public_objects', pg_catalog.current_database(),
           (SELECT pg_catalog.count(*) FROM pg_catalog.pg_class AS c
              JOIN pg_catalog.pg_namespace AS n ON n.oid = c.relnamespace
             WHERE n.nspname = 'public'),
           (SELECT pg_catalog.count(*) FROM pg_catalog.pg_proc AS p
              JOIN pg_catalog.pg_namespace AS n ON n.oid = p.pronamespace
             WHERE n.nspname = 'public'));
