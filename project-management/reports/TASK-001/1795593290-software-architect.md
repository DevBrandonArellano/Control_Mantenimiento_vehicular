<!-- capturado por capture-report.sh · 2026-11-25 02:54:50 · evento=PostToolUse · agent_id=a23058023e79fc25e -->
Corregí todos los hallazgos de la revisión de TASK-001 en un commit del worktree: `20b1b9f`. Además, en el checkout principal, añadí a ADR-001 solo las herramientas de desarrollo que faltaban; esa edición está sin commit y ADR-001 sigue en PROPOSED. `check-factory.sh` da 0 errores y 1 aviso (el esperado: reglas de stack sin ADR-001 aprobado). Probé con `path_matches` de `scripts/lib/common.sh` que el nuevo `deny` de backend-developer bloquea `models.py`, `models/*` y `migrations/*` y deja pasar `services.py`.

Las líneas de la tabla son las del commit `20b1b9f`. "arch" = `docs/ARCHITECTURE.md`; las reglas de stack están en `.claude/rules/stack/`.

## Hallazgos MAJOR (ISSUE-013 y 015 a 020)

| Hallazgo | Corrección (archivo:línea) |
|---|---|
| **ISSUE-015**: adjuntos y XSS almacenado | **backend.md:80-85**: lista permitida configurable (propuesta JPEG, PNG y PDF; SVG y HTML excluidos siempre), tipo detectado por magic bytes con código propio sin dependencias, imágenes verificadas y recodificadas con Pillow, `MAX_IMAGE_PIXELS` con nombre y `DecompressionBombWarning` tratado como error, MIME validado guardado, descarga a través del registro padre con selector acotado (nunca por `storage_key`, que no se expone), `Content-Type` del MIME guardado, `inline` solo para imágenes y `attachment` para el resto. EXIF queda a decisión del usuario (P12, P59). **infra.md:65-69**: en la ubicación `internal`, `types {}` + `default_type application/octet-stream`, `nosniff`, `CSP: sandbox; default-src 'none'…`, `no-store`, aviso de que `add_header` no se hereda, y prueba de Fase 2. **arch:83** resume la regla. |
| **ISSUE-016**: cabeceras HTTP | **infra.md:70-74**: CSP de la SPA (`default-src 'self'`, `object-src 'none'`, `frame-ancestors 'none'`, `base-uri`, `form-action`, sin `unsafe-inline` ni `unsafe-eval`), nosniff, X-Frame-Options, `Referrer-Policy: same-origin`, COOP, Permissions-Policy (cámara cerrada salvo decisión de P58), HSTS, todas con `always` y una sola vez por respuesta. **backend.md:21**: CSP nativa de Django 6 (`ContentSecurityPolicyMiddleware`/`SECURE_CSP`, comprobada en docs.djangoproject.com/en/6.1/ref/csp/) y los ajustes de `SecurityMiddleware`. **frontend.md:22**: la SPA cumple la CSP. **arch:421**. |
| **ISSUE-017**: roles de la base | **database.md:32-37**: rol propietario `fleet_owner` y rol de ejecución `fleet_app` con privilegios explícitos (SELECT, INSERT y UPDATE; DELETE solo en tablas no protegidas; nunca TRUNCATE, REFERENCES ni TRIGGER), ALTER DEFAULT PRIVILEGES, sin CREATEDB en producción (rol de pruebas solo en el override) y prueba con `has_table_privilege` (:94). **Decisión sobre la lista cerrada (database.md:44-54)**: siguen siendo 5 tipos. El anti-TRUNCATE se integra en los tipos 1 y 2 porque es la misma regla, con el mismo motivo de cambio y el mismo código de error. Cada tabla de esos tipos lleva una función y dos disparadores (`_trg` por fila y `_truncate_trg` por sentencia, ya que PostgreSQL solo admite TRUNCATE por sentencia). **infra.md:33 y :37**: la credencial del propietario solo en el servicio puntual `migrate` (perfil `ops`), nunca en backend, worker ni scheduler. **arch:86, :403, :410**. |
| **ISSUE-018**: FK de audit hacia AUTH_USER_MODEL | Elegí **declarar la excepción**, única y cerrada. **arch:189-195**: las columnas de actor de cualquier app pueden apuntar a `settings.AUTH_USER_MODEL` con PROTECT y sin importar `users`. Ninguna otra FK puede subir. Era necesaria de todos modos: los modelos abstractos de `core` llevan `created_by` y `voided_by`, así que solo cambiar el actor de `audit` no resolvía la contradicción. Descarté tres alternativas: poner audit encima de users (users no podría auditarse en la misma transacción), guardar el actor sin FK (pierde la integridad del dato clave) y llevar el usuario a core (mete negocio en el núcleo). El actor de la auditoría queda como `actor_id` anulable + `actor_username` con CHECK `system:`. **arch:197** (la prueba de dirección de FK admite solo ese destino), **arch:183/:200**, **database.md:88** y **arch:400**. |
| **ISSUE-019**: lint de `tests/` | **factory.config.json:12**: nuevo paso `docker compose --profile test run --rm -T --build --no-deps integration-tests sh -c "ruff check . && ruff format --check . && mypy ."`. **testing.md:37** (`tests/pyproject.toml`), **testing.md:50** (servicio con la imagen de desarrollo y `tests/` como directorio de trabajo) y **testing.md:81**: la regla y el comando quedan coherentes. |
| **ISSUE-020**: deny de backend-developer | **factory.config.json:63**: `"deny": ["@database"]`. El hook comprueba `deny` antes que `write` (guard-paths.sh:103) y el formato `@área` lo expande `expand_globs`. **backend.md:67** lo cita. |
| **ISSUE-013**: nombres de tablas | **arch:119-131**: quito los paréntesis "(en TASK-004, …)", mantengo mis nombres y declaro que son los de referencia. **arch:13**: el contenido de `docs/database/` llega con TASK-004, que se integra antes que TASK-001. |

## MINOR y n-3

| Hallazgo | Corrección |
|---|---|
| SE: X-Forwarded-For y X-Forwarded-Proto | infra.md:75 (sobrescribir con `$remote_addr`, `SECURE_PROXY_SSL_HEADER`, proxies de confianza cuando se decida P25); backend.md:22; arch:402 |
| SE: límite de intentos, CSRF en el login y doble caducidad | backend.md:23-24 (`RedisCache` nativo de Django en otra base lógica con usuario ACL propio, sin dependencia nueva porque redis-py llega con `celery[redis]`; prohibida la caché local; `csrf_protect` en el login; middleware de caducidad absoluta); arch:420 |
| SE: UUID de idempotencia por actor y `storage_key` | database.md:58-60; arch:230 |
| SE: descarga a través del registro padre | backend.md:85 (incluido en ISSUE-015) |
| SE: funciones de disparador | database.md:54 (`SECURITY INVOKER` y `SET search_path = pg_catalog, public`) |
| SE/CR: gitleaks sobre el historial y versión fijada | infra.md:97 (`gitleaks dir` + `gitleaks git --log-opts="<principal>..HEAD"`, regla para devops en la Fase 2); Trivy en Fase 2 queda como propuesta que necesita aprobación (infra.md:98); arch:490 (RT-07) |
| SE: imágenes fijadas solo a mayor.menor | infra.md:31 (parche + digest, regla para devops en la Fase 2) |
| SE: Celery y red | backend.md:32 (solo JSON en `accept_content`); infra.md:34 (`internal: true` en producción, el override la abre para `pip-audit`/`npm audit`, usuarios ACL de Redis, `default` desactivado, solo `worker` con salida si se aprueba SMTP) |
| SE: endpoint de salud | backend.md:33; infra.md:37; arch:477 |
| SE: LOPDP y respaldos cifrados | arch:429-441 (nueva sección "Tensiones con la protección de datos": supresión frente a anulación lógica, auditoría inmutable, EXIF y cifrado de copias, cada una con su pregunta P26/P28/P12/P59, **sin decidir**); infra.md:§3 Respaldo |
| CR: "db del perfil test" | testing.md:27 |
| CR: `check --deploy` y `ensure-env` | infra.md:32; backend.md:20 |
| CR: herramientas de ADR-001 | `D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\DECISIONS.md:64`: `@vitest/coverage-v8` 5.1.1 (MIT), `eslint-config-prettier` 10.1.8 (MIT) y gitleaks 8.30.x (`v8.30.1`, 2026-03-21, MIT) fijado, con nota de que la cadencia de publicación bajó en 2026. Versiones comprobadas en npm y en GitHub releases. testing.md:82 cita el proveedor de cobertura. |
| CR: dueño del servicio que escribe `core_setting` | arch:92 y :133: core solo guarda y lee; cada app declara sus claves y su servicio valida y audita. Descarté un puerto de auditoría en core. |
| CR: regla de elegibilidad sin decidir | arch:238: la conducta (a) o (b) la elige el usuario en cada comprobación; no se elige aquí |
| CR: sujeto "company" | arch:360: tipo de sujeto fijo `COMPANY`, sin entidad ni id, con vínculo en `documents_alert_link` (coincide con TASK-004 08-notifications.md:93); clave de ejemplo corregida |
| CR: propuesta de defecto crítico | arch:381: se mantiene como propuesta (P10, P23) y no pasa a las reglas de stack |
| DE-2: grafo frente a tabla | arch:173-186: flechas de vehicles, drivers, inspections e incidents hacia reports; nota de que es un grafo de dependencia permitida con cierre transitivo; regla 2 reescrita (drivers es independiente de vehicles) |
| DE-3: referencias §N | arch:11 |
| DE-4: bloque de estado | arch:5-9 en viñetas |
| DE-5: fechas en prosa | backend.md:17 y arch:494 (2027-04, 2027-12) |
| DE-6: duplicación | backend.md:49 enlaza a §Módulos en vez de repetir la lista de apps; arch:403 enlaza a database.md; la autorreferencia "(§1, lista cerrada)" corregida en database.md:30 |
| **n-3** (testing.md:57) | testing.md:59-62: dos resultados posibles, **Exclusión** (incluye AC-VEH-02 y AC-INS-04) y **Serialización** (ambas se aplican y el estado final equivale a algún orden secuencial: AC-DRV-10 y el tercer caso de AC-ENG-09). Obligatorias en las Fases 3, 5 y 6. |

**Diferencias que quedan en `.worktrees/TASK-004/docs/database/`** (solo lectura; la rama puede estar a medio editar), para database-engineer:
1. Siguen restos de la tabla única de adjuntos de la v1, `documents_attachment` con arco de FK, en `er-model.md:46, 565-574, 615, 626`, `integrity.md:81, 97` y `README.md:33, 50, 55, 106, 152`. Las fichas `tables/*` ya usan las tablas por módulo.
2. `tables/09-audit.md:17`: `actor_username` es anulable y no tiene el CHECK `system:` de arch:195.
3. No recoge aún los dos disparadores anti-TRUNCATE de los tipos 1 y 2, `SECURITY INVOKER` con `search_path`, ni los roles y privilegios de database.md:32-37.

No encontré otras diferencias de nombre de tabla (`assignments_license_category_rule` y `alerts_alert_rule*` ya coinciden).

## INFORME
TASK-ID: TASK-001
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO (docs/ARCHITECTURE.md y reglas de stack en la rama; ADR-001 en el checkout principal, solo las herramientas de desarrollo)
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\docs\ARCHITECTURE.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\backend.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\infra.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\testing.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\frontend.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\factory.config.json
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\DECISIONS.md (ADR-001 línea 64, sin commit; ADR-001 sigue PROPOSED)
Comandos ejecutados:
- `python -c "import json;json.load(open('factory.config.json'))"` → PASS
- `bash scripts/check-factory.sh` (worktree) → PASS (528 correctas, 0 errores, 1 aviso esperado)
- simulación de `path_matches` con `agents.backend-developer.deny` → PASS
- `git -C .worktrees/TASK-001 add -A && git commit` → PASS (commit 20b1b9f)
Hallazgos:
- [MINOR] .worktrees/TASK-004/docs/database/er-model.md:46 — quedan restos de `documents_attachment` de la v1 (también er-model.md:565-626, integrity.md:81,97, README.md:33,50,55,106,152) → database-engineer
- [MINOR] .worktrees/TASK-004/docs/database/tables/09-audit.md:17 — `actor_username` anulable y sin el CHECK `system:` de ARCHITECTURE.md:195 → database-engineer
- [MINOR] .worktrees/TASK-004/docs/database/integrity.md — falta el anti-TRUNCATE de los tipos 1 y 2, SECURITY INVOKER/search_path y los privilegios de roles de database.md:32-54 → database-engineer
Pendientes:
- Commit de docs/DECISIONS.md (línea 64 de ADR-001) en el checkout principal → technical-lead
- Repetir las revisiones de code-reviewer, security-engineer y documentation-engineer (la evidencia queda STALE con 20b1b9f)
- Aprobación del usuario al integrar: reglas de stack, factory.config.json (paso nuevo de lint y deny de backend-developer) y ADR-001
- Preguntas para el usuario: las 4 tensiones LOPDP de ARCHITECTURE.md:431-441 (P26, P28, P12, P59) y la conducta de cada comprobación de elegibilidad sin decidir (ARCHITECTURE.md:238); technical-lead las registra en TASK-002 §7 si no están
- security_scan sin cambios, según lo indicado (lo trata technical-lead con security-engineer y el usuario)
- ADR-001:94 sigue diciendo que el `deny` está "propuesto"; ahora lo implementa la rama. No lo toqué porque está fuera de las herramientas de desarrollo → technical-lead decide si se ajusta

Fuentes: [gitleaks releases](https://github.com/gitleaks/gitleaks/releases), [npm eslint-config-prettier](https://registry.npmjs.org/eslint-config-prettier/latest), [npm @vitest/coverage-v8](https://registry.npmjs.org/@vitest/coverage-v8/latest), [Django 6.1 CSP](https://docs.djangoproject.com/en/6.1/ref/csp/), [Red Hat Bugzilla: gitleaks 8.30.1](https://bugzilla.redhat.com/show_bug.cgi?id=2446969)
