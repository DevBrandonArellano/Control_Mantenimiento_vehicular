-- Comprueba roles, pertenencias y privilegios contra una base real
-- (.claude/rules/stack/database.md §1, Roles, Pruebas, y §4; docs/database/README.md §9.5).
-- Solo lee catálogos: no crea, cambia ni borra nada (tampoco objetos temporales); los
-- únicos ajustes son de la sesión (search_path y dos variables fleet_verify.*).
-- Lo normal es ejecutarlo con verify-roles.sh, que lo lanza en la base de la aplicación
-- (scope=app) y en template1 (scope=template).
--
-- Variables de psql:
--   scope              app (por defecto): clúster + base + privilegios de la base de la
--                      aplicación; template: solo lo que es de cada base (template1).
--   expect_test_role   off (por defecto, producción): fleet_test no debe existir;
--                      on (desarrollo y pruebas): fleet_test debe existir y ser correcto.
--
-- Cada comprobación imprime PASS o FAIL; si alguna falla, termina con error (psql sale con
-- código distinto de 0). Las comprobaciones que dependen de tablas de la Fase 3 se cumplen
-- trivialmente mientras esas tablas no existan y se vuelven efectivas cuando existen.
-- Las que necesitan las listas de tablas protegidas, de solo inserción y de columnas con
-- UPDATE (docs/database/integrity.md §5.1 y README.md §9.5) son de la prueba de
-- integración de privilegios de la Fase 3, no de este script.
--
-- Seguridad (CVE-2018-1058): se ejecuta como superusuario en bases cuyo esquema public es
-- de fleet_owner, que podría haber dejado allí operadores o funciones con el mismo nombre
-- que los de pg_catalog. Por eso: search_path fijo sin public (antes de cualquier
-- sentencia), funciones calificadas con pg_catalog, comparaciones entre tipos idénticos
-- (oid = oid, text = text) y operadores de arrays calificados (OPERATOR(pg_catalog.<@)).

\set ON_ERROR_STOP on
SET search_path = pg_catalog, pg_temp;
SET client_min_messages = notice;

\if :{?scope}
\else
\set scope app
\endif
\if :{?expect_test_role}
\else
\set expect_test_role off
\endif

SELECT pg_catalog.set_config('fleet_verify.scope', :'scope', false) AS verify_scope,
       pg_catalog.set_config('fleet_verify.expect_test_role', :'expect_test_role', false)
           AS verify_expect_test_role
\gset

DO $verify$
DECLARE
    v_scope constant text := pg_catalog.current_setting('fleet_verify.scope');
    v_expect_test_role constant boolean :=
        pg_catalog.current_setting('fleet_verify.expect_test_role')::boolean;
    -- OID de cada rol (NULL si no existe), para comparar oid = oid.
    v_owner constant oid := pg_catalog.to_regrole('fleet_owner')::oid;
    v_app constant oid := pg_catalog.to_regrole('fleet_app')::oid;
    v_writer constant oid := pg_catalog.to_regrole('fleet_odometer_writer')::oid;
    v_test constant oid := pg_catalog.to_regrole('fleet_test')::oid;
    v_public_grantee constant oid := 0;
    v_check record;
    v_total integer := 0;
    v_failures integer := 0;
BEGIN
    IF v_scope NOT IN ('app', 'template') THEN
        RAISE EXCEPTION 'verify-roles: scope debe ser app o template (recibido: %)', v_scope;
    END IF;
    IF v_owner IS NULL OR v_app IS NULL OR v_writer IS NULL THEN
        RAISE EXCEPTION 'verify-roles: FAIL faltan roles: fleet_owner, fleet_app y fleet_odometer_writer deben existir';
    END IF;

    RAISE NOTICE 'verify-roles: base %, scope %, rol de pruebas esperado: %',
        pg_catalog.current_database(), v_scope, v_expect_test_role;

    FOR v_check IN
        WITH
        ------------------------------------------------ valores esperados (una sola vez)
        -- Privilegios por defecto de fleet_owner en public (database.md §1, Tablas futuras).
        expected_default_acl (objtype, entry) AS (
            SELECT e.objtype,
                   pg_catalog.format('fleet_owner/public/%s/fleet_app:%s', e.objtype, e.privilege)
              FROM (VALUES ('r'::text, 'SELECT'::text), ('r', 'INSERT'), ('r', 'UPDATE'),
                           ('S', 'USAGE'), ('S', 'SELECT')) AS e (objtype, privilege)
        ),
        -- Privilegios de columna de fleet_odometer_writer (database.md §1, Roles). P5:
        -- is_confirmed solo es exigible si existe la columna; una columna de orden nueva
        -- cambia la regla.
        expected_writer_columns (entry, only_if_confirmation) AS (
            VALUES ('public.vehicles_vehicle.id:SELECT'::text, false),
                   ('public.vehicles_vehicle.current_odometer_km:UPDATE', false),
                   ('public.vehicles_odometer_reading.id:SELECT', false),
                   ('public.vehicles_odometer_reading.vehicle_id:SELECT', false),
                   ('public.vehicles_odometer_reading.reading_km:SELECT', false),
                   ('public.vehicles_odometer_reading.voided_at:SELECT', false),
                   ('public.vehicles_odometer_reading.is_confirmed:SELECT', true)
        ),
        confirmation_column AS (
            SELECT EXISTS (
                       SELECT FROM pg_catalog.pg_attribute AS a
                        WHERE a.attrelid = pg_catalog.to_regclass('public.vehicles_odometer_reading')::oid
                          AND a.attname = 'is_confirmed'
                          AND NOT a.attisdropped) AS present
        ),
        writer_expected AS (
            SELECT ARRAY(SELECT e.entry FROM expected_writer_columns AS e, confirmation_column AS c
                          WHERE NOT e.only_if_confirmation OR c.present) AS required,
                   ARRAY(SELECT e.entry FROM expected_writer_columns AS e) AS allowed
        ),
        ------------------------------------------------------------------ catálogos
        fleet_roles AS (
            SELECT r.rolname,
                   r.rolcanlogin,
                   r.rolinherit,
                   r.rolcreatedb,
                   (r.rolsuper OR r.rolcreaterole OR r.rolreplication OR r.rolbypassrls) AS elevated,
                   pg_catalog.format(
                       'LOGIN=%s SUPERUSER=%s CREATEDB=%s CREATEROLE=%s REPLICATION=%s BYPASSRLS=%s INHERIT=%s',
                       r.rolcanlogin, r.rolsuper, r.rolcreatedb, r.rolcreaterole,
                       r.rolreplication, r.rolbypassrls, r.rolinherit) AS attributes
              FROM pg_catalog.pg_roles AS r
             WHERE r.rolname IN ('fleet_owner', 'fleet_app', 'fleet_odometer_writer', 'fleet_test')
        ),
        memberships AS (
            SELECT DISTINCT m.roleid::regrole::text AS role_name,
                            m.member::regrole::text AS member_name
              FROM pg_catalog.pg_auth_members AS m
        ),
        role_sets AS (
            SELECT ARRAY(SELECT member_name FROM memberships
                          WHERE role_name = 'fleet_odometer_writer') AS writer_members,
                   ARRAY(SELECT member_name FROM memberships
                          WHERE role_name = 'fleet_owner') AS owner_members,
                   ARRAY(SELECT member_name FROM memberships
                          WHERE role_name = 'fleet_app') AS app_members,
                   ARRAY(SELECT role_name FROM memberships
                          WHERE member_name = 'fleet_owner') AS owner_memberships,
                   ARRAY(SELECT role_name FROM memberships
                          WHERE member_name = 'fleet_app') AS app_memberships,
                   ARRAY(SELECT role_name FROM memberships
                          WHERE member_name = 'fleet_odometer_writer') AS writer_memberships
        ),
        schema_acl AS (
            SELECT pg_catalog.format('%s:%s',
                       CASE WHEN a.grantee = v_public_grantee THEN 'PUBLIC'
                            ELSE a.grantee::regrole::text END,
                       a.privilege_type) AS entry,
                   a.is_grantable,
                   a.grantee = n.nspowner AS is_owner
              FROM pg_catalog.pg_namespace AS n
             CROSS JOIN LATERAL pg_catalog.aclexplode(n.nspacl) AS a
             WHERE n.nspname = 'public'
        ),
        default_acl AS (
            SELECT d.defaclrole AS role_oid,
                   COALESCE(n.nspname::text, '*') AS schema_name,
                   d.defaclobjtype::text AS objtype,
                   a.grantee,
                   pg_catalog.format('%s/%s/%s/%s:%s',
                       d.defaclrole::regrole,
                       COALESCE(n.nspname::text, '*'),
                       d.defaclobjtype,
                       CASE WHEN a.grantee = v_public_grantee THEN 'PUBLIC'
                            ELSE a.grantee::regrole::text END,
                       a.privilege_type) AS entry
              FROM pg_catalog.pg_default_acl AS d
              LEFT JOIN pg_catalog.pg_namespace AS n ON n.oid = d.defaclnamespace
             CROSS JOIN LATERAL pg_catalog.aclexplode(d.defaclacl) AS a
        ),
        -- Tablas, vistas y secuencias de public que no pertenecen a una extensión.
        public_relations AS (
            SELECT c.oid, c.relname, c.relkind, c.relowner, c.relacl
              FROM pg_catalog.pg_class AS c
              JOIN pg_catalog.pg_namespace AS n ON n.oid = c.relnamespace
             WHERE n.nspname = 'public'
               AND c.relkind IN ('r', 'p', 'v', 'm', 'f', 'S')
               AND NOT EXISTS (
                   SELECT FROM pg_catalog.pg_depend AS dep
                    WHERE dep.classid = 'pg_catalog.pg_class'::regclass::oid
                      AND dep.objid = c.oid
                      AND dep.deptype = 'e')
        ),
        public_functions AS (
            SELECT p.oid, p.proname, p.prosecdef, p.proowner, p.proconfig
              FROM pg_catalog.pg_proc AS p
              JOIN pg_catalog.pg_namespace AS n ON n.oid = p.pronamespace
             WHERE n.nspname = 'public'
               AND NOT EXISTS (
                   SELECT FROM pg_catalog.pg_depend AS dep
                    WHERE dep.classid = 'pg_catalog.pg_proc'::regclass::oid
                      AND dep.objid = p.oid
                      AND dep.deptype = 'e')
        ),
        apply_km_function AS (
            SELECT * FROM public_functions
             WHERE proname = 'vehicles_odometer_reading_apply_km_fn'
        ),
        writer_columns AS (
            SELECT pg_catalog.format('%s.%s.%s:%s', n.nspname, c.relname, a.attname,
                                     x.privilege_type) AS entry
              FROM pg_catalog.pg_attribute AS a
              JOIN pg_catalog.pg_class AS c ON c.oid = a.attrelid
              JOIN pg_catalog.pg_namespace AS n ON n.oid = c.relnamespace
             CROSS JOIN LATERAL pg_catalog.aclexplode(a.attacl) AS x
             WHERE x.grantee = v_writer
               AND NOT a.attisdropped
        ),
        app_database_acl AS (
            SELECT pg_catalog.format('%s:%s',
                       CASE WHEN a.grantee = v_public_grantee THEN 'PUBLIC'
                            ELSE a.grantee::regrole::text END,
                       a.privilege_type) AS entry
              FROM pg_catalog.pg_database AS d
             CROSS JOIN LATERAL pg_catalog.aclexplode(d.datacl) AS a
             WHERE d.datname = pg_catalog.current_database()
               AND a.grantee <> d.datdba
        ),
        checks (check_scope, check_name, ok, detail) AS (
            ---------------------------------------------------------------- clúster
            SELECT 'cluster', 'fleet_owner: LOGIN, NOINHERIT y sin CREATEDB ni atributos elevados',
                   rolcanlogin AND NOT rolinherit AND NOT rolcreatedb AND NOT elevated, attributes
              FROM fleet_roles WHERE rolname = 'fleet_owner'
            UNION ALL
            SELECT 'cluster', 'fleet_app: LOGIN, NOINHERIT y sin CREATEDB ni atributos elevados',
                   rolcanlogin AND NOT rolinherit AND NOT rolcreatedb AND NOT elevated, attributes
              FROM fleet_roles WHERE rolname = 'fleet_app'
            UNION ALL
            SELECT 'cluster', 'fleet_odometer_writer: NOLOGIN y sin CREATEDB ni atributos elevados',
                   NOT rolcanlogin AND NOT rolinherit AND NOT rolcreatedb AND NOT elevated, attributes
              FROM fleet_roles WHERE rolname = 'fleet_odometer_writer'
            UNION ALL
            SELECT 'cluster', 'fleet_odometer_writer: su único miembro directo es fleet_owner',
                   writer_members OPERATOR(pg_catalog.<@) ARRAY['fleet_owner']
                   AND ARRAY['fleet_owner'] OPERATOR(pg_catalog.<@) writer_members,
                   pg_catalog.format('miembros=%s', writer_members)
              FROM role_sets
            UNION ALL
            -- database.md §1: GRANT fleet_odometer_writer TO fleet_owner. Desde PostgreSQL 16,
            -- actuar como dueño de la función (DROP, REVOKE, CREATE OR REPLACE) exige heredar.
            SELECT 'cluster', 'fleet_owner puede SET ROLE fleet_odometer_writer y hereda sus privilegios (actúa como dueño de sus objetos)',
                   pg_catalog.pg_has_role('fleet_owner', 'fleet_odometer_writer', 'SET')
                   AND pg_catalog.pg_has_role('fleet_owner', 'fleet_odometer_writer', 'USAGE'),
                   NULL
            UNION ALL
            SELECT 'cluster', 'fleet_owner solo es miembro de fleet_odometer_writer',
                   owner_memberships OPERATOR(pg_catalog.<@) ARRAY['fleet_odometer_writer']
                   AND ARRAY['fleet_odometer_writer'] OPERATOR(pg_catalog.<@) owner_memberships,
                   pg_catalog.format('es miembro de=%s', owner_memberships)
              FROM role_sets
            UNION ALL
            SELECT 'cluster', 'fleet_app no es miembro de ningún rol',
                   pg_catalog.cardinality(app_memberships) = 0,
                   pg_catalog.format('es miembro de=%s', app_memberships)
              FROM role_sets
            UNION ALL
            SELECT 'cluster', 'fleet_app no es miembro (ni indirecto) de fleet_odometer_writer ni de fleet_owner: no puede SET ROLE a ellos',
                   NOT pg_catalog.pg_has_role('fleet_app', 'fleet_odometer_writer', 'MEMBER')
                   AND NOT pg_catalog.pg_has_role('fleet_app', 'fleet_owner', 'MEMBER'),
                   NULL
            UNION ALL
            SELECT 'cluster', 'fleet_odometer_writer no es miembro de ningún rol',
                   pg_catalog.cardinality(writer_memberships) = 0,
                   pg_catalog.format('es miembro de=%s', writer_memberships)
              FROM role_sets
            UNION ALL
            SELECT 'cluster', 'fleet_owner y fleet_app no tienen más miembros que fleet_test',
                   owner_members OPERATOR(pg_catalog.<@) ARRAY['fleet_test']
                   AND app_members OPERATOR(pg_catalog.<@) ARRAY['fleet_test'],
                   pg_catalog.format('miembros de fleet_owner=%s, de fleet_app=%s',
                                     owner_members, app_members)
              FROM role_sets
            UNION ALL
            -- Con ADMIN OPTION, un miembro podría conceder el rol a otros (p. ej. fleet_owner
            -- ampliaría los miembros de fleet_odometer_writer).
            SELECT 'cluster', 'ninguna pertenencia de los roles fleet_* tiene ADMIN OPTION',
                   offenders IS NULL, offenders
              FROM (SELECT pg_catalog.string_agg(
                               pg_catalog.format('%s -> %s', m.member::regrole, m.roleid::regrole),
                               ', ') AS offenders
                      FROM pg_catalog.pg_auth_members AS m
                     WHERE m.admin_option
                       AND (m.roleid IN (v_owner, v_app, v_writer, v_test)
                            OR m.member IN (v_owner, v_app, v_writer, v_test))) AS s
            UNION ALL
            SELECT 'cluster', 'ningún rol sin SUPERUSER tiene CREATEDB salvo fleet_test',
                   offenders IS NULL, offenders
              FROM (SELECT pg_catalog.string_agg(rolname::text, ', ') AS offenders
                      FROM pg_catalog.pg_roles
                     WHERE rolcreatedb AND NOT rolsuper AND rolname <> 'fleet_test') AS s
            UNION ALL
            SELECT 'cluster',
                   CASE WHEN v_expect_test_role
                        THEN 'fleet_test: existe, LOGIN, CREATEDB, NOINHERIT, sin atributos elevados'
                        ELSE 'fleet_test no existe (producción)' END,
                   CASE WHEN v_expect_test_role
                        THEN COALESCE((SELECT rolcanlogin AND rolcreatedb AND NOT rolinherit AND NOT elevated
                                         FROM fleet_roles WHERE rolname = 'fleet_test'), false)
                        ELSE v_test IS NULL END,
                   (SELECT attributes FROM fleet_roles WHERE rolname = 'fleet_test')
            UNION ALL
            SELECT 'cluster', 'fleet_test puede SET ROLE fleet_owner y fleet_app sin heredar sus privilegios',
                   CASE WHEN NOT v_expect_test_role THEN true
                        WHEN v_test IS NULL THEN false
                        ELSE pg_catalog.pg_has_role('fleet_test', 'fleet_owner', 'SET')
                             AND pg_catalog.pg_has_role('fleet_test', 'fleet_app', 'SET')
                             AND NOT pg_catalog.pg_has_role('fleet_test', 'fleet_owner', 'USAGE')
                             AND NOT pg_catalog.pg_has_role('fleet_test', 'fleet_app', 'USAGE') END,
                   CASE WHEN NOT v_expect_test_role THEN 'no aplica (producción)' END
            UNION ALL
            SELECT 'cluster', 'fleet_app y fleet_odometer_writer no son dueños de ninguna base',
                   NOT EXISTS (SELECT FROM pg_catalog.pg_database WHERE datdba IN (v_app, v_writer)),
                   NULL
            ---------------------------------------------------------------- cada base
            UNION ALL
            SELECT 'database', 'fleet_app no es dueño de ningún objeto',
                   NOT EXISTS (SELECT FROM pg_catalog.pg_class WHERE relowner = v_app)
                   AND NOT EXISTS (SELECT FROM pg_catalog.pg_proc WHERE proowner = v_app)
                   AND NOT EXISTS (SELECT FROM pg_catalog.pg_type WHERE typowner = v_app)
                   AND NOT EXISTS (SELECT FROM pg_catalog.pg_namespace WHERE nspowner = v_app)
                   AND NOT EXISTS (SELECT FROM pg_catalog.pg_extension WHERE extowner = v_app)
                   AND NOT EXISTS (SELECT FROM pg_catalog.pg_operator WHERE oprowner = v_app),
                   NULL
            UNION ALL
            SELECT 'database', 'fleet_odometer_writer no es dueño de nada salvo vehicles_odometer_reading_apply_km_fn',
                   NOT EXISTS (SELECT FROM pg_catalog.pg_class WHERE relowner = v_writer)
                   AND NOT EXISTS (SELECT FROM pg_catalog.pg_type WHERE typowner = v_writer)
                   AND NOT EXISTS (SELECT FROM pg_catalog.pg_namespace WHERE nspowner = v_writer)
                   AND NOT EXISTS (SELECT FROM pg_catalog.pg_extension WHERE extowner = v_writer)
                   AND NOT EXISTS (SELECT FROM pg_catalog.pg_operator WHERE oprowner = v_writer)
                   AND NOT EXISTS (
                       SELECT FROM pg_catalog.pg_proc AS p
                         JOIN pg_catalog.pg_namespace AS n ON n.oid = p.pronamespace
                        WHERE p.proowner = v_writer
                          AND NOT (n.nspname = 'public'
                                   AND p.proname = 'vehicles_odometer_reading_apply_km_fn')),
                   NULL
            UNION ALL
            SELECT 'database', 'extensión btree_gist instalada',
                   EXISTS (SELECT FROM pg_catalog.pg_extension WHERE extname = 'btree_gist'), NULL
            UNION ALL
            SELECT 'database', 'el esquema public pertenece a fleet_owner',
                   nspowner = v_owner, pg_catalog.format('dueño=%s', nspowner::regrole)
              FROM pg_catalog.pg_namespace WHERE nspname = 'public'
            UNION ALL
            SELECT 'database', 'privilegios de public: fleet_owner USAGE+CREATE; fleet_app y fleet_odometer_writer solo USAGE; PUBLIC nada',
                   actual OPERATOR(pg_catalog.<@) expected AND expected OPERATOR(pg_catalog.<@) actual,
                   pg_catalog.format('actual=%s', actual)
              FROM (SELECT ARRAY(SELECT entry FROM schema_acl) AS actual,
                           ARRAY['fleet_owner:USAGE', 'fleet_owner:CREATE',
                                 'fleet_app:USAGE', 'fleet_odometer_writer:USAGE'] AS expected) AS s
            UNION ALL
            SELECT 'database', 'nadie salvo el dueño puede conceder privilegios sobre public',
                   NOT EXISTS (SELECT FROM schema_acl WHERE is_grantable AND NOT is_owner), NULL
            UNION ALL
            SELECT 'database', 'fleet_app y fleet_odometer_writer no tienen CREATE en public',
                   NOT pg_catalog.has_schema_privilege('fleet_app', 'public', 'CREATE')
                   AND NOT pg_catalog.has_schema_privilege('fleet_odometer_writer', 'public', 'CREATE'),
                   NULL
            UNION ALL
            SELECT 'database', pg_catalog.format(
                       'privilegios por defecto de %s de fleet_owner en public: %s',
                       CASE t.objtype WHEN 'r' THEN 'tablas' ELSE 'secuencias' END,
                       CASE t.objtype WHEN 'r' THEN 'fleet_app SELECT, INSERT, UPDATE'
                                      ELSE 'fleet_app USAGE, SELECT' END),
                   actual OPERATOR(pg_catalog.<@) expected AND expected OPERATOR(pg_catalog.<@) actual,
                   pg_catalog.format('actual=%s', actual)
              FROM (SELECT o.objtype,
                           ARRAY(SELECT d.entry FROM default_acl AS d
                                  WHERE d.role_oid = v_owner AND d.schema_name = 'public'
                                    AND d.objtype = o.objtype) AS actual,
                           ARRAY(SELECT e.entry FROM expected_default_acl AS e
                                  WHERE e.objtype = o.objtype) AS expected
                      FROM (VALUES ('r'::text), ('S')) AS o (objtype)) AS t
            UNION ALL
            SELECT 'database', 'ningún otro privilegio por defecto para fleet_app, fleet_odometer_writer, fleet_test ni PUBLIC',
                   actual OPERATOR(pg_catalog.<@) expected,
                   pg_catalog.format('actual=%s', actual)
              FROM (SELECT ARRAY(SELECT entry FROM default_acl
                                  WHERE grantee IN (v_public_grantee, v_app, v_writer, v_test)) AS actual,
                           ARRAY(SELECT entry FROM expected_default_acl) AS expected) AS s
            UNION ALL
            -- Global (sin esquema): un privilegio por defecto por esquema no puede retirarlo.
            SELECT 'database', 'funciones nuevas de fleet_owner sin EXECUTE para PUBLIC (privilegio por defecto global)',
                   EXISTS (SELECT FROM pg_catalog.pg_default_acl AS d
                            WHERE d.defaclrole = v_owner
                              AND d.defaclnamespace = 0::oid
                              AND d.defaclobjtype = 'f'
                              AND NOT EXISTS (SELECT FROM pg_catalog.aclexplode(d.defaclacl) AS a
                                               WHERE a.grantee = v_public_grantee)),
                   NULL
            UNION ALL
            SELECT 'database', 'todas las tablas, vistas y secuencias de public pertenecen a fleet_owner',
                   offenders IS NULL, offenders
              FROM (SELECT pg_catalog.string_agg(
                               pg_catalog.format('%s (%s)', relname, relowner::regrole), ', ') AS offenders
                      FROM public_relations WHERE relowner <> v_owner) AS s
            UNION ALL
            SELECT 'database', 'fleet_app nunca tiene TRUNCATE, REFERENCES, TRIGGER ni MAINTAIN',
                   offenders IS NULL, offenders
              FROM (SELECT pg_catalog.string_agg(relname::text, ', ') AS offenders
                      FROM public_relations
                     WHERE relkind <> 'S'
                       AND (pg_catalog.has_table_privilege('fleet_app', oid, 'TRUNCATE')
                            OR pg_catalog.has_table_privilege('fleet_app', oid, 'REFERENCES')
                            OR pg_catalog.has_table_privilege('fleet_app', oid, 'TRIGGER')
                            OR pg_catalog.has_table_privilege('fleet_app', oid, 'MAINTAIN')
                            OR pg_catalog.has_any_column_privilege('fleet_app', oid, 'REFERENCES'))) AS s
            UNION ALL
            SELECT 'database', 'fleet_app tiene SELECT e INSERT en todas las tablas de public',
                   offenders IS NULL, offenders
              FROM (SELECT pg_catalog.string_agg(relname::text, ', ') AS offenders
                      FROM public_relations
                     WHERE relkind IN ('r', 'p')
                       AND NOT (pg_catalog.has_table_privilege('fleet_app', oid, 'SELECT')
                                AND pg_catalog.has_table_privilege('fleet_app', oid, 'INSERT'))) AS s
            UNION ALL
            SELECT 'database', 'fleet_app tiene USAGE y SELECT, y no UPDATE, en todas las secuencias de public',
                   offenders IS NULL, offenders
              FROM (SELECT pg_catalog.string_agg(relname::text, ', ') AS offenders
                      FROM public_relations
                     WHERE relkind = 'S'
                       AND (NOT pg_catalog.has_sequence_privilege('fleet_app', oid, 'USAGE')
                            OR NOT pg_catalog.has_sequence_privilege('fleet_app', oid, 'SELECT')
                            OR pg_catalog.has_sequence_privilege('fleet_app', oid, 'UPDATE'))) AS s
            UNION ALL
            SELECT 'database', 'PUBLIC no tiene privilegios sobre tablas, vistas ni secuencias de public',
                   offenders IS NULL, offenders
              FROM (SELECT pg_catalog.string_agg(DISTINCT r.relname::text, ', ') AS offenders
                      FROM public_relations AS r
                     CROSS JOIN LATERAL pg_catalog.aclexplode(r.relacl) AS a
                     WHERE a.grantee = v_public_grantee) AS s
            UNION ALL
            SELECT 'database', 'fleet_odometer_writer no tiene privilegios de tabla ni de secuencia',
                   offenders IS NULL, offenders
              FROM (SELECT pg_catalog.string_agg(DISTINCT c.oid::regclass::text, ', ') AS offenders
                      FROM pg_catalog.pg_class AS c
                     CROSS JOIN LATERAL pg_catalog.aclexplode(c.relacl) AS a
                     WHERE a.grantee = v_writer) AS s
            UNION ALL
            SELECT 'database', 'privilegios de columna de fleet_odometer_writer dentro de los de database.md §1',
                   actual OPERATOR(pg_catalog.<@) allowed,
                   pg_catalog.format('actual=%s', actual)
              FROM (SELECT ARRAY(SELECT entry FROM writer_columns) AS actual, allowed
                      FROM writer_expected) AS s
            UNION ALL
            SELECT 'database', 'con vehicles_odometer_reading_apply_km_fn creada, fleet_odometer_writer tiene todos sus privilegios de columna',
                   NOT EXISTS (SELECT FROM apply_km_function) OR required OPERATOR(pg_catalog.<@) actual,
                   CASE WHEN EXISTS (SELECT FROM apply_km_function)
                        THEN pg_catalog.format('actual=%s', actual)
                        ELSE 'función aún no creada (Fase 3)' END
              FROM (SELECT ARRAY(SELECT entry FROM writer_columns) AS actual, required
                      FROM writer_expected) AS s
            UNION ALL
            SELECT 'database', 'la única función SECURITY DEFINER de public es vehicles_odometer_reading_apply_km_fn',
                   offenders IS NULL, offenders
              FROM (SELECT pg_catalog.string_agg(proname::text, ', ') AS offenders
                      FROM public_functions
                     WHERE prosecdef AND proname <> 'vehicles_odometer_reading_apply_km_fn') AS s
            UNION ALL
            -- search_path se compara sin espacios ni comillas: no depende de cómo se escriba
            -- el SET en la migración.
            SELECT 'database', 'vehicles_odometer_reading_apply_km_fn: SECURITY DEFINER, dueño fleet_odometer_writer, search_path fijo y sin EXECUTE de fleet_app',
                   NOT EXISTS (SELECT FROM apply_km_function)
                   OR NOT EXISTS (
                       SELECT FROM apply_km_function AS f
                        WHERE NOT (f.prosecdef
                                   AND f.proowner = v_writer
                                   AND EXISTS (
                                       SELECT FROM pg_catalog.unnest(f.proconfig) AS c (setting)
                                        WHERE pg_catalog.translate(c.setting, ' "', '')
                                              = 'search_path=pg_catalog,public,pg_temp')
                                   AND NOT pg_catalog.has_function_privilege('fleet_app', f.oid, 'EXECUTE'))),
                   CASE WHEN NOT EXISTS (SELECT FROM apply_km_function)
                        THEN 'función aún no creada (Fase 3)' END
            ------------------------------------------------- base de la aplicación
            UNION ALL
            SELECT 'app', 'base de la aplicación: solo fleet_owner y fleet_app con CONNECT; PUBLIC nada',
                   actual OPERATOR(pg_catalog.<@) expected AND expected OPERATOR(pg_catalog.<@) actual,
                   pg_catalog.format('actual=%s', actual)
              FROM (SELECT ARRAY(SELECT entry FROM app_database_acl) AS actual,
                           ARRAY['fleet_owner:CONNECT', 'fleet_app:CONNECT'] AS expected) AS s
            UNION ALL
            SELECT 'app', 'fleet_app sin CREATE ni TEMPORARY en la base; fleet_odometer_writer sin CONNECT',
                   NOT pg_catalog.has_database_privilege('fleet_app', pg_catalog.current_database(), 'CREATE')
                   AND NOT pg_catalog.has_database_privilege('fleet_app', pg_catalog.current_database(), 'TEMPORARY')
                   AND NOT pg_catalog.has_database_privilege('fleet_odometer_writer', pg_catalog.current_database(), 'CONNECT'),
                   NULL
        )
        SELECT check_name, ok, detail
          FROM checks
         WHERE check_scope = 'database'
            OR (v_scope = 'app' AND check_scope IN ('cluster', 'app'))
    LOOP
        v_total := v_total + 1;
        IF v_check.ok IS TRUE THEN
            RAISE NOTICE 'PASS  %', v_check.check_name;
        ELSE
            v_failures := v_failures + 1;
            RAISE WARNING 'FAIL  % [%]', v_check.check_name, COALESCE(v_check.detail, 'sin detalle');
        END IF;
    END LOOP;

    IF v_failures > 0 THEN
        RAISE EXCEPTION 'verify-roles: % de % comprobaciones FAIL en %',
            v_failures, v_total, pg_catalog.current_database();
    END IF;
    RAISE NOTICE 'verify-roles: % de % comprobaciones PASS en %',
        v_total, v_total, pg_catalog.current_database();
END
$verify$;
