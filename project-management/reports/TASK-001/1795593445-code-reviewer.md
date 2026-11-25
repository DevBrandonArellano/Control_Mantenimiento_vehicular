<!-- capturado por capture-report.sh · 2026-11-25 02:57:25 · evento=PostToolUse · agent_id=a74c490bae212784f -->
Segunda revisión de TASK-001: **APROBADO**. Los tres MAJOR de mi primera revisión y los siete MINOR están corregidos. No hay hallazgos BLOCKER ni MAJOR nuevos; dejo 5 MINOR nuevos que no impiden VERIFIED. Leí el diff completo `79096de..20b1b9f` (7 archivos) y la línea 64 de ADR-001 del commit `5e5bdf2`. `check-factory.sh` desde el worktree da 528 comprobaciones correctas, 0 errores y 1 aviso, el esperado.

**Estado de los ISSUE**
- **ISSUE-013: RESUELTO.** En `docs/ARCHITECTURE.md:119-131` ya no quedan los paréntesis "(en TASK-004, …)", y la línea 133 declara que esos son los nombres de referencia. Lo comparé con `.worktrees/TASK-004/docs/database/`: `assignments_license_category_rule` y `alerts_alert_rule*` coinciden. Lo único que queda con prefijo `notifications_` es `notifications_alert_rule_recipient`, una tabla distinta y correcta. La nota de que `docs/database` llega con TASK-004 está en `docs/ARCHITECTURE.md:13`.
- **ISSUE-018: RESUELTO.** La regla 5 de `docs/ARCHITECTURE.md:189-195` declara la excepción del actor:
  - Es única y cerrada, va por `settings.AUTH_USER_MODEL` con `on_delete=PROTECT` y sin importar `users`, y explica las alternativas descartadas.
  - La auditoría guarda `actor_id` anulable más `actor_username`, con un CHECK que exige el prefijo `system:` cuando no hay usuario.
  - La prueba de dirección de FK admite solo ese destino (línea 197).
  - Lo recogen de forma coherente la regla 1 (183), el principio de vínculos (200), la auditoría (397) y `database.md:88`.
  - Las contradicciones que señalé (las antiguas 169, 177, 180 y 379 de ARCHITECTURE.md, y la 80 de database.md) han desaparecido.
- **ISSUE-019: RESUELTO.**
  - `factory.config.json:12` añade `docker compose --profile test run --rm -T --build --no-deps integration-tests sh -c "ruff check . && ruff format --check . && mypy ."`.
  - Concuerda con `testing.md:37`: existe `tests/pyproject.toml`, con las mismas reglas que el backend más S101 para permitir `assert`.
  - Concuerda con `testing.md:50`: el servicio usa la imagen de desarrollo, trabaja en `tests/` y el lint lo lanza con `--no-deps`.
  - Concuerda con `testing.md:81`: el comando nombra ruff check, ruff format --check y mypy.
- **ISSUE-020: RESUELTO.**
  - `factory.config.json:63` añade `"deny": ["@database"]`.
  - `@database` incluye `src/backend/apps/*/models.py`, `models/*` y `migrations/*`.
  - El hook `.claude/hooks/guard-paths.sh` lee `agents.<agente>.deny` (línea 57), expande `@área` con `expand_globs` (`scripts/lib/common.sh:211`) y bloquea en la línea 104.
  - `backend.md:67` lo cita.

**Resto de mi primera revisión, todos corregidos**
- "db del perfil test": `testing.md:27`.
- `check --deploy` y `ensure-env.sh`: `infra.md:32` y `backend.md:20`.
- Herramientas de ADR-001: la línea 64 del checkout principal ya nombra `@vitest/coverage-v8`, `eslint-config-prettier` y gitleaks 8.30.x. Es coherente con `infra.md:31` (parche más digest) y con `testing.md:82`.
- Dueño de `core_setting`: `docs/ARCHITECTURE.md:92` y `:135`.
- Elegibilidad sin decidir: `docs/ARCHITECTURE.md:238`. La conducta la elige el usuario en cada comprobación.
- Sujeto `company`: `docs/ARCHITECTURE.md:360`.
- Propuesta de defecto crítico: `docs/ARCHITECTURE.md:381` la mantiene como propuesta. No la encontré en las reglas de stack.

**Hallazgos nuevos (todos MINOR)**
1. **`.claude/rules/stack/testing.md:81`**: falta un salto de línea. La viñeta de seguridad quedó pegada al final de la de lint: `...Frontend: ESLint y Prettier.- Seguridad / dependencias: ...`. Esa viñeta deja de aparecer como regla aparte en un archivo que se carga como instrucción. → software-architect
2. **`.claude/rules/stack/database.md:35-36` y `:94`**: la prueba de privilegios con `has_table_privilege` no puede detectar el fallo que vigila.
   - En pruebas, las migraciones las ejecuta el rol de pruebas con `CREATEDB`, así que las tablas de `test_*` son suyas y no de `fleet_owner`.
   - Por eso `ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner` no se aplica y `fleet_app` no recibe ningún privilegio.
   - La comprobación negativa ("sin TRUNCATE, sin DELETE, sin UPDATE en la auditoría") pasaría siempre, aunque faltase el `REVOKE` de una migración.
   - Hay que fijar cómo se reproduce la propiedad en pruebas (por ejemplo, migrar con `SET ROLE fleet_owner`, o declarar los privilegios por defecto también para el rol de pruebas) y añadir comprobaciones positivas de lo que sí debe tener. → software-architect (regla), database-engineer (implementación en la Fase 2)
3. **`docs/ARCHITECTURE.md:421`**: la frase "Directorio corporativo, OIDC o segundo factor: pendiente P25…" quedó dentro de la viñeta "Cabeceras de seguridad". Corresponde a la viñeta "Autenticación" (línea 420). → software-architect
4. **`docs/DECISIONS.md:94` (checkout principal)**: ADR-001 sigue diciendo que el `deny` de backend-developer "se propone", pero esta rama ya lo implementa (`factory.config.json:63`). El propio software-architect lo dejó como pendiente. → software-architect, que lo edita en el checkout principal mientras ADR-001 siga en PROPOSED
5. **`docs/ARCHITECTURE.md:13`**: dice que TASK-004 "se integra antes que TASK-001", pero `project-management/tasks/TASK-001.md` tiene `depends_on:` vacío y TASK-004 está IN_PROGRESS. Si ese orden es obligatorio, debe registrarse con `state.sh depends`; si no, hay que suavizar la frase. → technical-lead

**Para technical-lead**
- Los informes de security-engineer y code-reviewer están STALE por el commit `20b1b9f`. Este informe sustituye al de code-reviewer; falta repetir el de security-engineer.
- No veo un riesgo mayor que el declarado (R3) ni tareas mezcladas en el diff. Los cambios en `factory.config.json` (paso de lint y `deny`) y en `.claude/rules/stack/` necesitan la aprobación del usuario al integrar.

## INFORME
TASK-ID: TASK-001
Agente: code-reviewer
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO (la rama es la propia documentación: `docs/ARCHITECTURE.md` y `.claude/rules/stack/*`; ADR-001:64 actualizado en main con `5e5bdf2`; queda el ajuste menor de ADR-001:94)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-001 diff 79096de 20b1b9f` → PASS
- `git show 5e5bdf2 -- docs/DECISIONS.md` → PASS
- `bash scripts/check-factory.sh` (desde el worktree) → PASS (528 correctas, 0 errores, 1 aviso esperado)
- `bash scripts/evidence.sh status TASK-001` → PASS (implementation y documentation PASS; informes de code-reviewer y security-engineer STALE)
- `grep` de deny/expand_globs en `.claude/hooks/guard-paths.sh` y `scripts/lib/common.sh` → PASS
- `grep` de nombres de tabla en `.worktrees/TASK-004/docs/database/` → PASS
Hallazgos:
- [MINOR] .claude/rules/stack/testing.md:81 — falta un salto de línea: la viñeta de seguridad/dependencias quedó pegada a la de lint → software-architect
- [MINOR] .claude/rules/stack/database.md:36 — en pruebas las tablas son del rol de pruebas y no de fleet_owner: los privilegios por defecto no se aplican y la prueba negativa con has_table_privilege pasa siempre; falta definir cómo se reproduce la propiedad y añadir comprobaciones positivas → software-architect (regla) / database-engineer (Fase 2)
- [MINOR] docs/ARCHITECTURE.md:421 — la frase de P25 (directorio corporativo/OIDC/2FA) quedó en la viñeta de cabeceras; va en la de autenticación (:420) → software-architect
- [MINOR] docs/DECISIONS.md:94 (main) — ADR-001 sigue diciendo que el deny de backend-developer "se propone", y la rama ya lo implementa → software-architect
- [MINOR] docs/ARCHITECTURE.md:13 — afirma que TASK-004 se integra antes que TASK-001, pero TASK-001 no tiene depends_on → technical-lead
Pendientes:
- Repetir la revisión de security-engineer (STALE con 20b1b9f)
- Aprobación del usuario al integrar: ADR-001, reglas de stack y factory.config.json (paso nuevo de lint y deny de backend-developer)
- Decidir si TASK-001 depende formalmente de TASK-004 (state.sh depends)
