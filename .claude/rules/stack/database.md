---
# Regla de stack de base de datos. Debe coincidir con factory.config.json → paths.database.
# Con Django el esquema vive en los modelos y migraciones de cada app: esas rutas son de
# database-engineer aunque estén dentro de src/backend/.
paths:
  - "src/backend/apps/*/models.py"
  - "src/backend/apps/*/models/**"
  - "src/backend/apps/*/migrations/**"
  - "src/database/**"
  - "docs/database/**"
  - ".worktrees/*/src/backend/apps/*/models.py"
  - ".worktrees/*/src/backend/apps/*/models/**"
  - ".worktrees/*/src/backend/apps/*/migrations/**"
  - ".worktrees/*/src/database/**"
  - ".worktrees/*/docs/database/**"
---

# Reglas de stack — Base de datos (PostgreSQL 18 · migraciones de Django 6.1 · psycopg 3.3)

> Especializa las reglas generales (`coding-standards.md`, `testing-policy.md`, `security-policy.md`, `documentation-policy.md`); no las contradice. Si hay conflicto, gana la general salvo un ADR aprobado.
> Origen: ADR-001. Dueño: software-architect. Cambios: solo con tu aprobación.
> El modelo de datos detallado lo diseña database-engineer en `docs/database/` (TASK-004); esta regla fija cómo se implementa.

## 1. Estándares de programación
- PostgreSQL 18.x (imagen oficial `postgres:18`), driver `psycopg` 3.3 (`psycopg[c]` o `psycopg[binary]`, se fija en Fase 2). Codificación UTF8; zona del servidor UTC (la aplicación convierte a `America/Guayaquil`).
- **El esquema se gestiona solo con migraciones de Django** (especificación §13). Prohibido alterar el esquema a mano en un entorno. Una migración por cambio coherente, con nombre descriptivo (`--name`), revisada y reversible cuando sea posible (`RunSQL` con `reverse_sql`, `RunPython` con función inversa).
- **Migraciones destructivas** (borrar tabla o columna, cambiar tipo con pérdida, borrar datos) solo en una tarea R3 con aprobación del usuario y respaldo previo verificado. Se aplican en dos pasos: primero se deja de usar la columna, después se elimina.
- **Integridad en la BD además de en la aplicación** (especificación §2 y §17.8): `NOT NULL` por defecto; `CheckConstraint` para rangos y valores (kilometraje ≥ 0, porcentajes 0–100, fechas coherentes); `UniqueConstraint` con `condition` para unicidades parciales (una asignación activa por vehículo, una alerta abierta por clave de deduplicación); `ExclusionConstraint` (extensión `btree_gist`) cuando haya rangos de tiempo que no deben solaparse; claves foráneas con `on_delete=PROTECT` hacia entidades históricas (nunca `CASCADE` sobre historial).
- **Anulación lógica**: las tablas históricas (mantenimientos, inspecciones, asignaciones, registros de kilometraje y las que fije `docs/database/`) llevan los campos de anulación (`voided_at`, `voided_by`, `void_reason`) y un disparador que rechaza `DELETE`, creado por migración `RunSQL`. El gestor por defecto devuelve todas las filas; los selectores filtran con métodos explícitos (`.active()`, `.voided()`).
- **Auditoría append-only**: la tabla de auditoría rechaza `UPDATE` y `DELETE` mediante disparador; el rol de la aplicación solo tiene `INSERT` y `SELECT` sobre ella.
- **Roles**: la aplicación se conecta con un rol propio sin privilegios de superusuario ni de propietario de la base; las migraciones usan un rol de migración distinto si database-engineer lo justifica. Los scripts de creación de roles y extensiones viven en `src/database/initdb/`.
- Tipos: dinero `NUMERIC(12,2)` (`DecimalField`); kilometraje `integer`/`bigint` en km; fechas de vencimiento `date`; marcas de tiempo `timestamptz`; valores enumerados como `TextChoices` con `CheckConstraint`; datos semiestructurados (valores de auditoría, parámetros de reglas) en `jsonb`.
- Identificadores: clave primaria `bigint` autoincremental (`BigAutoField`); un `uuid` adicional solo donde el cliente necesite generar el identificador (envío idempotente de inspecciones, ver `docs/ARCHITECTURE.md`).
- Consultas: siempre parametrizadas. SQL crudo solo en migraciones o selectores justificados, con parámetros.
- Modelos (`models.py`): campos, `Meta` (restricciones, índices, permisos personalizados, `ordering`), `__str__` y querysets de filtrado. Sin reglas de negocio (van en `domain`/`services`, ver `backend.md`).
- Datos iniciales: los catálogos y valores configurables se cargan con migraciones de datos solo si el usuario aportó los valores; la especificación prohíbe valores ficticios como definitivos (§17.3).

## 2. Estructura de directorios
```
src/backend/apps/<app>/
  models.py | models/         # esquema de la app (database-engineer)
  migrations/                 # migraciones de Django de la app (database-engineer)
src/database/
  initdb/                     # SQL que ejecuta el contenedor PostgreSQL al inicializar: roles, extensiones
  scripts/                    # consultas de verificación de integridad y apoyo a respaldo/restauración
docs/database/                # modelo entidad-relación (Mermaid), tablas, índices, restricciones
                              # (organización interna: database-engineer, TASK-004)
```
- Coincide con `factory.config.json → paths.database`.
- El resto de `src/backend/` es de backend-developer (`backend.md`). database-engineer no edita `services`, `domain`, `api` ni `selectors`.
- Los scripts de respaldo y restauración son de devops-engineer (`infra/backup/`); database-engineer define qué se respalda y cómo se verifica la restauración.

## 3. Patrones arquitectónicos
- Obligatorios según `docs/ARCHITECTURE.md` §Patrones obligatorios. En este stack:
- **Integridad declarativa primero**: toda invariante expresable en SQL se declara como restricción; la aplicación valida además para dar errores accionables (defensa en profundidad).
- **Invariantes entre filas**: bloqueo pesimista en el servicio (`select_for_update`) más restricción parcial o de exclusión en BD.
- **Historial inmutable**: los registros históricos no se editan in situ cuando la especificación exige trazabilidad (kilometraje, inspección finalizada): se corrigen con un registro nuevo y auditoría.
- **Índices** guiados por consultas reales: claves foráneas, filtros de listados (estado, vehículo, fechas) y búsquedas de alertas abiertas. Cada índice no trivial se justifica en `docs/database/`.
- **Sin relaciones polimórficas genéricas** (`GenericForeignKey`) para datos de negocio: FK reales, aunque haya varias columnas nulas con `CheckConstraint` de exclusividad.

## 4. Frameworks de testing
- Unitarias: pruebas de restricciones y disparadores con `pytest-django` (insertar datos que violan la restricción y esperar `IntegrityError`) en `apps/<app>/tests/test_models_<tema>.py` → comando `test_unit`.
- Integración: aplicar todas las migraciones desde cero sobre PostgreSQL efímero forma parte de `test_integration` (la base de pruebas se crea con migraciones, no con `--nomigrations`).
- `build` ejecuta `makemigrations --check --dry-run`: un cambio de modelo sin migración rompe el build.
- Las migraciones de datos llevan prueba de ida y, si son reversibles, de vuelta.

## 5. Convenciones de nomenclatura
| Elemento | Convención | Ejemplo |
|---|---|---|
| Archivos | migraciones `NNNN_<descripcion_snake>.py` | `0003_add_tire_position_constraint.py` |
| Clases / tipos | modelos `PascalCase` en singular | `OdometerReading`, `VehicleDocument` |
| Funciones / variables | campos `snake_case`, unidades en el nombre | `odometer_km`, `expires_on`, `cost_usd` |
| Tablas / columnas (BD) | tabla por defecto de Django `<app>_<modelo>`; columnas `snake_case`; FK `<entidad>_id` | `vehicles_odometerreading.vehicle_id` |
| Restricciones | `<tabla_abreviada>_<regla>_<tipo>` (`_uniq`, `_chk`, `_excl`) | `assignment_one_active_per_vehicle_uniq` |
| Índices | `<tabla_abreviada>_<columnas>_idx` | `alert_status_type_idx` |
| Fechas / horas | `*_on` para `date`, `*_at` para `timestamptz` | `expires_on`, `voided_at` |

## 6. Herramientas de análisis estático
- Linter / formateador: el de `backend.md` (`ruff`, `mypy`) cubre modelos y migraciones → comando `lint`. `makemigrations --check` en `build`.
- Seguridad / dependencias: `pip-audit` cubre `psycopg`; revisión de privilegios de roles por security-engineer en tareas R3 → comando `security_scan`.
