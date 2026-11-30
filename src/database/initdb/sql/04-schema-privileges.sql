-- Extensiones, propietario del esquema public y privilegios por defecto
-- (.claude/rules/stack/database.md §1, Roles: "Propietario del esquema" y "Tablas futuras").
-- Ámbito: la base a la que se conecta psql. ../10-fleet-roles.sh lo ejecuta en la base de
-- la aplicación Y en template1, porque extensiones, propietario y privilegios por defecto
-- son de cada base y las bases test_* se copian de template1. Requiere 01-roles.sql.
-- Idempotente.

-- search_path fijo (CVE-2018-1058): al repetirse, public ya es de fleet_owner.
\ir session-base.sql

-- btree_gist: restricciones de exclusión con "=" sobre bigint (asignaciones, montajes,
-- enganches). La primera migración que la use la declara además (CREATE EXTENSION IF NOT
-- EXISTS); como ya existe, esa sentencia no exige privilegios.
-- Solo se crea si ningún rol sin SUPERUSER puede crear objetos en public, que es el estado
-- de la primera inicialización (public de pg_database_owner y base de un superusuario).
-- Al repetir, public ya es de fleet_owner: el script de la extensión correría como
-- superusuario en un esquema donde fleet_owner pudo dejar funciones u operadores que lo
-- suplanten (CVE-2018-1058). Si entonces falta, se detiene sin crearla (ISSUE-062).
-- has_schema_privilege cuenta propiedad, pertenencias heredadas y lo concedido a PUBLIC;
-- pg_database_owner se excluye porque su único miembro, el dueño de la base, ya se evalúa.
DO $btree_gist$
DECLARE
    v_public_creators text;
BEGIN
    IF EXISTS (SELECT FROM pg_catalog.pg_extension WHERE extname = 'btree_gist') THEN
        RETURN;
    END IF;

    SELECT pg_catalog.string_agg(r.rolname, ', ' ORDER BY r.rolname)
      INTO v_public_creators
      FROM pg_catalog.pg_roles AS r
     WHERE NOT r.rolsuper
       AND r.rolname <> 'pg_database_owner'
       AND pg_catalog.has_schema_privilege(r.oid, 'public', 'CREATE');

    IF v_public_creators IS NOT NULL THEN
        RAISE EXCEPTION 'fleet-initdb: falta la extensión btree_gist en la base % y no se crea al repetir: roles sin SUPERUSER pueden crear objetos en public (%)',
                pg_catalog.current_database(), v_public_creators
            USING ERRCODE = 'object_not_in_prerequisite_state',
                  HINT = 'Revisa que public no contenga funciones, operadores ni tipos ajenos y crea la extensión a mano como superusuario (operación manual, fuera de este script).';
    END IF;

    CREATE EXTENSION btree_gist WITH SCHEMA public;
END
$btree_gist$;

-- Desde PostgreSQL 15 public pertenece a pg_database_owner. Las migraciones (SET ROLE
-- fleet_owner) crean en él tablas, funciones y disparadores, y hacen el GRANT CREATE
-- temporal a fleet_odometer_writer (tipo 3), que solo puede conceder el propietario.
ALTER SCHEMA public OWNER TO fleet_owner;

-- Privilegios explícitos: PUBLIC conservaba USAGE tras el cambio de propietario.
-- fleet_app y fleet_odometer_writer: solo USAGE, nunca CREATE.
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO fleet_app, fleet_odometer_writer;

-- Tablas y secuencias que cree fleet_owner en public. Nunca DELETE, TRUNCATE, REFERENCES,
-- TRIGGER ni MAINTAIN por defecto: el DELETE de las tablas no protegidas, la retirada de
-- UPDATE en las de solo inserción y el UPDATE por columnas de vehicles_vehicle y
-- vehicles_odometer_reading los fija la migración que crea cada tabla (Fase 3).
ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner IN SCHEMA public
    GRANT SELECT, INSERT, UPDATE ON TABLES TO fleet_app;
ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner IN SCHEMA public
    GRANT USAGE, SELECT ON SEQUENCES TO fleet_app;

-- Funciones que cree fleet_owner: sin EXECUTE para PUBLIC (denegar por defecto). Ningún
-- rol de la aplicación llama funciones de public; las de disparador se ejecutan igual,
-- porque PostgreSQL solo comprueba EXECUTE al crear el disparador. Va sin IN SCHEMA: un
-- privilegio por defecto por esquema solo puede añadir a los globales, no retirarlos.
ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner
    REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
