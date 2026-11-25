# Dominio 4 — Llantas

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 4. Reglas de integridad: [`../integrity.md`](../integrity.md) § 4. Catálogos `tires_tire_brand` y `tires_retirement_reason`: [`11-catalogs.md`](11-catalogs.md).
> Sección 5 de la especificación. Fase 4 (MILESTONE-04). **App `tires`**: depende de `vehicles` y de los niveles inferiores; no tiene FK hacia `maintenance` (mismo nivel). Desde el 2026-11-24 (ISSUE-009) guarda también qué esquema de posiciones tiene cada unidad (`tires_vehicle_tire_layout`), que en la v1 era la columna `vehicles_vehicle.tire_layout_id` (FK de `vehicles` hacia `tires`, módulo superior).

## Decisión: el montaje es la fuente de verdad de la posición
- Cada llanta es una fila de `tires_tire` con su ciclo de vida (activa, en reparación, retirada).
- **Dónde está** una llanta en cada momento lo dice `tires_tire_mount`: un periodo `[mounted_at, removed_at)` en una posición de un vehículo. Una rotación o cambio de posición cierra un montaje y abre otro en el mismo instante; nunca se edita la posición de un montaje.
- **Qué le pasó** a una llanta (montaje, desmontaje, rotación, reparación, retiro) lo dice `tires_tire_event`, que enlaza con los montajes que cerró o abrió en vez de repetir posiciones.
- Así se cumplen las dos reglas de la sección 5 (una llanta en una sola posición activa; una posición con una sola llanta activa) con restricciones de exclusión, y el historial completo nunca se pierde.
- Que una llanta esté montada o en bodega se **deriva** del montaje abierto: no hay un estado `MOUNTED` que pueda contradecirlo.

## `tires_tire`
| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `brand_id` | `bigint` | NO | | FK `tires_tire_brand` `RESTRICT`. Marca |
| `model_name` | `varchar(80)` | NO | | Modelo |
| `size` | `varchar(30)` | NO | | Medida (p. ej. `295/80R22.5`), normalizada en mayúsculas sin espacios |
| `serial_number` | `varchar(40)` | NO | | Número de serie |
| `estimated_life_km` | `integer` | NO | | Vida útil estimada en km. **Sin valor por defecto** (los 40.000 km de la especificación son un ejemplo) |
| `lifecycle_status` | `varchar(12)` | NO | `'ACTIVE'` | `ACTIVE` (montada o en bodega), `IN_REPAIR`, `RETIRED`. El valor por defecto no es regla de negocio: una llanta nueva siempre está activa |
| `retired_at` | `timestamptz` | SÍ | | Fecha de retiro |
| `retired_odometer_km` | `integer` | SÍ | | Kilometraje del vehículo al retirarla (si estaba montada) |
| `retirement_reason_id` | `bigint` | SÍ | | FK `tires_retirement_reason` `RESTRICT`. Motivo de retiro |
| `notes` | `text` | SÍ | | |
| bloques **[T]** y **[A]** | | | | |

- Restricciones:
  - `tires_tire_serial_uniq`: `UNIQUE (brand_id, upper(serial_number))`. El número de serie es único dentro de la marca.
  - `tires_tire_life_chk`: `estimated_life_km > 0`.
  - `tires_tire_status_chk`: `lifecycle_status IN ('ACTIVE','IN_REPAIR','RETIRED')`.
  - `tires_tire_retirement_chk`: `(lifecycle_status = 'RETIRED') = (retired_at IS NOT NULL AND retirement_reason_id IS NOT NULL)`. Una llanta retirada siempre tiene fecha y motivo; una activa no los tiene.
- Índices:
  - `tires_tire_active_idx` `(lifecycle_status) WHERE lifecycle_status <> 'RETIRED'`: inventario de llantas en uso y en bodega.
  - Búsqueda por número de serie: la sirve la restricción única (con `upper(serial_number)`).
- Los datos de retiro (`retired_*`) duplican el evento `RETIREMENT`: se mantienen en la llanta porque la especificación los lista como atributos de la llanta y porque las consultas de vida útil los usan sin unir eventos. El servicio los escribe en la misma transacción que el evento.
- **Pendiente (P14)**:
  - **Reencauche**: si existe, la vida útil deja de ser un único valor por llanta. Ampliación compatible prevista: tabla `tires_tire_life_cycle` (`tire_id`, número de ciclo, `estimated_life_km`, inicio, fin) y migrar `estimated_life_km` a su primer ciclo.
  - **Profundidad de labrado**: se añadiría `tread_depth_mm numeric(4,1) NULL` al evento (tipo `MEASUREMENT`).
  - **Llanta que pasa a otro camión**: el esquema ya lo admite (montajes en distintos vehículos); falta confirmar cómo se acumula la vida útil (propuesta: suma de km de todos sus montajes).

## `tires_tire_position_layout`
Esquema de posiciones de llantas de una unidad. **SUPUESTO (pendiente de confirmar, P13 y DB-4 ↔ P13)**: se asigna a cada unidad (`tires_vehicle_tire_layout`, abajo); varias unidades comparten un mismo esquema. Las unidades remolcadas tienen sus propias llantas y su propio esquema (`docs/PROJECT.md`): un semirremolque `S2` tiene dos ejes sin dirección; un tractocamión, solo sus propias posiciones.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | p. ej. "Tractocamión 3 ejes, 10 llantas y 1 repuesto", "Semirremolque 2 ejes, 8 llantas" |
| `unit_type_id` | `bigint` | SÍ | | FK `vehicles_unit_type` `RESTRICT`. Tipo de unidad para el que se diseñó. Nulo = cualquiera |
| `axle_configuration_id` | `bigint` | SÍ | | FK `vehicles_axle_configuration` `RESTRICT`. Configuración del MTOP para la que se diseñó. Nulo = cualquiera |

- Uso: filtran los esquemas que se ofrecen al configurar una unidad. Al asignar un esquema, el servicio de `tires` comprueba, con los selectores de `vehicles`, que coinciden con el tipo y la configuración de la unidad si están informados (cruza tablas; [`../integrity.md`](../integrity.md) § 9).
- Índices: los de las FK de Django (listas filtradas, pocas filas).

## `tires_vehicle_tire_layout`
Esquema de posiciones asignado a cada unidad. Tabla de asignación de `tires` hacia `vehicles` (hacia abajo), que sustituye a `vehicles_vehicle.tire_layout_id` (`docs/ARCHITECTURE.md`, "Vínculos entre módulos").

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `layout_id` | `bigint` | NO | | FK `tires_tire_position_layout` `RESTRICT` |
| bloques **[T]** y **[A]** | | | | |

- Restricciones: `tires_vehicle_tire_layout_vehicle_uniq`: `UNIQUE (vehicle_id)`. Una unidad tiene como mucho un esquema; una unidad sin fila todavía no tiene esquema y no admite montajes (lo comprueba el servicio de montaje).
- Índices: la única cubre `vehicle_id`; `layout_id` con el índice de Django ("unidades que usan este esquema").
- Cambiar el esquema de una unidad con llantas montadas lo rechaza el servicio (habría montajes en posiciones que ya no existen); el cambio se audita. Si P13 pide historial de esquemas por unidad, la única pasa a un periodo con exclusión, como los montajes (cambio compatible).

## `tires_tire_position`
Posición dentro de un esquema.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `layout_id` | `bigint` | NO | | FK `tires_tire_position_layout` `RESTRICT` |
| `code` | `varchar(20)` | NO | | Código corto (p. ej. `E1-IZQ`, `E2-DER-EXT`, `REP-1`) |
| `name` | `varchar(80)` | NO | | Descripción legible |
| `axle_number` | `smallint` | SÍ | | Eje (nulo para repuesto) |
| `side` | `varchar(5)` | SÍ | | `LEFT`, `RIGHT` |
| `is_inner` | `boolean` | SÍ | | Interior o exterior en ejes con rueda doble |
| `is_spare` | `boolean` | NO | | Llanta de repuesto (sección 6, "estado de las llantas de repuesto"). Sin valor por defecto |
| `sort_order` | `smallint` | NO | `0` | Orden de dibujo |

- Restricciones:
  - `tires_tire_position_code_uniq`: `UNIQUE (layout_id, upper(code))`.
  - `tires_tire_position_side_chk`: `side IS NULL OR side IN ('LEFT','RIGHT')`.
  - `tires_tire_position_axle_chk`: `is_spare OR axle_number IS NOT NULL` y `axle_number IS NULL OR axle_number > 0`.
- Índices: la única compuesta cubre `layout_id`.
- **Pendiente (P13, P14)**: si las llantas de repuesto cuentan desgaste por kilometraje (circulan con el camión, pero no ruedan).

## `tires_tire_mount`
Periodo en que una llanta estuvo montada en una posición de un vehículo. No se borra; un montaje registrado por error se anula (**[V]**).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `tire_id` | `bigint` | NO | | FK `tires_tire` `RESTRICT` |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `position_id` | `bigint` | NO | | FK `tires_tire_position` `RESTRICT` |
| `mounted_at` | `timestamptz` | NO | | Fecha de instalación |
| `mounted_odometer_km` | `integer` | NO | | Kilometraje de instalación, **de la unidad donde se monta** (en una remolcada, su kilometraje propio o el derivado que da el selector `with_unit_km` de `vehicles`, nunca el del cabezal) |
| `removed_at` | `timestamptz` | SÍ | | Nulo mientras está montada |
| `removed_odometer_km` | `integer` | SÍ | | |
| `mounted_period` | `tstzrange` | NO | generada | Columna generada almacenada: `tstzrange(mounted_at, removed_at, '[)')`. Con `removed_at` nulo el rango no tiene límite superior (montaje abierto) |
| bloques **[T]**, **[A]** y **[V]** | | | | |

- Restricciones:
  - `tires_tire_mount_tire_overlap_excl`: `EXCLUDE USING gist (tire_id WITH =, mounted_period WITH &&) WHERE (voided_at IS NULL)`. **Una llanta no está en dos posiciones a la vez**, ni hoy ni en el historial.
  - `tires_tire_mount_position_overlap_excl`: `EXCLUDE USING gist (vehicle_id WITH =, position_id WITH =, mounted_period WITH &&) WHERE (voided_at IS NULL)`. **Una posición de un camión no tiene dos llantas a la vez**.
  - `tires_tire_mount_removal_chk`: `(removed_at IS NULL) = (removed_odometer_km IS NULL)`.
  - `tires_tire_mount_order_chk`: `removed_at IS NULL OR (removed_at > mounted_at AND removed_odometer_km >= mounted_odometer_km)`.
  - `tires_tire_mount_km_chk`: `mounted_odometer_km >= 0`.
  - Que `position_id` pertenezca al esquema de la unidad (`tires_vehicle_tire_layout`) cruza tablas: la valida el servicio de montaje con la fila de la unidad bloqueada ([`../integrity.md`](../integrity.md) § 9). No hay disparador: no está en la lista cerrada de `database.md` § 1.
- Índices:
  - Los índices GiST de las dos exclusiones sirven también "¿qué llanta había en la posición P del camión V en la fecha T?" e "historial de montajes de una llanta".
  - `tires_tire_mount_open_idx` `(vehicle_id) WHERE removed_at IS NULL AND voided_at IS NULL`: llantas montadas hoy en un camión (pantalla del camión y cálculo de desgaste del evaluador de alertas).
- Rangos semiabiertos `[)`: el montaje que se cierra a las 10:00 y el que se abre a las 10:00 no se solapan, de modo que una rotación se registra en un solo instante. Un intercambio de dos llantas en una misma transacción cierra ambos montajes antes de abrir los nuevos.
- Extensión necesaria: `btree_gist` (comparar `bigint` con `=` dentro de un índice GiST).

## `tires_tire_event`
Historial de movimientos de cada llanta (sección 5: "cada movimiento debe conservar su historial"). Tabla protegida con anulación (tipos 1 y 4, [`../integrity.md`](../integrity.md) § 5.1): un evento no se borra ni se edita, y un evento erróneo se anula (**[V]**). No es "de solo inserción" en el sentido de `database.md` § 1, porque anular es un `UPDATE`.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `tire_id` | `bigint` | NO | | FK `tires_tire` `RESTRICT` |
| `event_type` | `varchar(16)` | NO | | Ver abajo |
| `occurred_at` | `timestamptz` | NO | | |
| `vehicle_id` | `bigint` | SÍ | | FK `vehicles_vehicle` `RESTRICT`. Vehículo implicado, si lo hay |
| `odometer_km` | `integer` | SÍ | | Kilometraje del vehículo en el evento |
| `closed_mount_id` | `bigint` | SÍ | | FK `tires_tire_mount` `RESTRICT`. Montaje que este evento cerró |
| `opened_mount_id` | `bigint` | SÍ | | FK `tires_tire_mount` `RESTRICT`. Montaje que este evento abrió |
| `retirement_reason_id` | `bigint` | SÍ | | FK `tires_retirement_reason` `RESTRICT` |
| `repair_shop_name` | `varchar(150)` | SÍ | | Taller de una reparación, en texto. **SUPUESTO (pendiente de confirmar, P11 y P14)**: no es FK a `maintenance_provider`, porque `tires` y `maintenance` son del mismo nivel y no se referencian (regla 2 de dependencias de ARCHITECTURE). Si los costos por taller deben incluir las reparaciones de llantas, el catálogo de talleres tendría que bajar a un módulo inferior a ambos: decisión de `software-architect` |
| `cost` | `numeric(12,2)` | SÍ | | Costo de la reparación (no lo pide la especificación; se deja nulo si no se usa, P14) |
| `description` | `text` | SÍ | | |
| `recorded_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT` |
| `created_at` | `timestamptz` | NO | `now()` | |
| bloque **[V]** | | | | |

- Restricciones:
  - `tires_tire_event_type_chk`: `event_type IN ('MOUNT','DISMOUNT','ROTATION','REPAIR_START','REPAIR_END','RETIREMENT')`. Rotación y cambio de posición son el mismo hecho físico (cerrar un montaje y abrir otro); se distinguen por la descripción si el usuario lo necesita (P13).
  - `tires_tire_event_mounts_chk`: coherencia por tipo:
    - `MOUNT`: `opened_mount_id IS NOT NULL AND closed_mount_id IS NULL`;
    - `DISMOUNT`: `closed_mount_id IS NOT NULL AND opened_mount_id IS NULL`;
    - `ROTATION`: ambos no nulos;
    - `RETIREMENT`: `retirement_reason_id IS NOT NULL`.
  - `tires_tire_event_cost_chk`: `cost IS NULL OR cost >= 0`.
  - `tires_tire_event_opened_uniq`: `UNIQUE (opened_mount_id)` y `tires_tire_event_closed_uniq`: `UNIQUE (closed_mount_id)`: cada montaje se abre y se cierra en un único evento.
- Índices: `tires_tire_event_tire_idx` `(tire_id, occurred_at DESC)`: historial de la llanta. Sustituye al de la FK.

## Cálculos de vida útil (sección 5)
No se almacenan; se calculan a partir de los montajes y del kilometraje actual de la unidad, `current_km`, que da **solo** el selector único `with_unit_km()` de `vehicles` (igual a `current_odometer_km` en una motorizada o con hubodómetro, y derivado del cabezal en una remolcada sin hubodómetro; ver [`12-coupling.md`](12-coupling.md)):
- km consumidos = Σ (`removed_odometer_km − mounted_odometer_km`) de los montajes cerrados no anulados + (`current_km − mounted_odometer_km`) del montaje abierto;
- vida restante = `estimated_life_km − km consumidos`; porcentaje de desgaste estimado = `km consumidos / estimated_life_km × 100`;
- km estimado de reemplazo (montaje abierto) = `mounted_odometer_km + vida restante al montar`. En el ejemplo de la especificación: 120.000 + 40.000 = 160.000.

Una llanta que pasa de un semirremolque a un camión (o al revés) acumula en cada montaje los kilómetros de la unidad donde estuvo montada, cada uno en su propia escala; la suma de tramos es coherente porque cada tramo es una diferencia dentro de la misma unidad.

Son estimaciones administrativas que no sustituyen la inspección física (sección 5). Los porcentajes de alerta (75 %, 90 % y límite como ejemplo) son umbrales configurables en `alerts_alert_rule_threshold`, sin valores fijos en el esquema.

## `tires_alert_link`
Vínculo entre una alerta `TIRE_WEAR` (`alerts_alert`, [`08-notifications.md`](08-notifications.md)) y la llanta y el montaje a los que se refiere. El motor de alertas no conoce los dominios: la FK vive aquí.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `alert_id` | `bigint` | NO | | FK `alerts_alert` `RESTRICT` |
| `tire_id` | `bigint` | NO | | FK `tires_tire` `RESTRICT` |
| `mount_id` | `bigint` | SÍ | | FK `tires_tire_mount` `RESTRICT`. Montaje en el que se alcanzó el nivel (de él salen la unidad y la posición) |

- Restricciones: `tires_alert_link_alert_uniq`: `UNIQUE (alert_id)`.
- Índices: `tires_alert_link_tire_idx` `(tire_id)`: alertas de una llanta. La FK `mount_id` lleva el índice de Django (alertas de la unidad, uniendo con el montaje).
- Tabla **de solo inserción** (tipo 2, [`../integrity.md`](../integrity.md) § 5.1): sin `UPDATE` ni `DELETE`; `fleet_app` solo tiene `INSERT` y `SELECT`.
