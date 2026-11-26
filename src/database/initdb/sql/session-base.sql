-- Ajustes comunes de toda sesión de ../10-fleet-roles.sh (se incluye con \ir; no se
-- ejecuta sola). Todas las sesiones son de superusuario.
--
-- search_path fijo y sin public (CVE-2018-1058): public pertenece a fleet_owner en la base
-- de la aplicación y en template1, así que al repetir el script un rol no superusuario
-- podría haber dejado allí operadores o funciones que el superusuario resolvería antes que
-- los de pg_catalog. pg_temp, al final, solo lo puede crear la propia sesión.

\set ON_ERROR_STOP on

SET search_path = pg_catalog, pg_temp;
