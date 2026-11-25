<!-- capturado por capture-report.sh · 2026-11-25 02:42:52 · evento=PostToolUse · agent_id=a55f4a596a3cd82fe -->
## Revisión de seguridad de TASK-001 (stack, reglas de stack, factory.config.json y ARCHITECTURE.md)

**Veredicto: CAMBIOS_REQUERIDOS.** Hay 3 hallazgos MAJOR y ningún BLOCKER. Ninguno es explotable hoy porque todavía no hay código, pero las reglas de stack serán la base de lo que programe un modelo económico, y los huecos se convertirían en vulnerabilidades. Además, `security_scan` quedó en `NOT_CONFIGURED`.

**Sobre `security_scan`:** lo ejecuté desde el checkout principal. Ese `factory.config.json` todavía tiene el comando vacío: la versión configurada solo existe en la rama. Aunque estuviera integrada, fallaría, porque `infra/scripts/ensure-env.sh` no se crea hasta la Fase 2 (RT-19). La política R3/docs no exige este criterio, pero mi rol me impide dar APROBADO sin él. Hay dos salidas: que el usuario apruebe `approve.sh TASK-001:exempt:security_scan` o que se acepte el veredicto así.

### Lo que está bien
- **Autenticación (P25):** la arquitectura no decide P25. La sesión de Django con backends enchufables admite directorio corporativo, OIDC y segundo factor sin cambiar la SPA ni la API. TLS va por defecto y servir sin él exige una decisión explícita (RT-10).
- **Sesión y origen:** cookie `HttpOnly`, CSRF y mismo origen, sin CORS. Argon2 para las contraseñas.
- **Autorización:** RBAC denegado por defecto, con una meta-prueba de permisos y querysets acotados por recurso.
- **Archivos:** `/media/` no es público y solo se entrega con `X-Accel-Redirect` tras comprobar el permiso. En disco se usa un `storage_key` aleatorio y nunca el nombre original.
- **Navegador (DU-9):** ningún dato de negocio se guarda en `localStorage`, `sessionStorage`, IndexedDB ni service worker.
- **Secretos:** `.env` no se versiona (`.gitignore` cubre `.env.*`, `*.pem` y `*.key`) y no encontré secretos en el diff.
- **Red:** `db` y `broker` no publican puertos y Redis exige contraseña.
- **Base de datos:** la auditoría es solo de inserción, por disparador y por privilegio. La lista de `RunSQL` es cerrada y estática, sin datos de usuario.
- **Herramientas de `security_scan`:** son adecuadas al stack (pip-audit, ruff S, `check --deploy`, `npm audit` y gitleaks).

### Hallazgos MAJOR
1. **Archivos subidos servidos en el mismo origen sin defensas contra XSS almacenado.**
   - Dónde: `.worktrees/TASK-001/.claude/rules/stack/infra.md:64` y `docs/ARCHITECTURE.md:76`.
   - Problema: "validación de tipo y tamaño" no dice cómo se valida el tipo.
   - Explotación: un usuario sube un HTML o SVG con un `Content-Type` falso. Al descargarlo, se ejecuta en el origen de la SPA con la sesión de la víctima (OWASP A03).
   - Remediación: exigir en la regla
     - una lista permitida de tipos y la detección por contenido (magic bytes, y verificar o recodificar las imágenes con Pillow);
     - fijar `Content-Type` desde el MIME validado y guardado;
     - en la ubicación `internal`, `X-Content-Type-Options: nosniff`, `Content-Disposition: attachment` para lo que no sea imagen y `Content-Security-Policy: sandbox`;
     - un límite de píxeles en Pillow (`MAX_IMAGE_PIXELS`, contra bombas de descompresión).
   - Dueño: software-architect.
2. **No hay ninguna política de cabeceras HTTP de seguridad.**
   - Dónde: `infra.md:52` solo dice "cabeceras", y `backend.md:20`.
   - Problema: no se definen CSP, `X-Content-Type-Options`, `frame-ancestors`/`X-Frame-Options`, `Referrer-Policy` ni `Permissions-Policy`. La especificación pide protección contra XSS y la arquitectura apunta a ASVS nivel 2 (ASVS V14.4, OWASP A05).
   - Remediación: fijarlas en `infra.md` §3 para nginx, como mínimo `default-src 'self'; frame-ancestors 'none'; object-src 'none'`, más las de Django en `production.py`.
   - Dueño: software-architect.
3. **Los roles de la base no impiden por completo el borrado ni protegen la credencial del rol propietario.**
   - Dónde: `database.md:31-32` y `:43`, e `infra.md:36`.
   - `TRUNCATE` no activa los disparadores de `DELETE`. Si el rol de ejecución recibe `GRANT ALL` o `TRUNCATE`, puede vaciar el historial y la auditoría.
   - `migrate` se ejecuta con `docker compose run backend`, así que la credencial del rol propietario acabaría en el entorno del contenedor `backend`, que está siempre en marcha (y quizá también en `worker` y `scheduler`).
   - Explotación: un RCE o un SSRF en el backend obtiene el rol propietario, que puede ejecutar `ALTER TABLE ... DISABLE TRIGGER` y saltarse los controles.
   - Remediación: exigir en la regla
     - privilegios explícitos para el rol de ejecución: `SELECT/INSERT/UPDATE` sin `TRUNCATE`, `REFERENCES` ni `TRIGGER`, y `DELETE` solo en las tablas no protegidas;
     - `ALTER DEFAULT PRIVILEGES` del rol propietario para las tablas futuras;
     - un disparador `BEFORE TRUNCATE` por sentencia en las tablas protegidas y en la auditoría;
     - la credencial del propietario solo en un servicio puntual `migrate`, nunca en `backend`, `worker` ni `scheduler`;
     - sin `CREATEDB` para el rol de ejecución en producción (pytest-django lo necesita solo en pruebas).
   - Dueños: software-architect (regla) y devops-engineer y database-engineer (Fase 2).

### Hallazgos MINOR
- **IP de auditoría (`ARCHITECTURE.md:381`):** concretar que nginx use `proxy_set_header X-Forwarded-For $remote_addr` (sobrescribir, no `$proxy_add_x_forwarded_for`) y que Django lea un único valor. Fijar también `X-Forwarded-Proto` junto con `SECURE_PROXY_SSL_HEADER`. Si P25 pone un proxy corporativo delante, habrá que listar los proxies de confianza. → software-architect
- **Límite de intentos de inicio de sesión (`ARCHITECTURE.md:399`):** no tiene mecanismo. El throttling de DRF con la caché local en memoria no funciona con varios procesos de gunicorn. Hace falta un almacén compartido (Redis en una base lógica separada, o PostgreSQL) sin añadir una dependencia de producción. Lo mismo aplica a la doble caducidad (inactividad y absoluta), que pide middleware propio. En el login, exigir CSRF de forma explícita, porque `SessionAuthentication` no lo hace para usuarios anónimos. → software-architect
- **Reenvío idempotente con UUID del cliente (`database.md:53`, `ARCHITECTURE.md:210`):** el UUID debe ser único por actor, o un reenvío con el UUID de otro usuario no debe devolver su recurso (IDOR a través de la clave de idempotencia). Aclarar también que `storage_key` lo genera siempre el servidor y es distinto del UUID del cliente. → software-architect y api-architect
- **Descarga de archivos:** la autorización se comprueba a través del registro padre y del selector de alcance, nunca solo con el `storage_key`. → software-architect
- **Funciones de los disparadores (`database.md:42-48`):** que sean `SECURITY INVOKER` y tengan `SET search_path = pg_catalog, public`. → software-architect
- **gitleaks (`infra.md:86`):** solo analiza el árbol de trabajo, no el historial. Añadir `gitleaks git` sobre el rango de la rama y fijar la versión de la imagen. Con Trivy adelantado a la Fase 2, la versión pinchada de las imágenes base se vigilaría desde el principio. → software-architect y devops-engineer
- **Imágenes base fijadas solo a mayor.menor:** la política pide versiones fijadas. Recomiendo usar digest o parche en producción. → devops-engineer
- **Celery:** declarar `accept_content=["json"]` y usar un usuario ACL de Redis con los comandos mínimos. Marcar la red interna de Compose como `internal: true` (sin salida a internet), salvo `worker` si se aprueba SMTP. → software-architect
- **Endpoint de salud:** sin autenticación, pero sin exponer versiones ni detalles internos. → software-architect
- **LOPDP (`ARCHITECTURE.md:383` y `:439`):** la anulación lógica y la auditoría solo de inserción chocan con el derecho de supresión, y no hay una vía de anonimización. Las copias fuera del servidor (P28) deberían ir cifradas por defecto en lugar de quedar a decisión del usuario. Lo debe decidir el usuario (P26, P28, P59), pero la arquitectura debe dejar registrada la tensión. → software-architect

### Dependencias de ADR-001
- Las versiones son vigentes y mantenidas, y los lockfiles las fijarán en la Fase 2.
- No conozco CVE abiertos en las versiones citadas: Redis 8.10 es posterior a la corrección de CVE-2025-49844 y gunicorn 27 a las de request smuggling. No pude comprobarlo sin conexión a internet; lo harán `pip-audit` y `npm audit` en la Fase 2.
- La compatibilidad de gunicorn con Python 3.14 queda por verificar, como dice el propio ADR.

### Lo que necesitan las preguntas abiertas (no las decido)
- **P25:** certificado TLS, exposición fuera de la red y segundo factor para el administrador.
- **P26:** qué operaciones son críticas, retención de la auditoría y conflicto con la LOPDP.
- **P24 y P20:** roles y separación de funciones, que admite el modelo de grupos.
- **P28:** cifrado y custodia de los respaldos.
- **P59 / P12:** retención, formatos y EXIF de las fotos (ubicación GPS).
- **P32, P46 y P48:** no tienen impacto de seguridad en este diff.

## INFORME
TASK-ID: TASK-001
Agente: security-engineer
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: PENDIENTE (las correcciones MAJOR van en .claude/rules/stack/infra.md, backend.md, database.md y docs/ARCHITECTURE.md)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-001 diff main...HEAD` → PASS
- `bash scripts/evidence.sh run TASK-001 security_scan` → FAIL (NOT_CONFIGURED: el factory.config.json del checkout principal tiene security_scan vacío; además ensure-env.sh no existe hasta la Fase 2)
Hallazgos:
- [MAJOR] .claude/rules/stack/infra.md:64 — adjuntos servidos en el mismo origen sin detección de tipo por contenido, nosniff, Content-Disposition ni CSP sandbox: XSS almacenado (A03) → software-architect
- [MAJOR] .claude/rules/stack/infra.md:52 — sin política de cabeceras de seguridad (CSP, frame-ancestors, nosniff, Referrer-Policy) (A05, ASVS V14.4) → software-architect
- [MAJOR] .claude/rules/stack/database.md:32 — TRUNCATE salta los disparadores anti-DELETE y de auditoría; la credencial del rol propietario quedaría en el contenedor backend (migrate vía backend, infra.md:36); faltan ALTER DEFAULT PRIVILEGES y la exclusión de CREATEDB → software-architect (regla); devops-engineer y database-engineer (Fase 2)
- [MINOR] docs/ARCHITECTURE.md:381 — concretar que nginx sobrescriba X-Forwarded-For y X-Forwarded-Proto, más SECURE_PROXY_SSL_HEADER → software-architect
- [MINOR] docs/ARCHITECTURE.md:399 — límite de intentos sin almacén compartido; CSRF explícito en el login; doble caducidad sin mecanismo → software-architect
- [MINOR] .claude/rules/stack/database.md:53 — UUID de idempotencia acotado al actor; storage_key generado por el servidor → software-architect, api-architect
- [MINOR] docs/ARCHITECTURE.md:76 — autorización de la descarga por el registro padre y el selector, nunca por storage_key → software-architect
- [MINOR] .claude/rules/stack/database.md:42 — funciones de disparador SECURITY INVOKER con search_path fijo → software-architect
- [MINOR] .claude/rules/stack/infra.md:86 — gitleaks no analiza el historial; versión de la imagen sin fijar → software-architect, devops-engineer
- [MINOR] .claude/rules/stack/infra.md:31 — imágenes base fijadas solo a mayor.menor → devops-engineer
- [MINOR] .claude/rules/stack/backend.md:28 — Celery accept_content json, ACL de Redis, red interna sin salida → software-architect
- [MINOR] docs/ARCHITECTURE.md:383 — LOPDP: derecho de supresión frente a anulación lógica y auditoría inmutable; respaldos fuera del servidor cifrados por defecto → software-architect (decisión del usuario en P26, P28 y P59)
Pendientes:
- Corregir los 3 MAJOR y repetir la revisión de seguridad (el informe queda STALE con el nuevo commit)
- security_scan: exención del usuario (`approve.sh TASK-001:exempt:security_scan`) o aceptar el criterio no ejecutable hasta la Fase 2
- Escalado a technical-lead: ningún BLOCKER ni secreto expuesto; registrar los MAJOR con `state.sh issue`

