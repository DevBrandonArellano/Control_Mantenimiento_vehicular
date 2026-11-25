# Dominio 12 — Enganche y kilometraje de unidades remolcadas

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 13. Reglas de integridad: [`../integrity.md`](../integrity.md) § 12 y § 13. Tipos de unidad y reglas de enganche: [`02-vehicles.md`](02-vehicles.md) y [`11-catalogs.md`](11-catalogs.md).
> Fuente: `docs/PROJECT.md` (Alcance › Incluido, flota mixta e historial de enganche) y `docs/ROADMAP.md` MILESTONE-03; decisión del usuario del 2026-11-24 (`CHANGE:flota-quito-remolques`). La especificación (`docs/SPEC_ORIGINAL.md`) no trata los remolques; sus reglas de kilometraje (sección 3) y de anulación lógica (sección 12) se aplican también aquí. Fase 3 (MILESTONE-03), app `vehicles` (agrupación ENG de `docs/ARCHITECTURE.md`, "Kilometraje de las unidades").
> Preguntas que condicionan este dominio, todas sin respuesta: **P55** (remolcados por cabezal y qué tipos remolcan; DB-6 y DB-15), **P57** [SO] (kilometraje derivado: precedencia, kilometraje inicial, correcciones, enganche de duración cero, cambio de instrumento; DB-12) y **P63** [SO] (estado y retención de las unidades al enganchar; DB-13 parte 1). El esquema admite cualquier respuesta a las tres; lo que este documento marca como **SUPUESTO** es provisional y no se trata como aprobado.

## `vehicles_coupling`
Periodo en que una unidad remolcada (semirremolque o remolque) estuvo enganchada a un cabezal, con el kilometraje del cabezal al enganchar y al desenganchar. No se borra; un enganche registrado por error se anula (**[V]**).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `towing_vehicle_id` | `bigint` | NO | | Cabezal. FK compuesta (ver abajo) |
| `towing_unit_type_id` | `bigint` | NO | | Tipo del cabezal, copiado y garantizado por FK compuesta |
| `towed_vehicle_id` | `bigint` | NO | | Unidad remolcada. FK compuesta |
| `towed_unit_type_id` | `bigint` | NO | | Tipo de la remolcada, copiado y garantizado por FK compuesta |
| `hitch_position` | `smallint` | NO | | Posición de la unidad en el tren (1 = la primera detrás del cabezal). **Sin valor por defecto**: la fija el servicio. Permite uno o varios remolcados a la vez sin cambiar el esquema (P55, DB-6) |
| `coupled_at` | `timestamptz` | NO | | Desde |
| `uncoupled_at` | `timestamptz` | SÍ | | Hasta. Nulo mientras sigue enganchada |
| `towing_km_at_coupling` | `integer` | NO | | Kilometraje del cabezal al enganchar |
| `towing_km_at_uncoupling` | `integer` | SÍ | | Kilometraje del cabezal al desenganchar |
| `coupling_reading_id` | `bigint` | SÍ | | FK `vehicles_odometer_reading` `RESTRICT`. Lectura del cabezal registrada al enganchar (`source = 'COUPLING'`), si la hubo. Nula en enganches históricos cargados sin lectura |
| `uncoupling_reading_id` | `bigint` | SÍ | | FK `vehicles_odometer_reading` `RESTRICT`. Lectura al desenganchar (`source = 'UNCOUPLING'`) |
| `combination_configuration_id` | `bigint` | SÍ | | FK `vehicles_axle_configuration` `RESTRICT`. Configuración del conjunto que forman (p. ej. `3S2`), si se registra (DB-14 ↔ P35) |
| `coupled_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT`. Quién registró el enganche |
| `uncoupled_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Quién registró el desenganche |
| `notes` | `text` | SÍ | | |
| `coupling_period` | `tstzrange` | NO | generada | Columna generada almacenada: `tstzrange(coupled_at, uncoupled_at, '[)')`. Abierta hacia el futuro mientras no hay desenganche |
| bloques **[T]**, **[A]** y **[V]** | | | | |

### Restricciones
- **FK compuestas** (creadas con `RunSQL` según [`../README.md`](../README.md) § 9.2: sin `DEFERRABLE`, con `reverse_sql` y prueba de presencia):
  - `vehicles_coupling_towing_fk`: `(towing_vehicle_id, towing_unit_type_id) → vehicles_vehicle (id, unit_type_id)` `RESTRICT`.
  - `vehicles_coupling_towed_fk`: `(towed_vehicle_id, towed_unit_type_id) → vehicles_vehicle (id, unit_type_id)` `RESTRICT`.
  - **`vehicles_coupling_rule_fk`**: `(towing_unit_type_id, towed_unit_type_id) → vehicles_unit_type_coupling_rule (towing_unit_type_id, towed_unit_type_id)` `RESTRICT`.
  - Juntas garantizan, sin disparadores, que **solo una unidad motorizada que puede remolcar actúa como cabezal** y que solo se engancha una unidad remolcada de un tipo admitido para ese cabezal. La cadena es: el enganche lleva el tipo real de cada unidad (FK a `(id, unit_type_id)`), el par de tipos existe como regla, y la regla solo admite tipo motorizado → tipo remolcado ([`02-vehicles.md`](02-vehicles.md)). Que la regla esté **activa** al enganchar lo comprueba el servicio: desactivar una regla no invalida el historial.
- `vehicles_coupling_distinct_chk`: `towing_vehicle_id <> towed_vehicle_id`.
- `vehicles_coupling_uncoupling_chk`: `(uncoupled_at IS NULL) = (towing_km_at_uncoupling IS NULL) AND (uncoupled_at IS NULL) = (uncoupled_by_id IS NULL)`. Desde y hasta, y el kilometraje de cada extremo, van juntos.
- `vehicles_coupling_order_chk`: `uncoupled_at IS NULL OR (uncoupled_at >= coupled_at AND towing_km_at_uncoupling >= towing_km_at_coupling)`. Un tramo nunca resta kilómetros. Admite un enganche de duración cero (mismo instante, 0 km): si se permite o no es **P57** (E1), y el rechazo, si el usuario lo decide, lo aplica el servicio. Un rango `[t, t)` es vacío y no se solapa con ningún otro, así que no interfiere con las exclusiones.
- `vehicles_coupling_km_chk`: `towing_km_at_coupling >= 0`.
- `vehicles_coupling_hitch_chk`: `hitch_position >= 1`. **Corrección del 2026-11-25** (hallazgo de software-architect en la revisión de TASK-002): se retira el `CHECK (hitch_position = 1)` de la versión anterior, que fijaba en la base "un remolcado por cabezal", una respuesta a P55 que el usuario no ha dado. El esquema admite cualquier respuesta:
  - un remolcado por cabezal: el servicio solo registra la posición 1 y la exclusión siguiente impide dos a la vez;
  - varios: el servicio admite posiciones 2, 3… hasta el máximo que el usuario fije por tipo de cabezal (columna nueva nula en `vehicles_unit_type`, cambio compatible).
  Mientras no haya respuesta, el servicio no ofrece una segunda posición (la operación no se habilita), y ninguna prueba trata el límite como regla aprobada (AC-ENG-03 de TASK-002). La Fase 3 no empieza sin la respuesta a P55.
- **`vehicles_coupling_towed_overlap_excl`**: `EXCLUDE USING gist (towed_vehicle_id WITH =, coupling_period WITH &&) WHERE (voided_at IS NULL)`. **Una unidad remolcada no está enganchada a dos cabezales a la vez**, ni hoy ni en el historial (no se puede registrar con fecha atrasada un enganche que se cruce con otro). Es un hecho físico, no una regla de negocio.
- **`vehicles_coupling_hitch_overlap_excl`**: `EXCLUDE USING gist (towing_vehicle_id WITH =, hitch_position WITH =, coupling_period WITH &&) WHERE (voided_at IS NULL)`. Un cabezal no tiene dos unidades en la misma posición a la vez (hecho físico).
- `vehicles_coupling_coupling_reading_uniq` y `..._uncoupling_reading_uniq`: `UNIQUE` sobre cada FK de lectura (una lectura proviene de un único registro).
- Coherencia **[V]**. Rangos semiabiertos `[)`: desenganchar a las 10:00 y enganchar otro cabezal a las 10:00 no se solapan.
- `ExclusionConstraint` nativas de Django; requieren la extensión `btree_gist` (`BtreeGistExtension()` en la migración), como las demás exclusiones.

### Validaciones que cruzan tablas (servicio)
Todas en el servicio de `vehicles`, con la fila del cabezal y la de la remolcada bloqueadas (`select_for_update`). No hay disparador: no están en la lista cerrada de `database.md` § 1.
- La lectura de enganche o desenganche pertenece al cabezal, y `towing_km_at_coupling` y `towing_km_at_uncoupling` coinciden con su `reading_km`.
- El kilometraje del cabezal declarado al enganchar no supera el kilometraje del cabezal en ese instante, para que el tramo abierto no reste kilómetros (ver "Cálculo"). Si además debe ser coherente con las lecturas anteriores y posteriores del cabezal, o crear una lectura cuando las supera, es **P57** (E4, en relación con P5).
- Al enganchar, la regla de tipos está activa.
- Al anular una lectura del cabezal (servicio de anulación de lecturas, con la misma fila del cabezal bloqueada): no se anula una lectura referenciada por un enganche vigente ni una que deje negativo un tramo abierto ([`../integrity.md`](../integrity.md) § 3, "Anular una lectura de un cabezal").
- Si se puede enganchar una unidad dada de baja, fuera de servicio, suspendida, en mantenimiento o con una retención abierta: **pendiente (P63, DB-13 parte 1)**. Hasta la respuesta no se implementa ni el rechazo ni el permiso.
- Enganche y desenganche se registran en `audit_log` (`COUPLE`, `UNCOUPLE`) en la misma transacción.

### Índices
- Los GiST de las dos exclusiones sirven "¿a qué cabezal estaba enganchado el semirremolque S en la fecha T?" (`towed_vehicle_id = S AND coupling_period @> T`) y "¿qué arrastraba el cabezal C en la fecha T?".
- `vehicles_coupling_towed_history_idx` `(towed_vehicle_id, coupled_at DESC) WHERE voided_at IS NULL`: historial de enganches de la ficha de la unidad remolcada y cálculo de su kilometraje derivado (selector siguiente). Sustituye al índice de la FK.
- `vehicles_coupling_towing_open_idx` `(towing_vehicle_id) WHERE uncoupled_at IS NULL AND voided_at IS NULL`: qué arrastra hoy un cabezal (pantalla de la unidad, validación de una corrección de kilometraje del cabezal y, si P53 y P54 lo piden, validación de la asignación).
- Volumen: decenas de enganches por unidad remolcada al año (ver [`../README.md`](../README.md) § 12). Tabla pequeña.

### Correcciones
- Un enganche no se edita. Si sus fechas o kilómetros eran erróneos, se **anula** (**[V]**: quién, cuándo, por qué) y se registra el correcto, en una sola transacción auditada como `COUPLING_CORRECTION` (los dos registros de auditoría comparten `request_id`). La exclusión parcial (`WHERE voided_at IS NULL`) permite que el registro correcto ocupe el hueco del anulado.
- Corregir un enganche cambia el kilometraje derivado de la remolcada (incluso a la baja). Quién lo hace y con qué autorización es **P57** (anulación y corrección de enganches); el esquema solo exige que quede registrado quién anuló y por qué (**[V]**).

## Kilometraje de las unidades remolcadas

### Fuente de verdad
| `distance_source` de la unidad | Fuente de verdad | Dónde vive |
|---|---|---|
| `ODOMETER` (motorizada) | Lecturas propias del odómetro | `vehicles_odometer_reading` y `vehicles_vehicle.current_odometer_km` |
| `HUBODOMETER` (remolcada con hubodómetro) | Lecturas propias del hubodómetro. Los enganches se registran igual (historial), pero **no** alimentan su kilometraje | Las mismas tablas, con las mismas reglas (monótono, corrección autorizada) |
| `DERIVED` (remolcada sin hubodómetro) | **Los enganches**: `derived_initial_km` + kilómetros recorridos por los cabezales mientras estuvo enganchada | `vehicles_coupling` y `vehicles_vehicle.derived_initial_km`; ningún valor derivado se almacena |

**SUPUESTO (pendiente de confirmar, P57)**: una unidad tiene una sola fuente a la vez, la que fija `distance_source`, y en una remolcada con hubodómetro manda su lectura propia (opción (a) de P57). P57 recomienda además una alerta si el hubodómetro discrepa del derivado más de un margen (opción (c)). El esquema admite cualquiera de las tres opciones de P57 sin cambios: (a) es el diseño actual; (b) sería registrar esas unidades como `DERIVED`; (c) añade al selector el cálculo derivado de una unidad `HUBODOMETER` (los enganches ya se registran) y un tipo de alerta con su umbral, sin columnas nuevas. El kilometraje inicial de una remolcada (`derived_initial_km` o su primera lectura) también es P57. Cambiar de fuente (instalar o sustituir un hubodómetro) es **DB-12 ↔ P57** (y P5 y P45 para los odómetros).

### Cálculo: selector único `with_unit_km(at=None)` de `vehicles`
**Corrección del 2026-11-25** (revisión de software-architect, ISSUE-009, y `database.md` § 1): la vista SQL `vehicles_unit_odometer` de la versión anterior **se retira**. El kilometraje de cualquier unidad tiene una sola definición: el selector `with_unit_km(at=None)` de `apps/vehicles/selectors` (`docs/ARCHITECTURE.md`, "Kilometraje de las unidades"), que anota sobre un queryset de unidades la expresión del kilometraje construida con el ORM (`Subquery`, `Sum`, `Coalesce`, `Case`). No hay `RunSQL`, ni modelo `managed = False`, ni una segunda fórmula para el instante pasado. El selector lo escribe `backend-developer`; este documento fija la fórmula y las columnas que la sostienen.

Fórmula (en SQL equivalente, solo como especificación; la implementación es la del ORM):

```text
current_km(unidad U, instante T) =
  si U.distance_source <> 'DERIVED':
      reading_km de la última lectura no anulada (y confirmada, si P5 crea la confirmación
      posterior) de U con recorded_at <= T, ordenando por recorded_at DESC, id DESC
      (T = ahora: U.current_odometer_km, que ordena por id; ver la nota de orden)
  si U.distance_source = 'DERIVED':
      U.derived_initial_km
      + Σ sobre los enganches E de U no anulados con E.coupled_at <= T:
            km_cabezal(fin del tramo) − E.towing_km_at_coupling
        donde fin del tramo = E.uncoupled_at si E está cerrado antes de T;
                              si no, T
        y km_cabezal(fin) = E.towing_km_at_uncoupling si el tramo se cerró antes de T;
                            si no, km del cabezal en T (misma regla, recursiva de un nivel:
                            el cabezal siempre es motorizado, con lecturas propias)
```

- Con `at=None` (T = ahora) da el kilometraje actual; con un instante, el de ese instante (registros con fecha atrasada: un montaje de llanta o un mantenimiento cargados después). Es la misma expresión cortando cada tramo en `T`.
- **Orden de "última lectura"** (regla de stack final de TASK-001, tipo 3): `current_odometer_km`, que es lo que devuelve el selector con `at=None` para una unidad `ODOMETER` o `HUBODOMETER`, es la última lectura vigente en **orden de registro** (`id`); con `at=T` el selector ordena por `recorded_at` (fecha de observación), porque busca el valor observado hasta `T`. Los dos criterios **coinciden mientras `recorded_at` siga el orden de registro**, es decir, mientras ninguna lectura nueva tenga una fecha de observación anterior a la de la última vigente. Si P5 admite lecturas con `recorded_at` anterior a la última, pueden divergir: entonces P5 fija un solo criterio y cambian la regla de stack (función del tipo 3, privilegios y pruebas) o este selector, para que `at=None` y `at=ahora` den siempre lo mismo ([`../integrity.md`](../integrity.md) § 3, Pendiente (P5)).
- **Tipo del resultado**: `SUM` sobre `integer` devuelve `bigint` en PostgreSQL, así que la anotación usa `output_field=BigIntegerField()` (hallazgo de code-reviewer sobre el tipo de la vista retirada). El valor cabe holgadamente en `integer`; las columnas que lo guardan como instantánea (`tires_tire_mount.mounted_odometer_km`, `maintenance_record.odometer_km`) siguen siendo `integer` y el servicio rechaza un valor fuera de rango.
- **Tramo abierto con el cabezal por debajo del kilometraje de enganche** (hallazgo de software-architect): restaría kilómetros. No se recorta en silencio con `GREATEST(…, 0)`: lo impiden el servicio de enganche (el kilometraje declarado no supera el del cabezal en ese instante) y los de corrección y anulación de lecturas del cabezal ([`../integrity.md`](../integrity.md) § 3, "Anular una lectura de un cabezal", y § 13). Una consulta de consistencia en `src/database/scripts/` busca enganches abiertos no anulados cuyo cabezal tiene `current_odometer_km < towing_km_at_coupling`, y enganches no anulados cuya `coupling_reading_id` o `uncoupling_reading_id` apunta a una lectura anulada; se ejecuta en las pruebas de integración (después de los casos de corrección y de anulación del cabezal), tras una restauración o una carga inicial y periódicamente.
- **Tramos cerrados tras corregir el cabezal** — **SUPUESTO (pendiente de confirmar, P57)**: cada tramo cerrado usa los kilómetros guardados en el propio enganche (`towing_km_at_coupling`, `towing_km_at_uncoupling`), así que corregir después una lectura del cabezal que cae dentro de un tramo ya cerrado **no** cambia por sí sola el derivado de la remolcada. P57 recomienda recalcular siempre; el esquema admite esa respuesta sin cambios: recalcular es anular y registrar de nuevo los enganches afectados (`COUPLING_CORRECTION`) en la misma transacción que la corrección del cabezal. Cuál se aplica lo decide el usuario. El tramo **abierto** sí sigue al cabezal al instante, porque su fin es el kilometraje actual del cabezal.
- **Rendimiento**: por unidad, suma unas decenas de filas por un índice (`vehicles_coupling_towed_history_idx`); para toda la flota (evaluador programado), unos miles de filas al año, en una sola consulta con subconsultas correlacionadas. No necesita materializarse. Si el volumen real lo exigiera (evidencia de la Fase 8), se materializaría sin cambiar a los consumidores, que solo conocen el selector.
- **Por qué no se almacena** (decisión que se mantiene de la versión anterior): una columna `current_km` mantenida por disparadores, o una vista materializada, quedaría desfasada entre refrescos o exigiría recalcular en cascada cada vez que cambia una lectura del cabezal, se anula un enganche o se corrige un kilometraje; además, ese disparador no está en la lista cerrada de `database.md` § 1.
- **Por qué selector y no vista**: los demás módulos no consultan tablas ajenas, sino los selectores de `vehicles` (ARCHITECTURE, regla 1 de dependencias), así que el selector ya es el punto único; y una vista solo cubría el valor actual, mientras que el instante pasado necesitaba la misma fórmula en otro sitio. Solo se añadiría una vista si `reports` necesitara SQL crudo, con justificación escrita aquí (`database.md` § 1).

### Cómo alimenta llantas, mantenimiento y alertas
- **Llantas** ([`04-tires.md`](04-tires.md)): `tires_tire_mount.mounted_odometer_km` y `removed_odometer_km` se expresan en el kilometraje **de la unidad en la que está montada la llanta** (el de la remolcada, no el del cabezal), tomado del selector al montar y al desmontar. El desgaste del montaje abierto es `current_km − mounted_odometer_km`. Así una llanta de un semirremolque solo cuenta los kilómetros que el semirremolque recorrió enganchado.
- **Mantenimiento** ([`03-maintenance.md`](03-maintenance.md)): el plan de una remolcada se calcula igual que el de una motorizada, con `current_km` del selector. `maintenance_record.odometer_km` guarda el kilometraje de la unidad intervenida; para una `DERIVED` no hay lectura asociada (`odometer_reading_id` nulo).
- **Alertas**: las reglas `MAINTENANCE_DUE` y `TIRE_WEAR` (de `maintenance` y `tires`) leen el kilometraje solo a través del selector. `vehicles` publica `UnitOdometerChanged` para la unidad y para cada remolcado afectado cuando cambia una lectura del cabezal enganchado o un enganche (ARCHITECTURE, RF-ENG-05).

### Coherencia con el kilometraje no decreciente (sección 3)
- El kilometraje derivado **no decrece** por la operación normal: cada tramo cerrado es `>= 0` (`vehicles_coupling_order_chk`), el tramo abierto crece con el cabezal, y el kilometraje del cabezal no retrocede salvo corrección autorizada.
- Solo puede bajar por una operación autorizada y auditada: anular o corregir un enganche, corregir `derived_initial_km` (`DERIVED_KM_BASE_CORRECTION`) o bajar el kilometraje del cabezal durante un tramo abierto, por corrección a la baja o por anulación de su última lectura. Para este último caso, P57 (E3) pregunta si se admite la bajada del derivado y qué se hace si la corrección o la anulación deja al cabezal por debajo de `towing_km_at_coupling` de un enganche abierto: rechazarla o exigir corregir antes el enganche. Una lectura referenciada por un enganche vigente no se anula fuera de una `COUPLING_CORRECTION` ([`../integrity.md`](../integrity.md) § 3, "Anular una lectura de un cabezal"). Las dos opciones evitan un tramo negativo, que es lo único que el esquema necesita ([`../integrity.md`](../integrity.md) § 13); cuál se aplica queda pendiente de P57.
- Si una corrección deja el kilometraje de la unidad por debajo del `mounted_odometer_km` de un montaje abierto, el servicio lo advierte y la corrección incluye la del montaje, también auditada. No se recalculan en silencio montajes ni mantenimientos ya registrados.
