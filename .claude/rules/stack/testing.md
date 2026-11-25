---
# Regla de stack de testing. tests/ es de qa-automation (factory.config.json → paths.tests);
# tests/integration/ también de integration-engineer. La regla se carga además con las
# pruebas unitarias que viven junto al código de backend y frontend.
paths:
  - "tests/**"
  - "src/backend/apps/*/tests/**"
  - "src/frontend/src/**/*.test.ts"
  - "src/frontend/src/**/*.test.tsx"
  - ".worktrees/*/tests/**"
  - ".worktrees/*/src/backend/apps/*/tests/**"
  - ".worktrees/*/src/frontend/src/**/*.test.ts"
  - ".worktrees/*/src/frontend/src/**/*.test.tsx"
---

# Reglas de stack — Testing (pytest 9 · pytest-django · Vitest 5 · Testing Library · MSW)

> Especializa las reglas generales (`coding-standards.md`, `testing-policy.md`, `security-policy.md`, `documentation-policy.md`); no las contradice. Si hay conflicto, gana la general salvo un ADR aprobado.
> Origen: ADR-001. Dueño: software-architect. Cambios: solo con tu aprobación.
> Las versiones exactas de las herramientas de prueba (dependencias de desarrollo) se fijan en `uv.lock` y `package-lock.json` en la Fase 2.

## 1. Estándares de programación
- Las pruebas verifican comportamiento observable y criterios de aceptación de la tarea (escenarios Dado/Cuando/Entonces de test-analyst), no detalles internos.
- **Deterministas**: la hora se fija con `time-machine` (backend) o `vi.setSystemTime` (frontend); nada de `sleep`; sin red externa (correo y WhatsApp con dobles; la API en el frontend con MSW); datos creados por cada prueba con fábricas, nunca compartidos ni de producción.
- **Fechas límite**: toda regla con vencimientos o umbrales (licencias, documentos de empresa y de unidad, garantías, mantenimientos, llantas, puntos de licencia, semana de inspección) se prueba en el límite exacto, un día/kilómetro antes y uno después, en `America/Guayaquil`.
- **Reloj congelado**: el código obtiene la hora del puerto de reloj de `core` (nunca `datetime.now()` ni `timezone.now()` directos en `domain` y `services`); las pruebas lo fijan con `time-machine`. Las reglas por fecha se prueban además alrededor de la medianoche local (p. ej. 23:59 y 00:00 en `America/Guayaquil`, que en UTC ya son el día siguiente) y con registros de fecha atrasada (enganches, lecturas).
- **Base de datos real**: toda prueba que toca la base (modelos, `services`, `selectors`, API) corre contra PostgreSQL 18 en una base efímera del proyecto Compose (`test_*` de pytest-django sobre el servicio `db`, tanto en `test_unit` como en `test_integration`, donde la ejecuta el servicio `integration-tests` del perfil `test`; `db` es un servicio base, `infra.md` §1), creada con todas las migraciones. Nunca SQLite: las exclusiones GiST, las FK compuestas, los disparadores y `select_for_update` no existen o no se comportan igual.
- **Seguridad en cada endpoint**: sin sesión → 401; rol sin permiso → 403; recurso de otro usuario → 403/404 según el contrato (IDOR); CSRF exigido en métodos que escriben.
- **Trazabilidad**: las operaciones críticas comprueban el registro de auditoría (valores anteriores y nuevos, actor, IP); las entidades históricas comprueban que no se borran físicamente.
- **Alertas**: cada regla de alerta prueba generación, no duplicación (evaluar dos veces y por evento + periódica produce una sola alerta abierta) y el ciclo de vida acordado.
- El backend en pruebas usa `config.settings.test` (Celery en modo `eager`, almacenamiento de archivos temporal, hash de contraseñas rápido solo en pruebas).
- Una corrección de error lleva la prueba que lo reproduce, que falla antes del arreglo.

## 2. Estructura de directorios
```
tests/                              # qa-automation (paths.tests)
  pyproject.toml                    # configuración de pytest, ruff y mypy para tests/ (mismas reglas que
                                    # src/backend/pyproject.toml; solo se añade permitir assert, S101)
  conftest.py                       # fixtures compartidas (clientes por rol, contrato)
  integration/                      # API contra PostgreSQL real y validación contra el contrato
    smoke/                          # comunicación entre servicios (Fase 2)
    <module>/test_<feature>_api.py
  business_rules/                   # escenarios de reglas de negocio de extremo a extremo vía API
    <module>/test_<regla>.py
  e2e/                              # Playwright (Fase 8, con su ADR)
src/backend/apps/<app>/tests/       # unitarias de backend (backend-developer y database-engineer)
src/frontend/src/**/<Nombre>.test.tsx  # unitarias de frontend (frontend-developer)
```
- Coincide con `factory.config.json → paths.tests` (`tests/*`); `tests/integration/` es además de integration-engineer.
- El servicio `integration-tests` usa la imagen de desarrollo del backend (con el grupo `dev`: pytest, ruff, mypy), monta `tests/` como directorio de trabajo, el código del backend y `docs/api/openapi.yaml` (solo lectura) y por defecto ejecuta `pytest` sobre `tests/integration/` y `tests/business_rules/`. El comando `lint` lo reutiliza, sin dependencias (`--no-deps`), para ejecutar `ruff` y `mypy` sobre `tests/` (§6).

## 3. Patrones arquitectónicos
- Obligatorios según `docs/ARCHITECTURE.md` §Patrones obligatorios. En este stack:
- **Pirámide**: muchas pruebas de `domain` sin BD; pruebas de `services` con BD; pocas de API por endpoint; las de extremo a extremo solo para flujos críticos (inspección, entrega y devolución).
- **Fábricas** (`factory_boy`) en lugar de fixtures JSON; una fábrica por modelo, con valores mínimos válidos.
- **Pruebas de contrato**: las respuestas de la API en `tests/integration/` se validan contra `docs/api/openapi.yaml` con `openapi-core`; un campo o código de estado fuera del contrato hace fallar la prueba.
- **Meta-prueba de permisos**: una prueba recorre todas las rutas de la API y falla si alguna vista no declara permisos (RBAC denegado por defecto).
- **Dobles de prueba** para puertos externos (canales de notificación, reloj, almacenamiento); nunca se simula el propio código bajo prueba.
- **Concurrencia real con dos transacciones**: las invariantes entre filas se prueban con dos conexiones y dos transacciones abiertas a la vez, no con llamadas en serie. Mecánica común: `@pytest.mark.django_db(transaction=True)`, dos hilos (cada uno con su propia conexión de Django, cerrada al terminar) sincronizados con `threading.Barrier` para que ambos lleguen al punto crítico antes de confirmar. Sin `sleep`. Marcador `@pytest.mark.concurrency`. Según lo que exija el criterio de aceptación, la prueba comprueba uno de dos resultados:
  - **Exclusión** (solo una operación puede aplicarse): exactamente una confirma y la otra recibe el error tipado esperado (traducido de la restricción por nombre), también cuando primero espera al bloqueo y luego falla. Casos: una asignación activa por unidad y conductor sin asignaciones incompatibles, un enganche por remolcado sin solapes, placa duplicada (AC-VEH-02), doble finalización de una inspección (AC-INS-04), montajes de llantas en la misma posición, deduplicación de alertas (una sola abierta por clave).
  - **Serialización** (ambas operaciones deben aplicarse): las dos confirman, ninguna se pierde y el estado final es igual al de **algún orden secuencial** de las dos (se comprueba contra los resultados posibles calculados en serie). Casos: dos cambios de puntos de licencia simultáneos (AC-DRV-10), desenganche simultáneo a una lectura de kilometraje (AC-ENG-09, tercer caso), lecturas de kilometraje simultáneas cuando ambas son válidas.
  - Son obligatorias desde la Fase 3 (kilometraje, enganche y placa única), en la Fase 5 (puntos de licencia y finalización de inspecciones) y en la Fase 6 (asignaciones), y en la fase de cada invariante nueva de la lista; van en `test_integration` o en las unitarias de `services` de la app.
- **Objetos creados por `RunSQL`**: prueba de presencia por nombre en `pg_constraint` y `pg_trigger` y prueba de comportamiento de cada uno (`database.md` §1 y §4).

## 4. Frameworks de testing
- Unitarias: backend `pytest` + `pytest-django` + `factory_boy` + `time-machine` + `pytest-cov`, con las pruebas que usan BD contra el servicio `db` de Compose (pytest-django crea la base `test_*` desde las migraciones y la destruye al terminar); frontend Vitest + Testing Library + `jsdom` + MSW → comando `test_unit`. Las herramientas son las de ADR-001; las pruebas de concurrencia usan solo la biblioteca estándar (`threading`), sin dependencias nuevas.
- Integración: `pytest` + `pytest-django` + `APIClient` de DRF + `openapi-core`, contra PostgreSQL y Redis efímeros del proyecto Compose → comando `test_integration`.
- Extremo a extremo: Playwright en la Fase 8 (requiere ADR y cambio de comandos con aprobación).
- Ubicación y nomenclatura de archivos: `test_<tema>.py` (pytest) y `<Nombre>.test.ts(x)` (Vitest).

## 5. Convenciones de nomenclatura
| Elemento | Convención | Ejemplo |
|---|---|---|
| Archivos | `test_<capa>_<tema>.py` / `<Nombre>.test.tsx` | `test_services_odometer.py`, `InspectionForm.test.tsx` |
| Clases / tipos | agrupación opcional `Test<Comportamiento>`; fábricas `<Modelo>Factory` | `TestOdometerCorrection`, `VehicleFactory` |
| Funciones / variables | `test_<resultado>_when_<condición>` (pytest); `it("<hace algo> cuando <condición>")` (Vitest) | `test_rejects_reading_when_lower_than_last_confirmed` |
| Marcadores | `@pytest.mark.<tipo>` solo si hacen falta para filtrar | `@pytest.mark.slow` |
| Tablas / columnas (BD) | no aplica | — |

## 6. Herramientas de análisis estático
- Linter / formateador: el código de prueba pasa por los mismos linters que el código de producción → comando `lint`. Backend: `ruff` y `mypy` en el contenedor `backend` (incluye `apps/*/tests/`). `tests/`: `ruff check`, `ruff format --check` y `mypy` en el servicio `integration-tests` con `tests/pyproject.toml` (§2). Frontend: ESLint y Prettier.
- Seguridad / dependencias: las herramientas de prueba son dependencias de desarrollo y entran en `pip-audit` y `npm audit` → comando `security_scan`.
- Cobertura: `pytest-cov` (objetivo 80 % en `domain` y `services` desde la Fase 3) y `vitest --coverage` con el proveedor `@vitest/coverage-v8` (ADR-001) como informe (sin umbral hasta acordarlo).
