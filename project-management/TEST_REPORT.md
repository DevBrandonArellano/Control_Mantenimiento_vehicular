# Test Report

> Generado por los scripts de la fábrica el 2026-11-30 09:00. No editar a mano.
> Fuente: `project-management/evidence/`. Estados: PASS · FAIL · PENDING · STALE · NOT_CONFIGURED · EXEMPT · N/A

## Comandos configurados

| Criterio | Comando |
|---|---|
| build | bash infra/scripts/ensure-env.sh && docker compose -f compose.yaml build && docker compose run --rm -T --build --no-deps backend python manage.py check --fail-level WARNING && docker compose run --rm -T --no-deps backend python manage.py makemigrations --check --dry-run |
| test_unit | bash infra/scripts/ensure-env.sh && docker compose run --rm -T --build backend pytest && docker compose run --rm -T --build --no-deps frontend npm run test:unit |
| test_integration | bash infra/scripts/ensure-env.sh && docker compose --profile test run --rm -T --build integration-tests |
| lint | bash infra/scripts/ensure-env.sh && docker compose config --quiet && docker compose run --rm -T --build --no-deps backend sh -c "ruff check . && ruff format --check . && mypy . && lint-imports" && docker compose --profile test run --rm -T --build --no-deps integration-tests sh -c "ruff check . && ruff format --check . && mypy ." && docker compose run --rm -T --build --no-deps frontend npm run lint |
| security_scan | bash infra/scripts/ensure-env.sh && docker compose run --rm -T --build --no-deps backend sh -c "pip-audit --skip-editable && ruff check --select S . && python manage.py check --deploy --settings=config.settings.production --fail-level WARNING" && docker compose run --rm -T --build --no-deps frontend npm audit --audit-level=high && docker compose --profile tools run --rm -T secret-scan |

## Tareas activas y verificadas sin integrar

| Tarea | Estado | Riesgo | Implementación | Build | Unitarias | Integración | Lint | Seguridad | Documentación |
|---|---|---|---|---|---|---|---|---|---|
| TASK-008 | IN_PROGRESS | R3 | PENDING | EXEMPT | EXEMPT | EXEMPT | PENDING | EXEMPT | PASS |
| TASK-013 | IN_PROGRESS | R3 | PASS | PENDING | PENDING | PENDING | PENDING | FAIL | PASS |

## Última ejecución registrada por tarea

- TASK-001 · security_scan · NOT_CONFIGURED · commit `80b854c8` · 2026-11-25 03:09
- TASK-004 · build · NOT_CONFIGURED · commit `7c25c69f` · 2026-11-25 09:16
- TASK-004 · test_unit · NOT_CONFIGURED · commit `7c25c69f` · 2026-11-25 09:16
- TASK-008 · build · FAIL · commit `99789de3` · 2026-11-25 15:14
- TASK-008 · test_unit · FAIL · commit `99789de3` · 2026-11-25 15:14
- TASK-008 · security_scan · FAIL · commit `a5993dde` · 2026-11-27 19:23
- TASK-013 · security_scan · FAIL · commit `9e009162` · 2026-11-27 19:25
