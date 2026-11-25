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
- **Integridad en la BD además de en la aplicación** (especificación §2 y §17.8): `NOT NULL` por defecto; `CheckConstraint` para rangos y valores (kilometraje ≥ 0, porcentajes 0–100, fechas coherentes); `UniqueConstraint` con `condition` para unicidades parciales (una asignación activa por vehículo, una alerta abierta por clave de deduplicación); claves foráneas con `on_delete=PROTECT` hacia entidades históricas (nunca `CASCADE` sobre historial).
- **Restricciones de exclusión nativas**: los rangos de tiempo que no deben solaparse (asignaciones, montajes de llantas, enganches) usan `django.contrib.postgres.constraints.ExclusionConstraint` en `Meta.constraints`, con `condition` para las parciales (`voided_at IS NULL`) y rangos `[)`. **No van por `RunSQL`**. La extensión `btree_gist` se crea en `src/database/initdb/` y además se declara en la primera migración que la necesita con `django.contrib.postgres.operations.BtreeGistExtension()` (idempotente), para que una base creada desde cero por las pruebas la tenga.
- **Anulación lógica**: las tablas históricas (mantenimientos, inspecciones, asignaciones, registros de kilometraje, enganches y las que fije `docs/database/`) llevan los campos de anulación (`voided_at`, `voided_by`, `void_reason`) y el disparador que rechaza `DELETE` y `TRUNCATE` (§Qué se crea con `migrations.RunSQL`, tipo 1). **El gestor por defecto (`objects`) no filtra**: devuelve todas las filas, también las anuladas, para que el historial, la auditoría y las FK no pierdan filas sin que se note. Los selectores filtran siempre con métodos explícitos del queryset (`.active()`, `.voided()`). Prohibido un gestor por defecto que oculte las anuladas.
- **Tablas de solo inserción** (append-only): la tabla de auditoría y las que `docs/database/` marque como de solo inserción (enmiendas, historiales que nunca se editan). Rechazan `UPDATE`, `DELETE` y `TRUNCATE` mediante disparador (tipo 2) y el rol de ejecución solo tiene `INSERT` y `SELECT` sobre ellas. Una tabla de solo inserción **no lleva columnas de anulación** (anular es un `UPDATE`); si un registro de ese tipo debe poder anularse, no es de solo inserción y va con los tipos 1 y 4.
- **Roles** (mínimo privilegio; `TRUNCATE` no activa los disparadores de `DELETE` y el propietario de una tabla puede desactivar sus disparadores, así que los privilegios son la primera barrera y los disparadores la segunda):
  - **Rol propietario** (`fleet_owner`): dueño del esquema y de todas las tablas; solo lo usan las migraciones. Sin `SUPERUSER`. Su credencial solo existe en el servicio puntual `migrate` de Compose (`infra.md` §1); nunca en `backend`, `worker` ni `scheduler`.
  - **Rol de ejecución** (`fleet_app`): el que usan `backend`, `worker` y `scheduler`. Sin `SUPERUSER`, `CREATEDB`, `CREATEROLE`, `BYPASSRLS` ni propiedad de ningún objeto. Privilegios **explícitos**, nunca `GRANT ALL`: `USAGE` en el esquema; `SELECT`, `INSERT`, `UPDATE` en las tablas de negocio; `DELETE` solo en las tablas no protegidas (las que `docs/database/` no marca como históricas); `USAGE`, `SELECT` en las secuencias. **Nunca** `TRUNCATE`, `REFERENCES` ni `TRIGGER`. En las tablas de solo inserción (auditoría incluida), solo `INSERT` y `SELECT`.
    - **`UPDATE` por columnas** (lista cerrada de dos tablas): el rol de ejecución no tiene `UPDATE` de tabla en
      - `vehicles_vehicle`: todas las columnas salvo `current_odometer_km`, que es una **columna derivada** (la escribe solo el disparador del tipo 3);
      - `vehicles_odometer_reading`: solo las columnas de anulación (`voided_at`, `voided_by_id`, `void_reason`) y, si P5 crea la confirmación posterior, las de confirmación (`is_confirmed`, `confirmed_at`, `confirmed_by_id`). `id`, `vehicle_id`, `reading_km`, `previous_km` y los demás datos de la lectura son **inmutables tras la inserción**: una lectura equivocada se anula o se corrige con una lectura nueva (§3, Historial inmutable).

      Como PostgreSQL no permite revocar una columna de un `UPDATE` concedido a nivel de tabla, en esas tablas se revoca el `UPDATE` de tabla y se concede `UPDATE (<columnas>)` con la lista explícita. Una migración que añada una columna a una de ellas concede su `UPDATE` solo si la aplicación debe modificarla; si lo olvida, el fallo es visible (`InsufficientPrivilege`), nunca una apertura silenciosa. Ampliar la lista cerrada exige cambiar esta regla.
    - **Cómo escribe la aplicación esas dos tablas**: el `INSERT` es normal (`objects.create`, el alta de la unidad incluye el valor inicial de `current_odometer_km`). Toda modificación de una fila existente usa `save(update_fields=[...])` o `QuerySet.update(...)` con solo columnas concedidas. Está prohibido `save()` sin `update_fields` sobre una fila existente, y por tanto `ModelSerializer.update`, `ModelForm` y el admin con edición sobre ellas: escriben todas las columnas y fallan con `InsufficientPrivilege` (`backend.md` §3). Prueba en §4.
  - **Rol del disparador de kilometraje** (`fleet_odometer_writer`): `NOLOGIN`, sin `SUPERUSER`, `CREATEDB`, `CREATEROLE`, `BYPASSRLS` ni propiedad de tablas. Solo posee la función `SECURITY DEFINER` del tipo 3 (§Qué se crea con `migrations.RunSQL`) y sus únicos privilegios son `USAGE` en el esquema, `SELECT (id)` y `UPDATE (current_odometer_km)` sobre `vehicles_vehicle`, y `SELECT (id, vehicle_id, reading_km, voided_at)` sobre `vehicles_odometer_reading` (más `is_confirmed` si P5 crea la confirmación posterior, y la columna de orden si P5 cambia el criterio de "última lectura"; ver tipo 3). Se crea en `src/database/initdb/` junto a los demás roles, con `GRANT fleet_odometer_writer TO fleet_owner` para que las migraciones puedan asignarle la función; `fleet_owner` es su **único** miembro.
  - **Propietario del esquema**: desde PostgreSQL 15 el esquema `public` pertenece a `pg_database_owner`. `src/database/initdb/` ejecuta `ALTER SCHEMA public OWNER TO fleet_owner` en la base de la aplicación **y en `template1`**, para que las bases `test_*` creadas por el rol de pruebas también tengan `public` de `fleet_owner` y las migraciones con `SET ROLE fleet_owner` puedan crear objetos y hacer el `GRANT CREATE` temporal del tipo 3.
  - **Tablas futuras**: `ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner IN SCHEMA public GRANT SELECT, INSERT, UPDATE ON TABLES TO fleet_app` (y `USAGE, SELECT ON SEQUENCES`) en `src/database/initdb/`, ejecutado en la base de la aplicación **y en `template1`**: los privilegios por defecto son de cada base, y así las bases `test_*` que crean las pruebas los heredan. El `DELETE` de una tabla no protegida, la retirada de `UPDATE` en las tablas de solo inserción y el `UPDATE` por columnas de las dos tablas de la lista cerrada se conceden o revocan en la migración que crea la tabla (o la columna), con `RunSQL` y `reverse_sql` (son privilegios, no objetos nuevos: no amplían la lista cerrada).
  - **Pruebas**: pytest-django necesita crear la base `test_*`. En desarrollo y pruebas, un rol de pruebas distinto (con `CREATEDB`) definido solo en `compose.override.yaml`; en producción ningún rol de la aplicación tiene `CREATEDB`.
    - **La propiedad se reproduce en pruebas**: el rol de pruebas es miembro de `fleet_owner` y de `fleet_app`, y la configuración de pruebas ejecuta `SET ROLE fleet_owner` en cada conexión a la base `test_*` (manejador de la señal `connection_created` que comprueba el nombre de la base; la conexión de mantenimiento que crea la base no lo hace). Así las migraciones crean tablas, funciones y disparadores con propietario `fleet_owner`, como en producción, y se aplican sus privilegios por defecto y los `GRANT`/`REVOKE` de cada migración.
    - **Prueba de privilegios** (integración): primero comprueba que el propietario de cada tabla de negocio es `fleet_owner` (`pg_tables.tableowner`); si no, falla, porque el resto de la prueba no tendría sentido. Después, con `has_table_privilege('fleet_app', …)`, comprueba en positivo lo que sí debe tener (`SELECT`, `INSERT`, `UPDATE` en las tablas de negocio; `DELETE` en las no protegidas; `INSERT`, `SELECT` en las de solo inserción; `USAGE` en las secuencias) y en negativo lo que no (`TRUNCATE`, `REFERENCES`, `TRIGGER` en todas; `DELETE` en las protegidas; `UPDATE`, `DELETE` en las de solo inserción). En las dos tablas con `UPDATE` por columnas, `has_table_privilege(…, 'UPDATE')` es falso y la comprobación es por columna (`has_column_privilege`): en `vehicles_vehicle`, positiva en todas salvo `current_odometer_km`; en `vehicles_odometer_reading`, positiva solo en las de anulación (y de confirmación, si existen) y negativa en las demás. Para al menos una tabla protegida, la auditoría, otra tabla de solo inserción, `current_odometer_km` y `reading_km`, lo confirma ejecutando la sentencia con `SET ROLE fleet_app` y esperando `InsufficientPrivilege`. Comprueba además, de `fleet_odometer_writer`: que no tiene `rolcanlogin`; que sus únicos privilegios sobre tablas y columnas son los de §1 (Roles), leídos con `aclexplode` de `pg_class.relacl` y `pg_attribute.attacl`, y que no conserva `CREATE` en el esquema; y sus miembros: en `pg_auth_members` su único miembro directo es `fleet_owner`, y `pg_has_role('fleet_app', 'fleet_odometer_writer', 'MEMBER')` es falso.
  - Los scripts de creación de roles, privilegios por defecto y extensiones viven en `src/database/initdb/` (database-engineer); el reparto de credenciales entre contenedores lo implementa devops-engineer en la Fase 2 según `infra.md` §1.
- **Qué valida la base y qué el servicio**: las restricciones declarativas de `Meta.constraints` (`CHECK`, únicas, exclusiones) no se vuelven a programar en el servicio. El servicio llama a `Model.validate_constraints()` (o `full_clean()`) para dar el error accionable antes de escribir, y además traduce el `IntegrityError` que llegue por concurrencia a un error tipado de `core.errors` según el **nombre de la restricción** (`exc.__cause__.diag.constraint_name` en psycopg 3), con un mapa nombre → código de error por app. Solo las reglas creadas por `RunSQL` (FK compuestas, disparadores) necesitan, si se quiere un mensaje propio, una comprobación en el servicio, y también se traducen por nombre. Las reglas de negocio compuestas que dependen de decisiones del usuario (política de elegibilidad de la asignación, efectos de una inspección o de una retención) van en el servicio con `select_for_update`, nunca en disparadores ni en restricciones.

### Qué se crea con `migrations.RunSQL` (lista cerrada)
Django 6.1 no crea claves foráneas de varias columnas, disparadores ni vistas. Solo estos objetos van por `RunSQL`; cualquier otro exige cambiar esta regla (aprobación del usuario) o un ADR. **No se usa `django-pgtrigger`** ni otra dependencia para disparadores: sería una dependencia de producción nueva.

1. **Claves foráneas compuestas**, para dos fines con la misma técnica:
   - *coherencia de tipo*: unidad ↔ tipo de unidad motorizado o remolcado, enganche ↔ regla de enganche entre tipos, documento ↔ nivel del tipo de documento;
   - *coherencia de pertenencia*: la fila referenciada pertenece al mismo padre que la fila origen (p. ej. la licencia renovada y el saldo de puntos son del mismo conductor, la tarea es del plan del registro, las inspecciones de entrega y recepción son de la unidad de la asignación, la foto y la retención de un elemento son de la misma inspección). El destino declara `UniqueConstraint` sobre `(id, <padre>_id)`.
   Las dos cumplen las mismas condiciones:
   - El modelo declara la FK simple de Django (para navegar con el ORM y para que el autodetector la conozca) y, en el modelo destino, el `UniqueConstraint` sobre las columnas referenciadas (`(id, is_motorized)`, `(id, level)`, `(id, driver_id)`…).
   - La FK compuesta respeta la dirección del grafo de módulos como cualquier otra FK (§3).
   - Solo la FK compuesta va en `RunSQL`, en la misma migración que crea la tabla origen o en la siguiente, con nombre explícito `<tabla>_<columnas>_fk` (≤ 63 caracteres), `ON DELETE RESTRICT` y `ON UPDATE RESTRICT` salvo justificación en `docs/database/`, y `reverse_sql` que la elimina.
   - **No `DEFERRABLE`**: la violación aparece en la sentencia que la causa y el servicio la traduce por nombre. Si un caso concreto necesita diferirla (inserción circular en una transacción), se justifica en la ficha de la tabla.
2. **Disparadores**, exactamente estos cinco tipos:
   1. rechazar el borrado físico en las tablas protegidas: `DELETE` (disparador `BEFORE DELETE ... FOR EACH ROW`) y `TRUNCATE` (disparador `BEFORE TRUNCATE ... FOR EACH STATEMENT`);
   2. solo inserción: rechazar `UPDATE` y `DELETE` (por fila) y `TRUNCATE` (por sentencia) en la tabla de auditoría y en las demás tablas de solo inserción (§1). Sustituye al tipo 1 en esas tablas, no se suma;
   3. kilometraje, con **dos funciones y tres disparadores** en `vehicles_odometer_reading`, para que el privilegio elevado cubra solo la escritura de `current_odometer_km`.
      - **Qué vale `current_odometer_km`**: siempre el `reading_km` de la **última lectura vigente** de la unidad, es decir, no anulada (y confirmada, si P5 crea la confirmación posterior) en **orden de registro** (`id` descendente). Es el orden en que el `BEFORE INSERT` encadena `previous_km` y en que la restricción de no decrecimiento compara cada lectura, así que el valor es siempre el final de la cadena que ha comprobado la base. Si P5 admite lecturas con fecha anterior a la última con otro criterio de orden, cambia esta regla (función, privilegios y pruebas).
      - `vehicles_odometer_reading_previous_km_fn` / `_trg` (`BEFORE INSERT`, `SECURITY INVOKER`):
        - lee la fila del vehículo con `SELECT ... FOR UPDATE`. Es defensa en profundidad, porque el servicio ya la bloquea; `fleet_app` puede bloquearla porque tiene `UPDATE` sobre otras columnas;
        - rechaza la lectura de una unidad `DERIVED`;
        - después del bloqueo (con una instantánea nueva), rechaza con un error codificado y reintentable la lectura si ya existe otra de la unidad con `id` mayor. Eso solo ocurre si una inserción concurrente sin el bloqueo del servicio obtuvo su `id` antes y fue adelantada; así el orden de `id` es siempre el de la cadena;
        - fija `previous_km := current_odometer_km`.
      - `vehicles_odometer_reading_apply_km_fn`: **recalcula** `current_odometer_km` desde la tabla con el criterio anterior; nunca copia `NEW.reading_km`. Es la **única función `SECURITY DEFINER`** del esquema (excepción cerrada, más abajo) y la llaman dos disparadores (PostgreSQL no admite `OLD` en el `WHEN` de un disparador de `INSERT`):
        - `vehicles_odometer_reading_apply_km_trg`: `AFTER INSERT ... FOR EACH ROW`. Si P5 crea la confirmación posterior, lleva `WHEN (NEW.is_confirmed)`, solo para no recalcular en balde: el filtro de la consulta ya excluye las lecturas sin confirmar;
        - `vehicles_odometer_reading_apply_km_update_trg`: `AFTER UPDATE OF voided_at ... FOR EACH ROW WHEN (OLD.voided_at IS DISTINCT FROM NEW.voided_at)`; si P5 crea la confirmación posterior, `UPDATE OF voided_at, is_confirmed` y el `WHEN` añade `OR OLD.is_confirmed IS DISTINCT FROM NEW.is_confirmed`.
      - **Anular o corregir la última lectura** (p. ej. 150000 tecleado en lugar de 15000): al anularla, el valor vuelve al de la lectura vigente anterior y la correcta se registra como lectura normal. También vale registrar primero la correcta como corrección autorizada (`docs/database/`) y anular después la equivocada. En los dos casos el valor final es el correcto y ninguna lectura se edita.
      - **Si no queda ninguna lectura vigente**, el recálculo da `NULL` y la restricción de `vehicles_vehicle` que exige `current_odometer_km` en las unidades que no son `DERIVED` (`docs/database/`) rechaza la anulación. Una unidad con odómetro u hubodómetro conserva siempre al menos una lectura vigente: para corregir la única, primero se registra la corrección y después se anula la equivocada. El servicio lo comprueba antes para dar un error accionable.
      - `vehicle_id` y `reading_km` son inmutables tras la inserción (§1, Roles), así que ningún `UPDATE` de `fleet_app` cambia un kilometraje sin pasar por el `BEFORE INSERT`. El disparador de `UPDATE` solo se activa con la anulación (o la confirmación) y recalcula desde la tabla;
   4. filas anuladas inmutables: rechazar `UPDATE` de una fila con `voided_at` informado;
   5. inspecciones finalizadas inmutables: rechazar `UPDATE` de una inspección finalizada y de sus resultados, salvo por el procedimiento de corrección que define `docs/database/`. **Incluye la versión de plantilla publicada o retirada**: la inspección referencia la versión exacta y no copia los textos, así que esa versión forma parte del historial de la inspección y cambia por el mismo motivo. En la versión, el disparador solo admite la transición `PUBLISHED → RETIRED`; en sus secciones y elementos rechaza `INSERT`, `UPDATE` y `DELETE` cuando la versión no está en borrador. No es un sexto tipo.
   - **El anti-`TRUNCATE` no es un sexto tipo**: es la misma regla que los tipos 1 y 2 (no borrar historial ni auditoría), con el mismo motivo de cambio y el mismo código de error. PostgreSQL solo admite `TRUNCATE` en disparadores por sentencia, así que cada tabla de los tipos 1 y 2 lleva **una función y dos disparadores**: `<tabla>_<regla>_trg` (por fila) y `<tabla>_<regla>_truncate_trg` (por sentencia); la función distingue `TG_OP`. El tipo 3 lleva dos funciones y tres disparadores (arriba). Los tipos 4 y 5 llevan una función y un disparador.
   - Función `<tabla>_<regla>_fn()` y disparador(es) `<tabla>_<regla>_trg`, en `RunSQL` con `reverse_sql` que elimina todos. Las funciones son `SECURITY INVOKER` (el valor por defecto, escrito de forma explícita), salvo la única excepción del punto siguiente, y fijan `SET search_path = pg_catalog, public`, para que ningún objeto con el mismo nombre en otro esquema las suplante. El mensaje de error del disparador lleva un código (`ERRCODE` y texto estable) que `core.errors` traduce.
   - **Excepción `SECURITY DEFINER`, cerrada a `vehicles_odometer_reading_apply_km_fn`**: el rol de ejecución no tiene `UPDATE` sobre `current_odometer_km` (§1, Roles), así que la función que la escribe se ejecuta con los privilegios de su propietario. Salvaguardas obligatorias, todas en la misma migración y revertidas por su `reverse_sql`:
     - propietario `fleet_odometer_writer` (`NOLOGIN`, solo los privilegios de columna que necesita el recálculo; §1, Roles), **nunca** `fleet_owner`. La función se crea como `fleet_owner` y se le cambia el dueño con `ALTER FUNCTION ... OWNER TO fleet_odometer_writer`; como PostgreSQL exige que el nuevo dueño tenga `CREATE` en el esquema, la migración hace `GRANT CREATE ON SCHEMA public` a ese rol justo antes y `REVOKE` justo después;
     - `SET search_path = pg_catalog, public, pg_temp` (con `pg_temp` **al final**: si no se nombra, PostgreSQL busca primero en el esquema temporal de la sesión, que el rol de ejecución sí puede crear) y nombres de tabla calificados (`public.vehicles_vehicle`);
     - cuerpo `LANGUAGE plpgsql` con **dos sentencias fijas, sin ramas**, y `RETURN NULL`:
       ```sql
       PERFORM 1 FROM public.vehicles_vehicle WHERE id = NEW.vehicle_id FOR UPDATE;
       UPDATE public.vehicles_vehicle
          SET current_odometer_km = (
              SELECT r.reading_km FROM public.vehicles_odometer_reading AS r
               WHERE r.vehicle_id = NEW.vehicle_id AND r.voided_at IS NULL
               ORDER BY r.id DESC LIMIT 1)
        WHERE id = NEW.vehicle_id;
       ```
       Si P5 crea la confirmación posterior, la subconsulta añade `AND r.is_confirmed`. El bloqueo va en una sentencia propia porque en `READ COMMITTED` cada sentencia de la función toma una instantánea nueva: si dos anulaciones concurrentes de la misma unidad se esperan en el bloqueo, la segunda recalcula viendo ya la primera. **Sin SQL dinámico** (`EXECUTE`, `format`) y sin leer más tablas ni columnas que las concedidas a su rol;
     - `REVOKE EXECUTE ON FUNCTION ... FROM PUBLIC` (el disparador se dispara igual: PostgreSQL comprueba `EXECUTE` solo al crear el disparador);
     - prueba de presencia y de comportamiento (§4).
     Cualquier otra función `SECURITY DEFINER`, otra columna derivada u otro propietario exigen cambiar esta regla con aprobación del usuario.
3. **Vistas**: solo con justificación escrita en `docs/database/` (consulta que el ORM no puede expresar o SQL crudo que necesite `reports`), con modelo `managed=False` y `reverse_sql`. El kilometraje derivado **no** es una vista: es el selector único de `vehicles` (`docs/ARCHITECTURE.md` §Kilometraje de las unidades).

Cada objeto creado por `RunSQL` tiene una **prueba de presencia** que consulta `pg_constraint`, `pg_trigger` o `pg_views` por su nombre y falla si falta, más una prueba de comportamiento (§4).
- Tipos: dinero `NUMERIC(12,2)` (`DecimalField`); kilometraje `integer`/`bigint` en km; fechas de vencimiento `date`; marcas de tiempo `timestamptz`; valores enumerados como `TextChoices` con `CheckConstraint`; datos semiestructurados (valores de auditoría, parámetros de reglas) en `jsonb`.
- Identificadores: clave primaria `bigint` autoincremental (`BigAutoField`); un `uuid` adicional solo en dos casos, que nunca son el mismo valor:
  - `client_request_id`: lo genera el navegador para que un reenvío de inspecciones y fotos no duplique el registro (no hay modo sin conexión). La unicidad en la base es la que fije `docs/database/`; el servicio **solo devuelve el registro existente si lo creó el mismo actor**. Si el UUID pertenece a otro actor responde `Conflict` sin datos del registro (evita un IDOR a través de la clave de idempotencia).
  - `storage_key`: nombre del archivo de un adjunto en disco. Lo genera **siempre el servidor** (`uuid4`), nunca se acepta del cliente y no se expone en la API.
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
- **Sin relaciones polimórficas genéricas** (`GenericForeignKey`) para datos de negocio: FK reales.
- **Dirección de las FK = dirección del grafo de módulos** (`docs/ARCHITECTURE.md` §Reglas de dependencia): una tabla solo apunta a tablas de su app o de apps inferiores. **Única excepción, cerrada**: las columnas de actor (`created_by`, `voided_by`, `actor_id`, `authorized_by`…) de cualquier app pueden apuntar al modelo de usuario mediante `settings.AUTH_USER_MODEL`, con `on_delete=PROTECT` y sin importar `users` (`docs/ARCHITECTURE.md` §Reglas de dependencia, regla 5). La prueba de dirección de FK admite ese destino y ningún otro. **La tabla genérica vive en el módulo inferior y el vínculo con el registro de dominio vive en el módulo de ese dominio** (§Vínculos entre módulos): adjuntos como modelo abstracto de `core` más una tabla concreta por módulo con FK `NOT NULL`; alertas con `<dominio>_alert_link(alert_id UNIQUE, <registro>_id)`; retenciones y cambios de estado de la unidad sin FK al origen, con la FK en el registro superior que los causa. No se usan arcos exclusivos de FK nulas que apunten hacia módulos superiores.
- **Catálogos**: cada uno en la app dueña de su significado (`docs/ARCHITECTURE.md` §Dónde viven los catálogos), con el bloque común (código, nombre, activo, orden, trazabilidad) como modelo abstracto de `core`. Un valor referenciado no se borra: se desactiva.

## 4. Frameworks de testing
- Unitarias: pruebas de restricciones y disparadores con `pytest-django` sobre PostgreSQL efímero, nunca SQLite (insertar datos que violan la restricción y esperar `IntegrityError` con el nombre de restricción esperado) en `apps/<app>/tests/test_models_<tema>.py` → comando `test_unit`.
- Presencia de los objetos de `RunSQL`: una prueba por app consulta `pg_constraint` y `pg_trigger` (y `pg_views` si hay vistas) con la lista de nombres que la app declara y falla si alguno falta (en los tipos 1 y 2, los dos disparadores). La de comportamiento incluye un `TRUNCATE` ejecutado con el rol propietario, que el disparador rechaza.
- `SECURITY DEFINER`: una prueba consulta `pg_proc` en el esquema y falla si el conjunto de funciones con `prosecdef` no es exactamente `{vehicles_odometer_reading_apply_km_fn}`, si su dueño no es `fleet_odometer_writer`, si `proconfig` no fija `search_path=pg_catalog, public, pg_temp` o si `has_function_privilege('fleet_app', …, 'EXECUTE')` es verdadero. La presencia del tipo 3 comprueba sus tres disparadores. La de comportamiento, con `SET ROLE fleet_app`:
  - insertar una lectura actualiza `current_odometer_km`;
  - con lecturas de 14800 y 150000, anular la de 150000 deja 14800; después, una lectura normal de 15000 (menor que la anulada) se acepta y deja 15000;
  - registrar una corrección decreciente y anular después la lectura equivocada deja el valor de la corrección;
  - anular una lectura que no es la última no cambia el valor;
  - anular la única lectura vigente se rechaza por la restricción de `vehicles_vehicle`;
  - si P5 crea la confirmación posterior, insertar una lectura sin confirmar no cambia el valor y confirmarla sí;
  - un `UPDATE` directo de `current_odometer_km`, de `reading_km` o de `vehicle_id` da `InsufficientPrivilege`.
- Escritura por columnas (§1, Roles): con `SET ROLE fleet_app`, los servicios de `vehicles` que editan una unidad y anulan una lectura terminan sin error, y un `save()` sin `update_fields` sobre una unidad existente da `InsufficientPrivilege` (prueba de `services`, backend-developer).
- Privilegios del rol de ejecución: prueba de integración con migraciones ejecutadas como `fleet_owner`, comprobación de propietario y comprobaciones positivas y negativas (§1, Roles, Pruebas).
- Concurrencia de restricciones entre filas (exclusiones, únicas parciales, `select_for_update`): pruebas con dos transacciones reales (`testing.md` §3). En el kilometraje, además, sin el bloqueo del servicio: dos anulaciones concurrentes de la misma unidad, y dos inserciones concurrentes, en las que la segunda espera o se rechaza por fuera de orden. En ningún caso `current_odometer_km` queda distinto de la última lectura vigente.
- Integración: aplicar todas las migraciones desde cero sobre PostgreSQL efímero forma parte de `test_integration` (la base de pruebas se crea con migraciones, no con `--nomigrations`).
- `build` ejecuta `makemigrations --check --dry-run`: un cambio de modelo sin migración rompe el build.
- Las migraciones de datos llevan prueba de ida y, si son reversibles, de vuelta.

## 5. Convenciones de nomenclatura
| Elemento | Convención | Ejemplo |
|---|---|---|
| Archivos | migraciones `NNNN_<descripcion_snake>.py` | `0003_add_tire_position_constraint.py` |
| Clases / tipos | modelos `PascalCase` en singular | `OdometerReading`, `VehicleDocument` |
| Funciones / variables | campos `snake_case`, unidades en el nombre | `odometer_km`, `expires_on`, `cost_usd` |
| Tablas / columnas (BD) | `Meta.db_table` explícito: `<app>_<entidad_en_snake_case_singular>`; si la entidad empieza por el nombre de la app no se repite; columnas `snake_case`; FK `<rol>_id` | `vehicles_odometer_reading`, `maintenance_record`, `audit_log`, `authorized_by_id` |
| Restricciones | `<tabla>_<regla>_<tipo>` (`_uniq`, `_chk`, `_excl`, `_fk`), ≤ 63 caracteres, nombre explícito siempre | `assignments_assignment_vehicle_overlap_excl` |
| Índices | `<tabla>_<columnas>_idx`, ≤ 63 caracteres | `alerts_alert_status_type_idx` |
| Disparadores | función `<tabla>_<regla>_fn`, disparador `<tabla>_<regla>_trg` | `audit_log_append_only_trg` |
| Valores codificados | mayúsculas en inglés (`TextChoices`); la etiqueta en español la pone la aplicación | `AVAILABLE`, `SAFETY_SUSPENDED` |
| Fechas / horas | `*_on` para `date`, `*_at` para `timestamptz` | `expires_on`, `voided_at` |

## 6. Herramientas de análisis estático
- Linter / formateador: el de `backend.md` (`ruff`, `mypy`) cubre modelos y migraciones → comando `lint`. `makemigrations --check` en `build`.
- Seguridad / dependencias: `pip-audit` cubre `psycopg`; revisión de privilegios de roles por security-engineer en tareas R3 → comando `security_scan`.
