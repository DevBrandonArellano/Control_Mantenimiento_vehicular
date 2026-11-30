<!-- capturado por capture-report.sh · 2026-11-30 10:02:07 · evento=PostToolUse · agent_id=a2f0841715d6c6067 -->
He corregido la sección «Comandos de la fábrica» de ADR-002. Ahora coincide con `factory.config.json:9-13` del worktree (HEAD 0e620db), con `infra.md:44` y con `testing.md:92/137`. Los cinco comandos están copiados tal cual, y una comparación literal (`grep -F`) con los valores del JSON da OK en `build`, `test_unit`, `test_integration`, `lint` y `security_scan`. ADR-002 sigue en `PROPOSED` (línea 99). No he hecho ningún commit y no he tocado el worktree.

Cambios en `docs/DECISIONS.md` (ADR-002, líneas 171-186 aprox.):
- **Hallazgo 6 de code-reviewer:**
  - `build` incluye ahora `scripts/check-release-features.sh` junto a `check-sqlx-offline.sh`, con la descripción de `backend.md` §6.
  - `test_unit` usa `bash scripts/run-nextest.sh --workspace --exclude fleet-tests`.
  - `test_integration` dice que la orden por defecto del servicio `integration-tests` es `bash scripts/run-nextest.sh -p fleet-tests`.
- **Dos discrepancias más que encontré en la misma sección, ya corregidas:**
  - `lint` decía `cargo fmt --check`; el config y `backend.md:247` dicen `cargo fmt --all --check`.
  - `build` decía `cargo sqlx prepare --workspace --check`; `backend.md:256` añade `-- --all-targets`.
- Cada comando lleva su resumen y debajo la orden literal. El texto deja claro que la fuente es `factory.config.json`.

Revisé el resto de ADR-002 frente a las reglas del commit 0e620db: la línea 167 (`cargo tree`, `resolver = "3"`), la línea 156 (`.sqlx/` en `build`), la línea 162 (`check-config --expect-env`) y las consecuencias de TASK-009 y TASK-010 (incluyen los tres scripts y `sweep-test-databases`). No hay contradicciones, así que no hay que cambiar ninguna regla.

## INFORME
TASK-ID: TASK-013
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/docs/DECISIONS.md
Comandos ejecutados:
- `comparación literal (grep -F) de los 5 comandos de .worktrees/TASK-013/factory.config.json contra docs/DECISIONS.md` → PASS
- `grep -n "Estado: PROPOSED" docs/DECISIONS.md` (ADR-002 sigue en PROPOSED) → PASS
Hallazgos:
- ninguno (no hay discrepancias que obliguen a cambiar las reglas de stack del commit 0e620db)
Pendientes:
- technical-lead hace el commit `chore(pm): ...` de `docs/DECISIONS.md` en el checkout principal.
- `docs/FACTORY.md` ya aparecía modificado en el checkout principal antes de este encargo; no es mío y no entra en este commit.
- ADR-002 sigue necesitando que el usuario lo apruebe con `scripts/approve.sh ADR-002` (stack del backend y dependencias de producción, entre ellas los cambios del 2026-11-30: entra `time` y salen `chrono`, `chrono-tz` y `hex`).
