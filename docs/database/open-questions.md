# Supuestos y preguntas que condicionan el esquema

> Propuesta v1 (TASK-004, 2026-11-16), actualizada el 2026-11-24 con las decisiones del usuario `CHANGE:docs-sppat-en-lugar-de-soat`, `CHANGE:p34-p18-docs-legales-offline` y `CHANGE:flota-quito-remolques`. Las preguntas P1 a P28 son las del informe de `requirements-analyst` (entrada a la Fase 1); aquí solo se explica **cómo afecta cada una al esquema** y qué hace el diseño mientras no hay respuesta. Las preguntas nuevas que surgen del diseño de datos llevan el prefijo **DB-n** para no chocar con la numeración del analista; se proponen para que TASK-002 las incorpore.
> Criterio aplicado: ninguna respuesta se supone en silencio. Cada punto está en una de tres situaciones: **cabe** (el esquema admite las respuestas razonables sin cambios), **SUPUESTO** (el esquema toma una opción provisional, reversible con un cambio compatible) o **no modelado** (se añade solo si el usuario lo confirma).

## Las que más condicionan el esquema
Ordenadas por impacto. Conviene responderlas antes de crear las tablas del hito correspondiente.

| Pregunta | Por qué condiciona tanto | Hito |
|---|---|---|
| **P5** Kilometraje "confirmado", fuentes, corrección | Define el disparador central del kilometraje, del que dependen mantenimiento preventivo, llantas y asignaciones | 03 |
| **P24 / P25** Roles fijos o configurables; autenticación | El modelo de usuario y los roles se crean en la primera migración y cambiarlos después es caro | 03 |
| **P26** Operaciones críticas auditadas | Define qué tablas llevan auditoría obligatoria y disparadores de refuerzo | 03 |
| **P8 / P9** Planes por km, tiempo u horas; precedencia vehículo/modelo; próximo/pendiente/vencido | Estructura de planes, unicidad de planes activos y umbrales de alerta | 04 |
| **P13 / P14** Esquema de posiciones, bodega, reencauche | Estructura de llantas y cálculo de vida útil acumulada | 04 |
| **P23** Estados de alerta, responsable, reapertura | Ciclo de la alerta y alcance de la clave de deduplicación | 04 |
| **P10 / P17** Qué es crítico; bloqueo automático o del Supervisor | Cuándo se crea una retención y, por tanto, cuándo se bloquea una asignación | 05 |
| **P19** Conductor como usuario; varias licencias | Nulabilidad de `drivers_driver.user_id` y unicidad de la licencia actual | 05 |
| **P20** Flujo de asignación, asignaciones futuras, incompatibilidad | Estados de la asignación y restricciones de exclusión adicionales | 06 |
| **P7 / DB-8** Equivalencias entre categorías; unidades del conjunto que se comprueban | Validación de seguridad de la asignación; posible tabla de equivalencias | 05–06 |
| **DB-6 / DB-12** Remolcados por cabezal; cambio de hubodómetro | Restricciones del enganche y continuidad del kilometraje derivado | 03–04 |
| **DB-7 / DB-13** Remolcado asignado; retención de un remolcado | Modelo de asignación y validación de la salida | 05–06 |

## Contexto operativo
- **P1. Vías públicas.** Resuelta por el usuario el 2026-11-16: sí circulan. Consecuencias: `vehicles_vehicle.plate` es `NOT NULL` y único; entra la documentación legal. **SUPUESTO**: toda unidad, también las remolcadas, tiene placa (si hay unidades en trámite, la placa pasa a nula con único parcial).
- **Documentación legal.** Decidido por el usuario el 2026-11-24 (`CHANGE:p34-p18-docs-legales-offline`, `CHANGE:flota-quito-remolques`): catálogo configurable de tipos de documento con nivel empresa o unidad, precargado con la lista de `docs/PROJECT.md`; SPPAT en lugar de SOAT (`CHANGE:docs-sppat-en-lugar-de-soat`); un vencido **solo alerta y no bloquea** la asignación. Modelado en [`tables/10-documents.md`](tables/10-documents.md). **Pendiente** (`docs/PROJECT.md`): campos de cada documento y antelación de las alertas (caben sin cambios: columnas comunes y umbrales por tipo). **A verificar** (normativa): si la AMT revisa los semirremolques por separado y la vigencia del certificado del MTOP.
- **P2. Tipos de equipo, sedes, volumen.** Tipos de equipo decididos por el usuario el 2026-11-24 (`CHANGE:flota-quito-remolques`): flota mixta con catálogo `catalogs_unit_type` (camión rígido, tractocamión, semirremolque, remolque, volqueta) y una sola planta en Quito. Sedes: **SUPUESTO** una; si hay varias, `core_site` y una FK en unidad, conductor y usuario (cambio compatible, pero toca autorización por sede). Volumen: escenario provisional en [`README.md`](README.md) § 12.

## Vehículos y kilometraje
- **P3. Estados que permiten asignar.** **Cabe**: el esquema solo impone `OUT_OF_SERVICE` (explícito en la sección 8). El resto lo aplicará el servicio según la respuesta.
- **P4. Transiciones y estados automáticos.** **Cabe**: no hay transiciones en el esquema; `vehicles_vehicle_status_change` registra todas. **SUPUESTO**: `operational_status` almacenado (no derivado). **DB-1**: ¿cómo se da de baja definitivamente un vehículo (venta, chatarra)? No hay estado para ello entre los cinco de la especificación; propuesta: sexto estado `DECOMMISSIONED` o fecha de baja, solo si el usuario lo confirma.
- **P5. Kilometraje confirmado.** **SUPUESTO**: columnas `is_confirmed`, `confirmed_by_id` y lista de fuentes (`INITIAL`, `MANUAL`, `ASSIGNMENT_START`, `ASSIGNMENT_END`, `INSPECTION`, `MAINTENANCE`, `CORRECTION`). Si toda lectura nace confirmada, las columnas de confirmación se rellenan al insertar. Pendiente también: lecturas con fecha anterior a la última, efecto de anular la última lectura, quién autoriza correcciones.
- **P6. Horómetro.** **No modelado**. Si se confirma: tabla `vehicles_hour_meter_reading` paralela a la de kilometraje (mismas reglas), `current_engine_hours` en el vehículo e `interval_engine_hours` en la tarea de plan. Cambio compatible.
- **P7. Categoría de licencia del vehículo.** Correspondencia decidida por el usuario el 2026-11-24: configurable por tipo de unidad y peso (`catalogs_license_category_rule`, precarga según `docs/PROJECT.md`); la columna `vehicles_vehicle.required_license_category_id` de la v1 se retira. **Sigue pendiente**: si una categoría habilita las inferiores (equivalencias, `catalogs_license_category_coverage`, **no modelado**) y qué unidades se comprueban en un conjunto enganchado (DB-8).
- **DB-2. Unidad de la capacidad de carga.** **SUPUESTO**: kilogramos (`load_capacity_kg`), igual que el peso bruto vehicular. La especificación no da unidad. La capacidad es nula en unidades sin carga propia (tractocamión).

## Mantenimiento
- **P8. Planes por km, tiempo u horas; precedencia.** **SUPUESTO**: `interval_km` e `interval_days`, ambos opcionales con al menos uno; vence lo primero que se cumpla; un plan activo por vehículo y uno por modelo; para un mismo tipo, la tarea del plan del vehículo prevalece sobre la del modelo. Pendiente: punto de partida sin ejecución previa.
- **P9. Próximo, pendiente, vencido; bloqueo.** **Cabe**: niveles configurables en `alerts_alert_rule_threshold` (unidad `KM` o `DAYS`, positivos antes, negativos después). Bloqueo por mantenimiento vencido: **no modelado**.
- **P11. Flujo de estados, talleres, repuestos.** **SUPUESTO**: estados `SCHEDULED`, `IN_PROGRESS`, `COMPLETED` (si no hay flujo, todo nace `COMPLETED`); taller como catálogo `catalogs_maintenance_provider`; técnico y repuestos como texto libre; varias tareas por registro. Inventario de repuestos: **no modelado**.
- **P12. Garantía por km, IVA, adjuntos.** **SUPUESTO**: `maintenance_warranty.km_limit` opcional; `tax_amount` opcional con total generado. **DB-3**: ¿los costos de mano de obra y repuestos se capturan con o sin IVA? Formatos, tamaño y retención de adjuntos: configuración, no esquema.

## Llantas
- **P13. Esquema de posiciones, repuestos, bodega.** **SUPUESTO**: esquema de posiciones (`tires_tire_position_layout`) asignado a cada vehículo, posiciones de repuesto (`is_spare`), llanta en bodega = activa sin montaje abierto. Si el esquema debe venir del modelo, se añade la FK en `catalogs_vehicle_model` como valor sugerido.
- **P14. Vida acumulada, reencauche, labrado, bloqueos.** **Cabe** la llanta que cambia de camión (montajes en varios vehículos; propuesta: la vida consumida suma todos los montajes). **No modelado**: reencauche (`tires_tire_life_cycle`), profundidad de labrado (`tread_depth_mm` en el evento), bloqueo al alcanzar el límite. Si las llantas de repuesto cuentan desgaste: pendiente.

## Inspecciones
- **P10. Criticidad y bloqueo.** **SUPUESTO**: criticidad configurable por elemento (`is_safety_critical`, sin valor por defecto) aplicada a `DEFECTIVE`; la respuesta guarda `is_critical` calculado en su momento. **Cabe** el bloqueo automático o manual (`vehicles_vehicle_hold.placed_by_id` nulo o no).
- **P15. Conductor o camión.** **Cabe**: la inspección es del vehículo y registra conductor (opcional) y usuario que la realiza. **SUPUESTO**: sin unicidad por vehículo y semana (se puede añadir).
- **P16. Semana calendario o móvil.** **Cabe**: `period_start` lo calcula la aplicación según `core_setting`.
- **P17. "Inspección crítica pendiente".** **Cabe** cualquiera de las dos lecturas: hallazgo sin liberar = retención abierta; inspección no hecha = ausencia de fila para la semana. Qué bloquea la asignación lo decide el usuario.
- **P18. Fotos, conectividad, versionado.** Versionado de plantillas: **resuelto por diseño** (versiones inmutables). Conectividad: decidida por el usuario el 2026-11-24 (`CHANGE:p34-p18-docs-legales-offline`), todas las operaciones requieren conexión al servidor; `client_request_id` se mantiene solo para que un reenvío no duplique la inspección. **SUPUESTO**: foto obligatoria configurable por elemento. Plantillas por tipo de unidad: **modelado** (`inspections_template.unit_type_id`); por modelo: **no modelado** (ampliación prevista).

## Conductores
- **P19. Conductor como usuario; varias licencias; estado laboral; puntos y exámenes.** **SUPUESTO**: `user_id` opcional y único; una licencia actual por conductor con varias categorías (N:M) e historial de renovaciones encadenado; estado laboral como catálogo. Puntos: decididos por el usuario el 2026-11-24 (30 iniciales, alerta por umbral configurable), modelados como historial de saldos (DB-10). Exámenes médicos: **no modelados** (serían documentos del conductor).

## Asignaciones y novedades
- **P20. Incompatibilidad, asignaciones futuras, flujo, autoautorización.** **SUPUESTO**: estados `REQUESTED → AUTHORIZED → IN_PROGRESS → RETURNED` y `CANCELLED`; "incompatible" = uso solapado del mismo conductor; las solicitudes y autorizaciones sin salida no ocupan el camión. **No modelado**: exclusiones sobre periodos programados, autorización obligatoria para salir y prohibición de autoautorizar (`CHECK` que se añadirían).
- **P21. Combustible, cargas, novedades.** **SUPUESTO**: nivel de combustible en porcentaje del tanque. Cargas de combustible y consumo: **no modelados** (sería `vehicles_fuel_load` con vehículo, asignación, litros o galones, costo y kilometraje). Novedades: entidad **provisional** `incidents_incident` con estados supuestos.

## Alertas
- **P22. Correo real, SMTP.** **Cabe**: `notifications_notification.channel` admite `EMAIL` y `WHATSAPP` sin cambios de esquema; la cola de envío tiene su índice.
- **P23. Estados, responsable, resolución, escalamiento, destinatarios, frecuencia.** **SUPUESTO**: `OPEN`, `ACKNOWLEDGED`, `RESOLVED`, `DISMISSED`; resolución manual o automática; clave de deduplicación única global (un evento nunca se repite). Destinatarios: `notifications_alert_rule_recipient` (Fase 7). Escalamiento: **no modelado**.

## Roles, autenticación y auditoría
- **P24. Roles fijos o configurables, varios por usuario.** **Cabe**: grupos de Django (configurables, N:M). Si son fijos y únicos, se añade `UNIQUE (user_id)` en `users_user_groups`. Permisos no asignados en la especificación (llantas, plantillas, kilometraje): son permisos personalizados que se asignan a roles por datos.
- **P25. Autenticación, contraseñas, 2FA, directorio.** **Cabe** en parte: el modelo de usuario propio admite campos adicionales; tablas de sesión, tokens o 2FA las fija TASK-001. Si el inicio de sesión es por correo, `email` pasa a obligatorio y único.
- **P26. Operaciones críticas, retención, consulta.** **Cabe**: `audit_log` es genérica. Retención: purga por fecha apoyada en el índice BRIN; particionado solo si hace falta.

## Dashboard, reportes y no funcionales
- **P27. Disponibilidad de flota.** **Cabe**: `vehicles_vehicle_status_change` permite calcular el tiempo en cada estado por periodo, cualquiera que sea la fórmula elegida.
- **P28. Servidor, respaldos, carga inicial.** **Cabe**: el esquema no depende del servidor. Respaldo: base y volumen de adjuntos juntos; `sha256` permite verificar la restauración. Carga inicial desde hojas de cálculo: requeriría registrar lecturas iniciales (`source = 'INITIAL'`) y ejecuciones históricas de mantenimiento; se diseñará con los datos reales.

## Preguntas nuevas del diseño de datos (para TASK-002)
| Id | Pregunta | Situación actual |
|---|---|---|
| DB-1 | ¿Cómo se da de baja definitivamente un vehículo? | No modelado |
| DB-2 | ¿En qué unidad se expresa la capacidad de carga? | SUPUESTO: kg |
| DB-3 | ¿Los costos se registran con o sin IVA, y se desglosa el IVA? | SUPUESTO: desglose opcional |
| DB-4 | ¿Hay un solo esquema de posiciones por modelo o puede variar por camión? | SUPUESTO: por camión |
| DB-5 | ¿Puede un conductor tener más de una inspección semanal del mismo camión en la misma semana? | SUPUESTO: sí (sin unicidad) |
| DB-6 | ¿Un cabezal arrastra una sola unidad a la vez o puede arrastrar varias? | SUPUESTO: una (`CHECK hitch_position = 1`) |
| DB-7 | ¿Se asigna al conductor la unidad remolcada? | SUPUESTO: no; se deduce del enganche |
| DB-8 | ¿Qué unidades se comprueban para la categoría de licencia y qué pasa si una no tiene regla? | Pendiente (regla de seguridad) |
| DB-9 | ¿Unos puntos de licencia bajos o en cero bloquean la asignación? | Solo alerta (no bloquea) |
| DB-10 | ¿Historial de saldos de puntos, libro de movimientos o solo saldo actual? | SUPUESTO: historial de saldos |
| DB-11 | ¿Las unidades remolcadas llevan inspección semanal propia? | SUPUESTO: sí, con plantilla por tipo |
| DB-12 | ¿Qué pasa si se instala, se avería o se sustituye un hubodómetro u odómetro? | No modelado |
| DB-13 | ¿La retención de un remolcado impide engancharlo y bloquea la salida del cabezal enganchado? | Pendiente (regla de seguridad) |
| DB-14 | ¿Qué código de la Tabla del MTOP se registra en cada unidad articulada? | Cabe cualquiera de las dos |
| DB-15 | ¿Qué tipos de unidad remolcan a cuáles? | Precarga propuesta |

### Detalle de las preguntas DB-6 a DB-15
Origen de todas: flota mixta, enganche, licencias y documentación de `docs/PROJECT.md` (decisión del usuario del 2026-11-24, `CHANGE:flota-quito-remolques`). Ninguna respuesta se aplica como regla hasta que el usuario la dé.

**DB-6. ¿Un cabezal arrastra una sola unidad a la vez o puede arrastrar varias (doble remolque, tren de carretera)?**
- A. Una sola. Se mantiene `CHECK (hitch_position = 1)`.
- B. Varias, con un máximo por tipo de cabezal. Se retira el `CHECK` y se añade `catalogs_unit_type.max_towed_units` (nula), comprobada por el servicio.
- Recomendación: A, salvo que la flota opere hoy con dobles remolques (las configuraciones citadas, `3S2`, `3S3` y `2R2`, son de una sola unidad remolcada). B cabe después sin rehacer la tabla (§ 12.3 de [`integrity.md`](integrity.md)).
- Bloquea: nada para empezar MILESTONE-03 (el supuesto A es reversible); sí la precarga definitiva.

**DB-7. ¿Se asigna al conductor la unidad remolcada?**
- A. No: se asigna el cabezal; el remolcado que llevaba se deduce del historial de enganche en el periodo de la asignación. El remolcado no pasa a `ASSIGNED`.
- B. Sí: la asignación incluye las unidades remolcadas (tabla `assignments_assignment_unit`) con su propia entrega y recepción, y el remolcado pasa a `ASSIGNED`.
- Recomendación: A. No duplica el enganche ni obliga a mantener dos historiales coherentes; B solo compensa si el conductor recibe y devuelve el semirremolque como unidad separada, con su propia revisión de entrega.
- Bloquea: MILESTONE-06 (modelo de asignación) y el significado de `ASSIGNED` para remolcadas (P4).

**DB-8. Validación de la categoría de licencia en un conjunto enganchado** (regla de seguridad, sección 17.1).
- Parte 1, qué se comprueba: A. solo la unidad motorizada asignada; B. la motorizada y cada unidad enganchada al salir, de modo que el conductor debe tener una categoría permitida para cada una; C. la motorizada con el peso del conjunto.
- Parte 2, unidad sin ninguna regla configurada: A. se rechaza la asignación hasta configurar la regla; B. se permite con advertencia.
- Recomendación: parte 1, B (es la lectura de "con o sin remolque" de la categoría E y usa las filas precargadas de las remolcadas); parte 2, A, porque una asignación sin poder comprobar la categoría contradice la sección 7 ("sin la categoría correspondiente al vehículo"). Ninguna se aplica sin confirmación.
- Bloquea: MILESTONE-06 (validación de la asignación); la precarga de reglas de remolcadas en MILESTONE-05.

**DB-9. ¿Unos puntos de licencia bajos o en cero bloquean la asignación?** (regla de seguridad).
- A. Solo alerta, como los documentos vencidos.
- B. Bloquea por debajo de un umbral configurable.
- C. Solo alerta, salvo en cero, que bloquea.
- Recomendación: A como punto de partida, coherente con la decisión sobre documentos; que el usuario confirme si con cero puntos la ANT suspende la licencia (**a verificar**), porque entonces la licencia no estaría habilitada y el caso sería el de la licencia no vigente.
- Bloquea: MILESTONE-06 (validación de la asignación). No bloquea el modelo de MILESTONE-05: B y C serían una comprobación del servicio, sin cambio de esquema.

**DB-10. ¿Cómo se registran los puntos?**
- A. Solo el saldo actual (una columna en el conductor; la evolución queda en la auditoría).
- B. Historial de saldos observados, uno por consulta (`drivers_license_points_record`; diseño actual).
- C. Libro de movimientos: cada infracción y cada recuperación con sus puntos.
- Recomendación: B. Refleja lo que la empresa sabe (lo que muestra la ANT en cada consulta) y conserva la evolución; C exige registrar infracciones que el sistema no recibe. Además, **a verificar**: si los puntos se conservan o se restablecen al renovar la licencia (por eso `license_id` es opcional).
- Bloquea: MILESTONE-05 (tabla de puntos).

**DB-11. ¿Las unidades remolcadas llevan inspección semanal propia?**
- A. Sí, cada remolcada su inspección semanal, con plantilla de su tipo (diseño actual: `inspections_template.unit_type_id`).
- B. Se inspecciona el conjunto: la inspección del cabezal incluye una sección del remolcado enganchado (`coupling_id` en la inspección, ampliación compatible).
- C. No se inspeccionan por separado.
- Recomendación: A. `docs/PROJECT.md` dice que cada unidad tiene sus inspecciones; con B un remolcado que no se engancha en la semana quedaría sin inspección, y con C sus llantas y luces no tendrían control semanal.
- Bloquea: MILESTONE-05 (plantillas e "inspecciones pendientes" por unidad).

**DB-12. Instalación, avería o sustitución de un hubodómetro (o del odómetro de una motorizada).**
- A. Se registra como corrección de kilometraje (autorizada y auditada) a la lectura del instrumento nuevo.
- B. Tabla de instrumentos por unidad (`vehicles_distance_meter`: tipo, instalado desde, hasta y desfase acumulado), de modo que el kilometraje de la unidad sea lectura + desfase y nunca retroceda; la lectura referencia su instrumento. Pasar de `DERIVED` a `HUBODOMETER` sería instalar el primer instrumento, con desfase igual al kilometraje derivado.
- Recomendación: B. Con A, un instrumento nuevo que empieza en cero haría retroceder el kilometraje y dejaría negativos los tramos de llantas y planes ya montados. B es un cambio compatible (tabla nueva y FK nula en la lectura) y puede llegar en MILESTONE-04, antes de usar el kilometraje para llantas.
- Bloquea: MILESTONE-04 si alguna unidad cambia de instrumento; no bloquea MILESTONE-03.

**DB-13. Retención o defecto crítico de una unidad remolcada** (regla de seguridad).
- Parte 1: ¿una retención abierta del remolcado impide engancharlo? A. sí; B. no, solo alerta.
- Parte 2: ¿bloquea la salida del cabezal al que está enganchado? A. sí; B. no.
- Recomendación: A y A, porque la sección 6 (regla 6) dice que una condición crítica "debe poder bloquear la asignación del vehículo" y el remolcado circula con el cabezal; pero es regla de seguridad operativa y la decide el usuario.
- Bloquea: MILESTONE-05 (retenciones de remolcadas) y MILESTONE-06 (validación de la salida).

**DB-14. Código de la Tabla del MTOP en las unidades articuladas.**
- A. Cada unidad guarda el código del conjunto que suele formar (`3S2` en el tractocamión y en el semirremolque, como en el ejemplo del usuario).
- B. Cada unidad guarda su propio código y el conjunto se registra en el enganche (`vehicles_coupling.combination_configuration_id`).
- Recomendación: A para los datos de alta, porque es como el usuario lo expresa y la Tabla clasifica los conjuntos articulados; registrar además la combinación real en el enganche cuando difiera. El esquema admite ambas (`catalogs_axle_configuration.scope`). **A verificar**: la versión vigente de la Tabla y sus pesos máximos.
- Bloquea: la precarga de configuraciones de MILESTONE-03.

**DB-15. ¿Qué tipos de unidad remolcan a cuáles?**
- Precarga propuesta: tractocamión → semirremolque; camión rígido → remolque (`2R2`). Sin reglas para la volqueta.
- Recomendación: confirmar la propuesta y decir si alguna volqueta o camión rígido de la flota remolca.
- Bloquea: la precarga de `vehicles_unit_type_coupling_rule` en MILESTONE-03.

## Decisiones que se trasladan a `software-architect` (TASK-001)
- Admitir disparadores de PostgreSQL (con `RunSQL` o con `django-pgtrigger`, dependencia que requiere aprobación) para las reglas de [`integrity.md`](integrity.md) § 9.
- Admitir claves foráneas compuestas creadas con `RunSQL` (Django no las gestiona) para la coherencia unidad–tipo, enganche–regla de tipos y documento–nivel ([`integrity.md`](integrity.md) § 12 y § 15).
- Admitir la vista `vehicles_unit_odometer` (creada con `RunSQL`, leída con un modelo no gestionado) como única definición del kilometraje de las unidades ([`tables/12-coupling.md`](tables/12-coupling.md)).
- Roles de base de datos separados (propietario de migraciones y rol de ejecución sin `DELETE` sobre tablas protegidas).
- Extensión `btree_gist` (obligatoria para las exclusiones) y, opcionalmente, `pg_trgm`.
- Versión de Django (columnas generadas desde 5.0; borrado a nivel de base de datos desde 6.0).
- Ubicación de las apps propuestas `documents`, `incidents` y `core`, y modelo de usuario propio desde la primera migración.
