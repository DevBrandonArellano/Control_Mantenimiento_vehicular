<!-- capturado por capture-report.sh · 2026-11-25 02:43:09 · evento=PostToolUse · agent_id=af8eea295b1bb7842 -->
Revisión de TASK-001: CAMBIOS_REQUERIDOS. Hay 3 hallazgos MAJOR y 7 MINOR, sin BLOCKER. Leí el diff completo (7 archivos, commits 9fd8812 y 79096de) y ADR-001 en el `docs/DECISIONS.md` del checkout principal. `check-factory.sh` desde el worktree da 528 comprobaciones correctas, 0 errores y 1 aviso, el esperado: hay reglas de stack sin ADR-001 aprobado.

**Lo que cumple**
- **Términos prohibidos:** no hay ningún requisito de móvil, modo sin conexión, Safari iOS, 360 px ni SOAT. Las únicas apariciones son exclusiones explícitas por DU-9 o el identificador de aprobación `CHANGE:docs-sppat-en-lugar-de-soat`.
- **Grafo de módulos:** es acíclico (core → audit → users → alerts → notifications/vehicles/drivers → dominios → assignments → reports). Los vínculos de adjuntos, alertas, retenciones y cambios de estado siguen el principio de vínculos. La excepción es el hallazgo 1.
- **Dependencias de producción:** todas las que nombran las reglas están en la lista de ADR-001, señaladas para aprobación.
- **Reglas de seguridad operativa:** ninguna queda decidida. La elegibilidad es una política activable y las propuestas están marcadas.
- **Datos de DU-7 a DU-10:** coinciden con `TASK-002.md` (5 años de vigencia, 30 puntos, documentos solo alertan).
- **Rutas:** las `paths` del frontmatter de cada regla coinciden con `factory.config.json → paths`.
- **Alcance:** el diff solo toca archivos de la tarea.

**Hallazgos MAJOR** (los tres para software-architect)
1. **FK de `audit` hacia `users`.** `docs/ARCHITECTURE.md:173` (regla 5) pone `audit` debajo de `users` con una FK a `AUTH_USER_MODEL`. Esa FK va de un módulo inferior a uno superior y choca con tres sitios: `docs/ARCHITECTURE.md:169`, `docs/ARCHITECTURE.md:180` ("Ningún módulo inferior guarda una FK hacia uno superior") y `.claude/rules/stack/database.md:80`. Además, la prueba de dirección de FK que promete `docs/ARCHITECTURE.md:177` fallaría con el propio diseño. Hay que declarar la excepción de forma explícita (y que la prueba la admita) o cambiar el diseño del actor. Afecta también a la línea 379: `system:<tarea>` no cabe en una FK, así que hace falta una FK anulable más una etiqueta de actor.
2. **`lint` no cubre `tests/`.** `.claude/rules/stack/testing.md:198` dice que el código de `tests/` pasa por `ruff` y `mypy`. El comando `lint` de `factory.config.json:13` solo ejecuta ruff/mypy dentro del contenedor `backend` (`src/backend`), que no contiene `tests/`. El comando y `testing.md` no son coherentes: o se añade un paso de lint sobre `tests/` (por ejemplo, en el servicio `integration-tests`) o se corrige la regla.
3. **Permisos de backend-developer sin acotar.** `factory.config.json:63` (sin cambio en el diff) da a backend-developer `@backend` = `src/backend/*`. Eso incluye `apps/*/models*` y `apps/*/migrations/*`, que `backend.md:74` y `paths.database` asignan a database-engineer. La regla prohíbe algo que la configuración permite. ADR-001 (línea 94) lo propone como pendiente, pero esta rama ya modifica `factory.config.json`: debería añadir aquí `agents.backend-developer.deny` con esas rutas (requiere aprobación del usuario, igual que el resto del archivo).

**Hallazgos MINOR**
- `.claude/rules/stack/testing.md:149` habla de "`db` del perfil `test`", pero según `infra.md:223` y `infra.md:264` `db` es un servicio base y solo `integration-tests` lleva el perfil `test`. Hay que unificar la redacción. → software-architect
- `factory.config.json:14`: `check --deploy --settings=config.settings.production` falla al arrancar si `ensure-env.sh` no genera también las variables que exige `production.py` (`ALLOWED_HOSTS`, `CSRF_TRUSTED_ORIGINS`…). Conviene dejarlo escrito en `infra.md` §1. → software-architect
- `docs/DECISIONS.md:64` (checkout principal): faltan herramientas de desarrollo que citan las reglas, en concreto `eslint-config-prettier` (`frontend.md:191`) y el proveedor de cobertura de Vitest (`testing.md:200`). La imagen de gitleaks no tiene versión fijada (`infra.md:224`). → software-architect
- `docs/ARCHITECTURE.md:84` y `docs/ARCHITECTURE.md:365`: `core_setting` se edita con auditoría, pero `core` no puede importar `audit`, que está por encima. Falta decir qué módulo es dueño del servicio que escribe y audita `core_setting`. → software-architect
- `docs/ARCHITECTURE.md:218`: "la operación no se habilita o la regla queda marcada como pendiente" deja abiertas dos conductas ante una regla sin decidir. Hay que nombrar cuál aplica, o decir que la elige el usuario. → software-architect
- `docs/ARCHITECTURE.md:340` y `docs/ARCHITECTURE.md:308`: la alerta de sujeto "empresa" (`company:1`) no tiene entidad ni tabla que la respalde; hay que aclarar si es un valor fijo o una entidad. → software-architect
- `docs/ARCHITECTURE.md:360`: la propuesta de cerrar las alertas de defecto crítico solo con la liberación autorizada es una regla de seguridad operativa. Está marcada como propuesta (P10, P23); mantenerla así y no trasladarla a las reglas de stack. → software-architect

**Para technical-lead**
- Para VERIFIED faltan dos informes: security-engineer, que está asignado como especialista, y software-architect, que exige `risk_policy.R3.docs`. Como software-architect es el dueño de la tarea, su informe sería revisar su propio trabajo (Regla 5); conviene decidir quién lo firma.
- Los cinco comandos fallarán (FAIL) hasta la Fase 2, como reconocen ADR-001 y el riesgo RT-19. No afecta a esta tarea de documentación, pero cualquier tarea de código integrada antes de la Fase 2 no podrá llegar a VERIFIED.

## INFORME
TASK-ID: TASK-001
Agente: code-reviewer
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO (la rama es en sí la documentación: `docs/ARCHITECTURE.md` y `.claude/rules/stack/*`; tras corregir los hallazgos solo hay que mantener la coherencia con ADR-001)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-001 diff main...HEAD` → PASS
- `bash scripts/check-factory.sh` (desde el worktree) → PASS (0 errores, 1 aviso: reglas de stack sin ADR-001 aprobado)
- `bash scripts/evidence.sh status TASK-001` → PASS (implementation y documentation PASS; comandos NOT_CONFIGURED según la configuración de main; faltan los informes de code-reviewer y security-engineer)
- `grep` de términos prohibidos (móvil, sin conexión, Safari, iOS, 360, SOAT, celular) → PASS (solo exclusiones explícitas e identificador de aprobación)
Hallazgos:
- [MAJOR] docs/ARCHITECTURE.md:173 — la FK de audit hacia AUTH_USER_MODEL va de un módulo inferior a uno superior y contradice docs/ARCHITECTURE.md:169, :180 y database.md:80; la prueba de dirección de FK (:177) fallaría; `system:<tarea>` (:379) no cabe en una FK → software-architect
- [MAJOR] factory.config.json:13 — `lint` no ejecuta ruff/mypy sobre tests/, como exige .claude/rules/stack/testing.md:198 → software-architect
- [MAJOR] factory.config.json:63 — backend-developer puede escribir en apps/*/models* y migrations/ (de database-engineer según backend.md:74); falta agents.backend-developer.deny en esta rama → software-architect
- [MINOR] .claude/rules/stack/testing.md:149 — "db del perfil test": db es servicio base (infra.md:223, :264) → software-architect
- [MINOR] factory.config.json:14 — check --deploy con config.settings.production necesita que ensure-env.sh genere las variables de producción; documentarlo en infra.md §1 → software-architect
- [MINOR] docs/DECISIONS.md:64 (main) — faltan eslint-config-prettier y el proveedor de cobertura de Vitest entre las herramientas de desarrollo; imagen de gitleaks sin versión fijada (infra.md:224) → software-architect
- [MINOR] docs/ARCHITECTURE.md:84 — falta el módulo dueño del servicio auditado que escribe core_setting (core no puede importar audit) → software-architect
- [MINOR] docs/ARCHITECTURE.md:218 — la conducta ante una regla de elegibilidad sin decidir queda con dos opciones abiertas → software-architect
- [MINOR] docs/ARCHITECTURE.md:340 — el sujeto de alerta "company" no tiene entidad definida → software-architect
- [MINOR] docs/ARCHITECTURE.md:360 — regla de seguridad operativa propuesta; mantenerla como propuesta (P10, P23) y fuera de las reglas de stack → software-architect
Pendientes:
- Corregir los 3 MAJOR y repetir code-reviewer (el informe caduca con el commit nuevo)
- Faltan el informe de security-engineer (especialista asignado) y el de software-architect (exigido por risk_policy R3 docs); technical-lead decide quién firma este último para no infringir la Regla 5
- Aprobación del usuario de ADR-001 y de los cambios en .claude/rules/stack/ y factory.config.json
