-- Ajustes de las sesiones que manejan contraseñas o verificadores (se incluye con \ir;
-- no se ejecuta sola). Ninguna sentencia de la sesión debe quedar en el log del servidor
-- ni en pg_stat_statements: tampoco si falla, ni por muestreo de sentencias o de
-- transacciones. Son ajustes de sesión (SUSET): no cambian la configuración del servidor.

\ir session-base.sql

SET log_statement = 'none';
SET log_min_duration_statement = -1;
SET log_min_duration_sample = -1;
SET log_transaction_sample_rate = 0;
SET log_min_error_statement = 'panic';
SET pg_stat_statements.track_utility = off;

-- Una configuración heredada con md5 no debe guardar un hash débil de las contraseñas en
-- claro (fleet_app, fleet_test). El verificador SCRAM de fleet_owner se guarda tal cual.
SET password_encryption = 'scram-sha-256';
