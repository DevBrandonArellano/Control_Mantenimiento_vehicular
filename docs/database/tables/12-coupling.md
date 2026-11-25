# Dominio 12 — Enganche y kilometraje de unidades remolcadas

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 13. Reglas de integridad: [`../integrity.md`](../integrity.md) § 12 y § 13. Tipos de unidad y reglas de enganche: [`02-vehicles.md`](02-vehicles.md).
> Fuente: `docs/PROJECT.md` (Alcance › Incluido, flota mixta e historial de enganche) y `docs/ROADMAP.md` MILESTONE-03; decisión del usuario del 2026-11-24 (`CHANGE:flota-quito-remolques`). La especificación (`docs/SPEC_ORIGINAL.md`) no trata los remolques; sus reglas de kilometraje (sección 3) y de anulación lógica (sección 12) se aplican también aquí. Fase 3 (MILESTONE-03), app `vehicles`.

## `vehicles_coupling`
Periodo en que una unidad remolcada (semirremolque o remolque) estuvo enganchada a un cabezal, con el kilometraje del cabezal al enganchar y al desenganchar. No se borra; un enganche registrado por error se anula (**[V]**).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `towing_vehicle_id` | `bigint` | NO | | Cabezal. FK compuesta (ver abajo) |
| `towing_unit_type_id` | `bigint` | NO | | Tipo del cabezal, copiado y garantizado por FK compuesta |
| `towed_vehicle_id` | `bigint` | NO | | Unidad remolcada. FK compuesta |
| `towed_unit_type_id` | `bigint` | NO | | Tipo de la remolcada, copiado y garantizado por FK compuesta |
| `hitch_position` | `smallint` | NO | `1` | Posición de la unidad en el tren (1 = la primera detrás del cabezal). Permite varios remolcados a la vez sin cambiar el esquema (DB-6) |
| `coupled_at` | `timestamptz` | NO | | Desde |
| `uncoupled_at` | `timestamptz` | SÍ | | Hasta. Nulo mientras sigue enganchada |
| `towing_km_at_coupling` | `integer` | NO | | Kilometraje del cabezal al enganchar |
| `towing_km_at_uncoupling` | `integer` | SÍ | | Kilometraje del cabezal al desenganchar |
| `coupling_reading_id` | `bigint` | SÍ | | FK `vehicles_odometer_reading` `RESTRICT`. Lectura del cabezal registrada al enganchar (`source = 'COUPLING'`), si la hubo. Nula en enganches históricos cargados sin lectura |
| `uncoupling_reading_id` | `bigint` | SÍ | | FK `vehicles_odometer_reading` `RESTRICT`. Lectura al desenganchar (`source = 'UNCOUPLING'`) |
| `combination_configuration_id` | `bigint` | SÍ | | FK `catalogs_axle_configuration` `RESTRICT`. Configuración del conjunto que forman (p. ej. `3S2`), si se registra (DB-14) |
| `coupled_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT`. Quién registró el enganche |
| `uncoupled_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Quién registró el desenganche |
| `notes` | `text` | SÍ | | |
| `coupling_period` | `tstzrange` | NO | generada | Columna generada almacenada: `tstzrange(coupled_at, uncoupled_at, '[)')`. Abierta hacia el futuro mientras no hay desenganche |
| bloques **[T]**, **[A]** y **[V]** | | | | |

### Restricciones
- **FK compuestas** (creadas con `RunSQL`; ver [`../README.md`](../README.md) § 9):
  - `vehicles_coupling_towing_fk`: `(towing_vehicle_id, towing_unit_type_id) → vehicles_vehicle (id, unit_type_id)` `RESTRICT`.
  - `vehicles_coupling_towed_fk`: `(towed_vehicle_id, towed_unit_type_id) → vehicles_vehicle (id, unit_type_id)` `RESTRICT`.
  - **`vehicles_coupling_rule_fk`**: `(towing_unit_type_id, towed_unit_type_id) → vehicles_unit_type_coupling_rule (towing_unit_type_id, towed_unit_type_id)` `RESTRICT`.
  - Juntas garantizan, sin disparadores, que **solo una unidad motorizada que puede remolcar actúa como cabezal** y que solo se engancha una unidad remolcada de un tipo admitido para ese cabezal. La cadena es: el enganche lleva el tipo real de cada unidad (FK a `(id, unit_type_id)`), el par de tipos existe como regla, y la regla solo admite tipo motorizado → tipo remolcado ([`02-vehicles.md`](02-vehicles.md)). Que la regla esté **activa** al enganchar lo comprueba el servicio: desactivar una regla no invalida el historial.
- `vehicles_coupling_distinct_chk`: `towing_vehicle_id <> towed_vehicle_id`.
- `vehicles_coupling_uncoupling_chk`: `(uncoupled_at IS NULL) = (towing_km_at_uncoupling IS NULL) AND (uncoupled_at IS NULL) = (uncoupled_by_id IS NULL)`. Desde y hasta, y el kilometraje de cada extremo, van juntos.
- `vehicles_coupling_order_chk`: `uncoupled_at IS NULL OR (uncoupled_at > coupled_at AND towing_km_at_uncoupling >= towing_km_at_coupling)`. Un tramo nunca resta kilómetros.
- `vehicles_coupling_km_chk`: `towing_km_at_coupling >= 0`.
- `vehicles_coupling_hitch_chk`: `hitch_position >= 1` y, **SUPUESTO (pendiente de confirmar, DB-6)**, `hitch_position = 1`: un cabezal arrastra una sola unidad a la vez.
- **`vehicles_coupling_towed_overlap_excl`**: `EXCLUDE USING gist (towed_vehicle_id WITH =, coupling_period WITH &&) WHERE (voided_at IS NULL)`. **Una unidad remolcada no está enganchada a dos cabezales a la vez**, ni hoy ni en el historial (no se puede registrar con fecha atrasada un enganche que se cruce con otro).
- **`vehicles_coupling_hitch_overlap_excl`**: `EXCLUDE USING gist (towing_vehicle_id WITH =, hitch_position WITH =, coupling_period WITH &&) WHERE (voided_at IS NULL)`. Un cabezal no tiene dos unidades en la misma posición a la vez. Con `hitch_position = 1` (supuesto de DB-6) equivale a "un remolcado por cabezal"; si el usuario admite varios, basta con retirar el `CHECK (hitch_position = 1)` y fijar el máximo por tipo (ver DB-6). Ninguna de las dos respuestas obliga a rehacer la tabla.
- `vehicles_coupling_coupling_reading_uniq` y `..._uncoupling_reading_uniq`: `UNIQUE` sobre cada FK de lectura (una lectura proviene de un único registro).
- Coherencia **[V]**. Rangos semiabiertos `[)`: desenganchar a las 10:00 y enganchar otro cabezal a las 10:00 no se solapan.
- Requiere la extensión `btree_gist`, como las demás exclusiones.

### Validaciones que cruzan tablas (servicio y, si se aprueban, disparador)
- La lectura de enganche o desenganche pertenece al cabezal, y `towing_km_at_coupling` y `towing_km_at_uncoupling` coinciden con su `reading_km`.
- El kilometraje registrado al enganchar no es superior al kilometraje actual del cabezal en ese momento, y el de desenganche no es inferior al de enganche (lo segundo ya lo da el `CHECK`).
- Al enganchar, la regla de tipos está activa.
- Enganche y desenganche se registran en `audit_log` (`COUPLE`, `UNCOUPLE`) en la misma transacción.

### Índices
- Los GiST de las dos exclusiones sirven "¿a qué cabezal estaba enganchado el semirremolque S en la fecha T?" (`towed_vehicle_id = S AND coupling_period @> T`) y "¿qué arrastraba el cabezal C en la fecha T?".
- `vehicles_coupling_towed_history_idx` `(towed_vehicle_id, coupled_at DESC) WHERE voided_at IS NULL`: historial de enganches de la ficha de la unidad remolcada y cálculo de su kilometraje derivado (vista siguiente). Sustituye al índice de la FK.
- `vehicles_coupling_towing_open_idx` `(towing_vehicle_id) WHERE uncoupled_at IS NULL AND voided_at IS NULL`: qué arrastra hoy un cabezal (pantalla de la unidad, validación de una corrección de kilometraje del cabezal y, si DB-7 y DB-13 lo piden, validación de la asignación).
- Volumen: decenas de enganches por unidad remolcada al año (ver [`../README.md`](../README.md) § 12). Tabla pequeña.

### Correcciones
- Un enganche no se edita. Si sus fechas o kilómetros eran erróneos, se **anula** (**[V]**: quién, cuándo, por qué) y se registra el correcto, en una sola transacción auditada como `COUPLING_CORRECTION` (los dos registros de auditoría comparten `request_id`). La exclusión parcial (`WHERE voided_at IS NULL`) permite que el registro correcto ocupe el hueco del anulado.
- Corregir un enganche cambia el kilometraje derivado de la remolcada (incluso a la baja): es la "corrección autorizada y auditada" de la sección 3 aplicada a una unidad sin instrumento propio. Exige el mismo permiso que la corrección de kilometraje (P5).

## Kilometraje de las unidades remolcadas

### Fuente de verdad
| `distance_source` de la unidad | Fuente de verdad | Dónde vive |
|---|---|---|
| `ODOMETER` (motorizada) | Lecturas propias del odómetro | `vehicles_odometer_reading` y `vehicles_vehicle.current_odometer_km` |
| `HUBODOMETER` (remolcada con hubodómetro) | Lecturas propias del hubodómetro. Los enganches se registran igual (historial), pero **no** alimentan su kilometraje | Las mismas tablas, con las mismas reglas (monótono, corrección autorizada) |
| `DERIVED` (remolcada sin hubodómetro) | **Los enganches**: `derived_initial_km` + kilómetros recorridos por los cabezales mientras estuvo enganchada | `vehicles_coupling` y `vehicles_vehicle.derived_initial_km`; ningún valor derivado se almacena |

Decisión: la lectura propia, cuando existe, prevalece sobre la derivación (es una medición de la propia unidad; la derivación es una estimación que supone que la remolcada recorre lo mismo que su cabezal). Una unidad tiene una sola fuente a la vez, la que fija `distance_source`. Cambiarla (instalar un hubodómetro) es **DB-12**.

### Cálculo: vista `vehicles_unit_odometer`
Vista normal (no materializada) con el kilometraje actual de **toda** unidad, sea cual sea su fuente:

```sql
CREATE VIEW vehicles_unit_odometer AS
SELECT v.id AS vehicle_id,
       v.distance_source,
       CASE WHEN v.distance_source = 'DERIVED'
            THEN v.derived_initial_km + COALESCE(d.towed_km, 0)
            ELSE v.current_odometer_km
       END AS current_km
FROM vehicles_vehicle v
LEFT JOIN LATERAL (
    SELECT SUM(COALESCE(c.towing_km_at_uncoupling, t.current_odometer_km)
               - c.towing_km_at_coupling) AS towed_km
    FROM vehicles_coupling c
    JOIN vehicles_vehicle t ON t.id = c.towing_vehicle_id
    WHERE c.towed_vehicle_id = v.id
      AND c.voided_at IS NULL
) d ON v.distance_source = 'DERIVED';
```

- Tramos cerrados: kilómetros del cabezal entre enganche y desenganche. Tramo abierto: kilómetros del cabezal desde el enganche hasta su lectura actual.
- La lee Django con un modelo no gestionado (`managed = False`); la crea una migración `RunSQL` con su reversión (`DROP VIEW`).
- **Por qué vista y no tabla materializada**: una vista materializada (o una columna `current_km` mantenida por disparadores) quedaría desfasada entre refrescos o exigiría recalcular en cascada cada vez que cambia una lectura del cabezal, se anula un enganche o se corrige un kilometraje. Con la vista no hay ningún dato derivado que pueda contradecir a su origen, y una corrección se refleja al instante en llantas, planes y alertas.
- **Por qué vista y no cálculo en la aplicación**: lo consumen el evaluador de alertas, la ficha de la unidad, el cálculo de llantas y mantenimiento, el dashboard y los reportes. Una sola definición en la base evita repetir la fórmula en varios sitios (DRY) y permite consultarla en SQL junto con el resto.
- **Rendimiento**: por unidad, suma unas decenas de filas por un índice (`vehicles_coupling_towed_history_idx`); para toda la flota (evaluador programado), unos miles de filas al año. No necesita materializarse. Si el volumen real lo exigiera, se materializaría con evidencia de rendimiento (Fase 8), sin cambiar a sus consumidores.

### Kilometraje en un instante pasado
Para registros con fecha atrasada (un montaje de llanta o un mantenimiento cargados después) se necesita el kilometraje de la remolcada en el instante `T`. Lo calcula una función del servicio (o una función SQL `STABLE`, si `ADR-001` la admite) con la misma fórmula, cortando cada tramo en `T` y tomando como kilometraje del cabezal en `T` su última lectura no anulada con `recorded_at <= T`. Mientras P5 no defina cómo se tratan las lecturas con fecha anterior a la última, los registros nuevos usan el valor actual de la vista.

### Cómo alimenta llantas y mantenimiento
- **Llantas** ([`04-tires.md`](04-tires.md)): `tires_tire_mount.mounted_odometer_km` y `removed_odometer_km` se expresan en el kilometraje **de la unidad en la que está montada la llanta** (el de la remolcada, no el del cabezal), tomado de `vehicles_unit_odometer.current_km` al montar y al desmontar. El desgaste del montaje abierto es `current_km − mounted_odometer_km`. Así una llanta de un semirremolque solo cuenta los kilómetros que el semirremolque recorrió enganchado.
- **Mantenimiento** ([`03-maintenance.md`](03-maintenance.md)): el plan de una remolcada se calcula igual que el de una motorizada, con `current_km` de la vista en lugar de `current_odometer_km`. `maintenance_record.odometer_km` guarda el kilometraje de la unidad intervenida; para una `DERIVED` no hay lectura asociada (`odometer_reading_id` nulo).
- **Alertas**: el evaluador de `MAINTENANCE_DUE` y `TIRE_WEAR` lee la vista para todas las unidades.

### Coherencia con el kilometraje no decreciente (sección 3)
- El kilometraje derivado **no decrece** por la operación normal: cada tramo cerrado es `>= 0` (`vehicles_coupling_order_chk`), el tramo abierto crece con el cabezal, y el kilometraje del cabezal no retrocede salvo corrección autorizada.
- Solo puede bajar por una operación autorizada y auditada: anular o corregir un enganche, corregir `derived_initial_km` (`DERIVED_KM_BASE_CORRECTION`) o corregir a la baja el kilometraje del cabezal durante un tramo abierto. En este último caso el servicio rechaza la corrección si deja al cabezal por debajo de `towing_km_at_coupling` de un enganche abierto: antes hay que corregir el enganche ([`../integrity.md`](../integrity.md) § 13).
- Si una corrección deja el kilometraje de la unidad por debajo del `mounted_odometer_km` de un montaje abierto, el servicio lo advierte y la corrección incluye la del montaje, también auditada. No se recalculan en silencio montajes ni mantenimientos ya registrados.
