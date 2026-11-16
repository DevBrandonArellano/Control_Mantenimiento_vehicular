# Supuestos y preguntas que condicionan el esquema

> Propuesta v1 (TASK-004, 2026-11-16). Las preguntas P1 a P28 son las del informe de `requirements-analyst` (entrada a la Fase 1); aquí solo se explica **cómo afecta cada una al esquema** y qué hace el diseño mientras no hay respuesta. Las preguntas nuevas que surgen del diseño de datos llevan el prefijo **DB-n** para no chocar con la numeración del analista; se proponen para que TASK-002 las incorpore.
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
| **P7** Categoría de licencia frente a vehículo | Validación de seguridad de la asignación; posible tabla de equivalencias | 05–06 |

## Contexto operativo
- **P1. Vías públicas.** Resuelta por el usuario el 2026-11-16: sí circulan. Consecuencias: `vehicles_vehicle.plate` es `NOT NULL` y único; entran `documents_document_type` y `documents_vehicle_document`. **SUPUESTO**: todo camión tiene placa (si hay unidades en trámite, la placa pasa a nula con único parcial).
- **Documentación legal (decisión del usuario del 2026-11-16, detalle pendiente).** Modelada de forma genérica (tipo configurable, número, emisor, vigencia, adjunto, renovaciones). **Pendiente**: campos por tipo, antelación de alertas, otros documentos y si un vencido bloquea la asignación (regla de seguridad; **no modelada**).
- **P2. Tipos de equipo, sedes, volumen.** **SUPUESTO**: solo camiones y una sola planta; no hay tabla de sedes ni de tipo de vehículo. Si hay remolques u otros equipos, se añade `vehicles_vehicle_type` (catálogo) y la FK en el vehículo; si hay varias plantas, `core_site` y una FK en vehículo, conductor y usuario (cambio compatible, pero toca autorización por sede). Volumen: escenario provisional en [`README.md`](README.md) § 12.

## Vehículos y kilometraje
- **P3. Estados que permiten asignar.** **Cabe**: el esquema solo impone `OUT_OF_SERVICE` (explícito en la sección 8). El resto lo aplicará el servicio según la respuesta.
- **P4. Transiciones y estados automáticos.** **Cabe**: no hay transiciones en el esquema; `vehicles_vehicle_status_change` registra todas. **SUPUESTO**: `operational_status` almacenado (no derivado). **DB-1**: ¿cómo se da de baja definitivamente un vehículo (venta, chatarra)? No hay estado para ello entre los cinco de la especificación; propuesta: sexto estado `DECOMMISSIONED` o fecha de baja, solo si el usuario lo confirma.
- **P5. Kilometraje confirmado.** **SUPUESTO**: columnas `is_confirmed`, `confirmed_by_id` y lista de fuentes (`INITIAL`, `MANUAL`, `ASSIGNMENT_START`, `ASSIGNMENT_END`, `INSPECTION`, `MAINTENANCE`, `CORRECTION`). Si toda lectura nace confirmada, las columnas de confirmación se rellenan al insertar. Pendiente también: lecturas con fecha anterior a la última, efecto de anular la última lectura, quién autoriza correcciones.
- **P6. Horómetro.** **No modelado**. Si se confirma: tabla `vehicles_hour_meter_reading` paralela a la de kilometraje (mismas reglas), `current_engine_hours` en el vehículo e `interval_engine_hours` en la tarea de plan. Cambio compatible.
- **P7. Categoría de licencia del vehículo.** **SUPUESTO**: `vehicles_vehicle.required_license_category_id` nula. **No modelado**: equivalencias entre categorías ANT (`drivers_license_category_coverage`). La validación de categoría en la asignación no se activa hasta la respuesta.
- **DB-2. Unidad de la capacidad de carga.** **SUPUESTO**: kilogramos (`load_capacity_kg`). La especificación no da unidad.

## Mantenimiento
- **P8. Planes por km, tiempo u horas; precedencia.** **SUPUESTO**: `interval_km` e `interval_days`, ambos opcionales con al menos uno; vence lo primero que se cumpla; un plan activo por vehículo y uno por modelo; para un mismo tipo, la tarea del plan del vehículo prevalece sobre la del modelo. Pendiente: punto de partida sin ejecución previa.
- **P9. Próximo, pendiente, vencido; bloqueo.** **Cabe**: niveles configurables en `notifications_alert_rule_threshold` (unidad `KM` o `DAYS`, positivos antes, negativos después). Bloqueo por mantenimiento vencido: **no modelado**.
- **P11. Flujo de estados, talleres, repuestos.** **SUPUESTO**: estados `SCHEDULED`, `IN_PROGRESS`, `COMPLETED` (si no hay flujo, todo nace `COMPLETED`); taller como catálogo `maintenance_provider`; técnico y repuestos como texto libre; varias tareas por registro. Inventario de repuestos: **no modelado**.
- **P12. Garantía por km, IVA, adjuntos.** **SUPUESTO**: `maintenance_warranty.km_limit` opcional; `tax_amount` opcional con total generado. **DB-3**: ¿los costos de mano de obra y repuestos se capturan con o sin IVA? Formatos, tamaño y retención de adjuntos: configuración, no esquema.

## Llantas
- **P13. Esquema de posiciones, repuestos, bodega.** **SUPUESTO**: esquema de posiciones (`tires_tire_position_layout`) asignado a cada vehículo, posiciones de repuesto (`is_spare`), llanta en bodega = activa sin montaje abierto. Si el esquema debe venir del modelo, se añade la FK en `vehicles_vehicle_model` como valor sugerido.
- **P14. Vida acumulada, reencauche, labrado, bloqueos.** **Cabe** la llanta que cambia de camión (montajes en varios vehículos; propuesta: la vida consumida suma todos los montajes). **No modelado**: reencauche (`tires_tire_life_cycle`), profundidad de labrado (`tread_depth_mm` en el evento), bloqueo al alcanzar el límite. Si las llantas de repuesto cuentan desgaste: pendiente.

## Inspecciones
- **P10. Criticidad y bloqueo.** **SUPUESTO**: criticidad configurable por elemento (`is_safety_critical`, sin valor por defecto) aplicada a `DEFECTIVE`; la respuesta guarda `is_critical` calculado en su momento. **Cabe** el bloqueo automático o manual (`vehicles_vehicle_hold.placed_by_id` nulo o no).
- **P15. Conductor o camión.** **Cabe**: la inspección es del vehículo y registra conductor (opcional) y usuario que la realiza. **SUPUESTO**: sin unicidad por vehículo y semana (se puede añadir).
- **P16. Semana calendario o móvil.** **Cabe**: `period_start` lo calcula la aplicación según `core_setting`.
- **P17. "Inspección crítica pendiente".** **Cabe** cualquiera de las dos lecturas: hallazgo sin liberar = retención abierta; inspección no hecha = ausencia de fila para la semana. Qué bloquea la asignación lo decide el usuario.
- **P18. Fotos, conectividad, versionado.** Versionado de plantillas: **resuelto por diseño** (versiones inmutables). **SUPUESTO**: foto obligatoria configurable por elemento; `client_request_id` para envíos idempotentes desde tabletas (sirve también si hay modo sin conexión). Plantillas por modelo: **no modelado** (ampliación prevista).

## Conductores
- **P19. Conductor como usuario; varias licencias; estado laboral; puntos y exámenes.** **SUPUESTO**: `user_id` opcional y único; una licencia actual por conductor con varias categorías (N:M); estado laboral como catálogo. Puntos y exámenes médicos: **no modelados** (serían documentos del conductor).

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

## Decisiones que se trasladan a `software-architect` (TASK-001)
- Admitir disparadores de PostgreSQL (con `RunSQL` o con `django-pgtrigger`, dependencia que requiere aprobación) para las reglas de [`integrity.md`](integrity.md) § 9.
- Roles de base de datos separados (propietario de migraciones y rol de ejecución sin `DELETE` sobre tablas protegidas).
- Extensión `btree_gist` (obligatoria para las exclusiones) y, opcionalmente, `pg_trgm`.
- Versión de Django (columnas generadas desde 5.0; borrado a nivel de base de datos desde 6.0).
- Ubicación de las apps propuestas `documents`, `incidents` y `core`, y modelo de usuario propio desde la primera migración.
