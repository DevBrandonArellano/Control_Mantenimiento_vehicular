<!-- capturado por capture-report.sh · 2026-11-25 02:57:39 · evento=PostToolUse · agent_id=ae871a6f47afa268d -->
## Segunda revisión de seguridad de TASK-001 (diff 79096de..20b1b9f)

Los tres MAJOR quedan resueltos y la corrección no introduce ningún BLOCKER ni MAJOR. Quedan 4 MINOR nuevos, todos de endurecimiento.

No pongo APROBADO por un solo motivo: `security_scan` sigue en `NOT_CONFIGURED`, y mi rol me impide aprobar sin ese criterio salvo exención del usuario. Por eso el veredicto es **BLOQUEADO**. Esto no impide VERIFIED, porque `risk_policy.R3.docs` exige solo `implementation` y `documentation`, y los informes de code-reviewer, documentation-engineer y software-architect; mi informe no está en esa lista. Si el usuario aprueba la exención, el veredicto pasa a APROBADO sin otro cambio.

### Estado de los MAJOR
- **ISSUE-015 (XSS almacenado por los adjuntos): RESUELTO.**
  - En el backend (`backend.md:80-85`):
    - Hay una lista permitida de tipos; SVG y HTML quedan siempre fuera.
    - El tipo se detecta por los primeros bytes del archivo, y si no coincide con la extensión o con el tipo declarado, se rechaza.
    - Las imágenes se recodifican con Pillow, con un límite de píxeles (`MAX_IMAGE_PIXELS`) y el aviso de bomba de descompresión tratado como error.
    - Se guarda el tipo validado. La descarga pasa por el registro padre con el selector acotado al usuario, y el `storage_key` no se expone.
    - La respuesta fija `Content-Type` desde el tipo guardado y `Content-Disposition` (en línea solo para imágenes).
  - En nginx (`infra.md:65-69`): `types {}` y `default_type application/octet-stream`, `nosniff`, `CSP: sandbox; default-src 'none'`, `no-store`. Advierte de que `add_header` no se hereda e incluye una prueba en la Fase 2 con HTML y SVG disfrazados de imagen.
- **ISSUE-016 (cabeceras HTTP de seguridad): RESUELTO.**
  - La CSP de la SPA no lleva `unsafe-inline` ni `unsafe-eval` e incluye `frame-ancestors 'none'`, `object-src 'none'` y `base-uri` (`infra.md:70-74`).
  - También fija `nosniff`, `X-Frame-Options`, `Referrer-Policy`, COOP, `Permissions-Policy` y HSTS, con `always` y una sola vez por respuesta.
  - Django usa su CSP nativa (`SECURE_CSP` y `ContentSecurityPolicyMiddleware`), restrictiva para la API, con `csp_override` para el admin y los ajustes de `SecurityMiddleware` (`backend.md:21`).
- **ISSUE-017 (roles de la base, TRUNCATE y credencial del propietario): RESUELTO.**
  - Roles `fleet_owner` y `fleet_app` sin privilegios de superusuario. El rol de ejecución recibe privilegios explícitos: nunca `TRUNCATE`, `REFERENCES` ni `TRIGGER`, y en la auditoría solo `INSERT` y `SELECT` (`database.md:32-37`).
  - Se añaden `ALTER DEFAULT PRIVILEGES` para las tablas futuras y una prueba con `has_table_privilege`. `CREATEDB` queda solo para el rol de pruebas, definido en el archivo de desarrollo.
  - El anti-TRUNCATE va integrado en los tipos 1 y 2: una función y dos disparadores, uno por fila y otro por sentencia. Las funciones son `SECURITY INVOKER` con `search_path` fijo (`database.md:44-54`).
  - La credencial del propietario solo la recibe el servicio puntual `migrate` (perfil `ops`), nunca `backend`, `worker` ni `scheduler` (`infra.md:33-37`).
  - El propietario puede desactivar los disparadores, pero eso queda reconocido y acotado por la custodia de su credencial.

### MINOR de la primera revisión
Todos quedan atendidos:
- X-Forwarded-For y X-Forwarded-Proto: se sobrescriben en nginx.
- Inicio de sesión: CSRF explícito, caducidad absoluta y caché compartida para el límite de intentos.
- Clave de idempotencia acotada al actor y `storage_key` generado por el servidor.
- Descarga a través del registro padre.
- Funciones de los disparadores con `SECURITY INVOKER` y `search_path` fijo.
- gitleaks también sobre el historial de la rama.
- Imágenes fijadas por versión de parche y digest.
- Celery solo con JSON, red interna sin salida y usuarios ACL de Redis.
- Endpoint de salud sin datos internos.
- Tensiones con la LOPDP registradas sin decidir (`ARCHITECTURE.md:431-441`).

### Cambios que pediste comprobar
- **Excepción de FK hacia `AUTH_USER_MODEL` (`ARCHITECTURE.md:189-197`, `database.md:88`):** es aceptable para la seguridad. Con `PROTECT`, un usuario no se puede borrar y solo se desactiva. Además, `fleet_app` no necesita `REFERENCES`, porque las FK las crea el propietario. Queda el MINOR 1.
- **Caché de Redis para el límite de intentos:** está bien planteada. No añade dependencia, prohíbe la caché local y falla cerrado con un 503. Quedan los MINOR 2 y 3.
- **Nuevo deny de backend-developer (`factory.config.json:63`):** cubre `models.py`, `models/*` y `migrations/*`; el hook comprueba `deny` antes que `write`. Sobre Bash el control es por patrones de texto, como reconoce el propio hook, así que un `makemigrations` ejecutado por Bash no queda vetado. Es un control de proceso y no una frontera de seguridad: lo cubre la revisión.

### Hallazgos nuevos (MINOR)
1. **`docs/ARCHITECTURE.md:193`: el CHECK del actor va en un solo sentido.**
   - Hoy solo exige que, si `actor_id` es nulo, el nombre empiece por `system:`.
   - Si P25 conecta un directorio corporativo u OIDC cuyos nombres admitan `:`, un usuario real podría quedar registrado como `system:<tarea>` en la auditoría.
   - Propuesta: un CHECK en los dos sentidos, `(actor_id IS NULL) = (actor_username LIKE 'system:%')`. Dueño: software-architect, y database-engineer en `tables/09-audit.md`.
2. **`infra.md:34` y `backend.md:24`: en Redis, una base lógica no es una frontera de ACL.**
   - Las ACL de Redis no distinguen bases lógicas.
   - Si alguien compromete el usuario de Celery, puede ejecutar `SELECT` y borrar los contadores de intentos, o al revés.
   - Propuesta: aislar por patrón de claves (`~login_rl:*` para la caché y las claves de kombu para Celery) y denegar `SELECT` (`-select`) a ambos usuarios. Se verifica en la Fase 2. Dueño: software-architect y devops-engineer.
3. **`backend.md:24`: el bloqueo por usuario permite bloquear cuentas ajenas.**
   - Cualquiera que conozca un nombre de usuario puede dejar esa cuenta bloqueada a propósito.
   - Propuesta: dejar escrito que el bloqueo por usuario es temporal, con espera creciente y sin bloqueo permanente, y que el contador por IP es la barrera principal. Dueño: software-architect.
4. **`infra.md:33`: falta decir qué variables recibe cada contenedor.**
   - La regla prohíbe la credencial del propietario en `backend`, pero no impide montar el `.env` completo con `env_file: .env`, el patrón habitual.
   - Si se hace así, la contraseña inicial del superusuario de la base (`POSTGRES_PASSWORD`, que solo usa `db` al crear la base) llegaría a `backend`, `worker` y `scheduler`.
   - Propuesta: estos tres reciben solo variables explícitas (`environment:` o un archivo propio), y la credencial del superusuario existe solo en `db`. Dueño: software-architect y devops-engineer en la Fase 2.

Ninguno es explotable hoy (todavía no hay código). No hay secretos en el diff y la tarea ya es R3.

## INFORME
TASK-ID: TASK-001
Agente: security-engineer
Veredicto: BLOQUEADO
Estado solicitado: ninguno
Impacto documental: PENDIENTE (4 MINOR opcionales en ARCHITECTURE.md, backend.md e infra.md; no bloquean)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-001 diff 79096de 20b1b9f` → PASS
- `bash scripts/state.sh gate TASK-001` → PASS (confirma que R3/docs exige solo implementation y documentation)
- `bash scripts/evidence.sh run TASK-001 security_scan` → FAIL (NOT_CONFIGURED; ejecutable a partir de la Fase 2, RT-19)
Hallazgos:
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\docs\ARCHITECTURE.md:193 — CHECK del actor en un solo sentido: un usuario real con nombre "system:..." suplantaría a un proceso automático en la auditoría; usar (actor_id IS NULL) = (actor_username LIKE 'system:%') → software-architect (y database-engineer en tables/09-audit.md)
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\infra.md:34 — la base lógica de Redis no aísla los usuarios ACL; aislar por patrón de claves y denegar SELECT (también backend.md:24) → software-architect, devops-engineer
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\backend.md:24 — el bloqueo por usuario permite bloquear cuentas ajenas; bloqueo temporal con espera creciente y el límite por IP como barrera principal → software-architect
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\infra.md:33 — backend, worker y scheduler deben recibir solo variables explícitas, nunca el .env completo; la credencial del superusuario de la base (POSTGRES_PASSWORD) solo en db → software-architect, devops-engineer
Pendientes:
- ISSUE-015, ISSUE-016 e ISSUE-017 resueltos en 20b1b9f: technical-lead puede cerrarlos con state.sh issue-close
- Exención del usuario: approve.sh TASK-001:exempt:security_scan. Sin ella no puedo dar APROBADO; con ella el veredicto pasa a APROBADO sin otros cambios (no bloquea VERIFIED, porque R3/docs no exige este criterio)
- Los 4 MINOR nuevos, a criterio de software-architect (en esta rama o como nota para la Fase 2)

