<!-- capturado por capture-report.sh · 2026-11-27 19:23:10 · evento=PostToolUse · agent_id=a5445dfdc77934d43 -->
Revisé docs/ARCHITECTURE.md (worktree, commit 9e00916), ADR-002 en docs/DECISIONS.md y la sección Stack de docs/PROJECT.md (checkout principal). No edité nada.

Resultado en una línea: ARCHITECTURE.md y ADR-002 son claros, completos y coherentes entre sí. No encontré BLOCKER ni MAJOR propios de esta tarea. Lo desalineado fuera de TASK-013 son los hallazgos de abajo.

Qué comprobé:
- **Coherencia ARCHITECTURE y ADR-002:** coinciden en cuatro contenedores (proxy, backend, worker, db) más `migrate` puntual, en la cola `core_job`, `core_periodic_task` y `SKIP LOCKED`, y en el binario `fleet` con sus seis subcomandos. También coinciden en la cookie `__Host-fleet_session`, `X-CSRF-Token`, Argon2id, el rol `fleet_owner` solo en `migrate`, PostgreSQL 18 y nginx 1.30. La tabla de riesgos retira RT-14 sin reutilizar el ID y añade RT-11 y RT-23 a RT-25.
- **Enlaces a las reglas de stack:** `FLEET_ALERTS_RECONCILE_SECONDS`, `FLEET_NOTIFICATION_CHANNELS` y `FLEET_PUBLIC_ORIGIN` aparecen en `backend.md` e `infra.md` de la rama.
- **Referencias a Django, Celery o Redis:** en ARCHITECTURE.md solo quedan las intencionales (nota de estado, tabla de diferencias, la cabecera de la sección de procesos en segundo plano, RT-14 y la comparación de rendimiento). No quedan términos de Python ni de Django en el cuerpo.
- **Sección Stack de PROJECT.md (principal):** coherente con ADR-002. Ya no menciona Django, Celery ni Redis. Lo único pendiente es que sigue sin commitear.
- **Otros documentos sin impacto:** `README.md`, `docs/API.md`, `docs/ux/`, `docs/AGENT_TEAMS.md` y `docs/api/openapi.yaml` no contienen términos del stack Python (cero coincidencias). El CSRF del openapi ya está cubierto por ISSUE-057. En `docs/FACTORY.md:104`, "Node.js o Python" se refiere a lo que usan los hooks de la fábrica, no al backend, así que no cambia.

Hallazgos nuevos (no repetidos de ISSUE-054 a 057):
- [MAJOR] docs/ROADMAP.md:27 — Fase 2 sigue diciendo "ADR-001 (stack y versiones; Celery/Redis u otra opción para tareas programadas)". Debe pasar a ADR-002 y a la cola en PostgreSQL. ISSUE-055 cubre solo las líneas 24 y 28 → project-manager.
- [MAJOR] docs/database/README.md:17,19,45,67-68,70,74,79,81,93,97 y docs/database/tables/ (01-users.md tiene 13 menciones; también 03, 04, 05, 06, 10 y 12) — columna "App Django", migraciones de Django, `BigAutoField`, `TextChoices`/`IntegerChoices`, `USE_TZ`/`TIME_ZONE`, `db_default` y tablas `auth_*`. ISSUE-054 menciona solo `django.contrib.auth`. Faltan también las tablas nuevas `core_job`, `core_periodic_task`, `users_session` y `users_login_throttle`, y la justificación "bigint es lo nativo en Django" (README.md:68) → database-engineer.
- [MAJOR] docs/database/integrity.md (7 menciones), docs/database/er-model.md, docs/database/open-questions.md y tables/08-notifications.md — mismo problema de dependencia de Django (FK diferibles "como las crea Django", etc.) → database-engineer.
- [MAJOR] factory.config.json (rama TASK-013; en la raíz sigue con los comandos de Django, líneas 9-13: `python manage.py`, `pytest`, `ruff`, `mypy`, `pip-audit`) — la rama sí lo cambia (10 líneas). Hasta la integración, `build`, `test_unit`, `lint` y `security_scan` de la raíz siguen apuntando a Django. Es un riesgo de orden de integración, no un defecto de la rama → technical-lead.
- [MINOR] docs/SPEC_ORIGINAL.md:26-28, 55, 479 y 554 — pide Python, Django, DRF y Celery/Redis. Es el documento original del usuario, así que no debe editarse. Conviene una nota al principio que diga que el backend lo reemplaza ADR-002 → usuario o requirements-analyst.
- [MINOR] .claude/rules/stack/database.md (3 menciones), backend.md (1) e infra.md (1) — quedan referencias residuales a Django, pytest o ruff. Pueden ser intencionales, como el cuadro "sustituye a…" → software-architect.
- [MINOR] docs/ARCHITECTURE.md:9 y 14 — el cuerpo está redactado como vigente, pero el estado dice "entra en vigor si el usuario aprueba ADR-002". Es aceptable porque vive en la rama y solo se integra con aprobación. Technical-lead no debe integrar TASK-013 sin pasar ADR-002 a ACCEPTED, o `main` documentaría una decisión no aprobada → technical-lead.
- [MINOR] docs/ARCHITECTURE.md:234 y 420 — dice "Puerto `NotificationChannel`" y luego lo describe como `enum` de variantes. Es una incoherencia menor de redacción: aclarar "puerto implementado como enum" → software-architect.
- [MINOR] docs/ARCHITECTURE.md:495 — "más exigente que con Django" deja una comparación histórica en el texto normativo. Es mejor quitarla y dejar el objetivo (300/600 ms), porque la comparación ya está en ADR-002 → software-architect.
- [MINOR] docs/DECISIONS.md (ADR-002, líneas 110 y 205) — dice "rama de TASK-013" y "rama de TASK-013" para las reglas de stack. Tras la integración queda obsoleto. Cámbialo por rutas sin referencia a la rama (ADR-002 aún es PROPOSED, se puede editar) → software-architect.
- [MINOR] docs/DECISIONS.md (ADR-002, línea 106) — la lista de roles omite `fleet_test`, que sí aparece en "Impacto" (línea 214) → software-architect.
- [MINOR] docs/DECISIONS.md:5 — ADR-001 sigue en ACCEPTED sin marca "SUPERSEDED parcial". La nota "Reemplaza: ADR-001 en backend…" está en ADR-002 y la marca la añade software-architect con la aprobación → software-architect.

## INFORME
TASK-ID: TASK-013
Agente: documentation-engineer
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: NINGUNO — La documentación que me corresponde (README.md, guías de uso, instalación y operación, y el resto de docs/ salvo lo que tiene otro dueño) no cambia: README.md y docs/FACTORY.md no describen el backend ni el stack Python. ARCHITECTURE.md, DECISIONS.md, PROJECT.md, ROADMAP.md, docs/database/, docs/api/ y docs/ux/ tienen otro dueño. Lo desactualizado va como hallazgo.
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-013 diff --stat main...HEAD` → PASS
- Lecturas y búsquedas (Read, Grep, Glob) de docs/ARCHITECTURE.md, docs/DECISIONS.md, docs/PROJECT.md, docs/ROADMAP.md, docs/database/, docs/api/openapi.yaml, README.md y .claude/rules/stack/ → PASS
Hallazgos:
- [MAJOR] docs/ROADMAP.md:27 — sigue citando Celery/Redis y ADR-001; ISSUE-055 solo cubre las líneas 24 y 28 → project-manager
- [MAJOR] docs/database/README.md:17,19,45,67-81,93,97 y tables/*.md — dependencias de Django (App Django, BigAutoField, TextChoices, USE_TZ, db_default, auth_*); faltan core_job, core_periodic_task, users_session y users_login_throttle; ISSUE-054 solo cubre django.contrib.auth → database-engineer
- [MAJOR] docs/database/integrity.md, er-model.md, open-questions.md y tables/08-notifications.md — mismas referencias a Django (FK diferibles, etc.) → database-engineer
- [MAJOR] factory.config.json:9-13 (raíz) — comandos de Django vigentes hasta integrar la rama; ordenar la integración → technical-lead
- [MINOR] docs/SPEC_ORIGINAL.md:26-28,55,479,554 — especificación original con Python/Django/Celery; añadir nota de reemplazo por ADR-002, sin editar el contenido → usuario / requirements-analyst
- [MINOR] .claude/rules/stack/database.md, backend.md e infra.md — 5 menciones residuales a Django, pytest o ruff por revisar → software-architect
- [MINOR] docs/ARCHITECTURE.md:9,14 — redactado como vigente con ADR-002 en PROPOSED; no integrar sin ADR-002 en ACCEPTED → technical-lead
- [MINOR] docs/ARCHITECTURE.md:234,420 — "puerto" vs `enum` en NotificationChannel → software-architect
- [MINOR] docs/ARCHITECTURE.md:495 — comparación histórica con Django en texto normativo → software-architect
- [MINOR] docs/DECISIONS.md:110,205 (ADR-002) — referencias a "rama de TASK-013" que quedan obsoletas tras integrar → software-architect
- [MINOR] docs/DECISIONS.md:106 (ADR-002) — la lista de roles omite `fleet_test` → software-architect
- [MINOR] docs/DECISIONS.md — ADR-001 sin marca SUPERSEDED parcial; se añade con la aprobación de ADR-002 → software-architect
Pendientes:
- Que database-engineer abra la tarea de revisión de docs/database/ antes de la Fase 3.
- Que project-manager complete ISSUE-055 con ROADMAP.md:27.
- Que technical-lead registre ISSUE para ROADMAP.md:27 y para los documentos de docs/database/ no cubiertos por ISSUE-054.
- Que la integración de TASK-013 espere la aprobación de ADR-002.
