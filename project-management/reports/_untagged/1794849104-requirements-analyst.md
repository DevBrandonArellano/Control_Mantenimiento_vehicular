<!-- capturado por capture-report.sh · 2026-11-16 12:11:44 · evento=PostToolUse · agent_id=ab5a5c79bf05818e5 -->
`docs/PROJECT.md` quedó relleno (ambas ediciones se aplicaron sin denegación del hook ni del diálogo de permisos). Es el único archivo tocado: `D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\PROJECT.md`.

Se conservan todos los encabezados de la plantilla, la nota "Quién escribe qué" y la nota de la sección Stack. No añadí encabezados nuevos; lo pendiente va marcado en línea con **(pendiente de confirmar)**.

## (a) Diferencias entre borrador y especificación

**Cosas que el borrador inventó o endureció (corregidas):**

1. **Bloqueo de asignación por "suspendido por seguridad".** El borrador decía que no se asigna un camión "fuera de servicio, suspendido por seguridad o con inspección crítica pendiente". La especificación (sección 8) solo nombra fuera de servicio e inspección crítica pendiente. Lo retiré por la sección 17.1 y lo elevo como pregunta (P3).
2. **"Bloquea" frente a "debe poder bloquear".** La sección 6, regla 6, dice que una condición crítica "debe poder bloquear la asignación". El borrador lo convertía en bloqueo automático. Restituí la redacción original (P10).
3. **Correo electrónico como exclusión decidida.** El borrador excluía el "envío real por correo y WhatsApp en la primera versión". La sección 9 solo dice "dejar preparada una arquitectura para correo y posteriormente WhatsApp". Dejé WhatsApp como posterior, que es lo que dice el texto, y el envío real de correo como pendiente de confirmar (P22).
4. **Celery + Redis como stack fijo.** La sección 2 dice "puedes utilizar… cuando sea necesario". Quedó como opción permitida que decide `ADR-001`; lo obligatorio es el "servicio de tareas programadas".
5. **"Umbrales de alerta configurables" en general.** La especificación solo declara configurables los planes de mantenimiento, la vida útil de llantas, los porcentajes de llantas y los intervalos de licencias. Lo acoté a eso.
6. **Visión.** Quité "en especial llantas" y "auditoría", que no están en la sección 1 (dice "trazabilidad"). Quité también "en Ecuador", que no figura en la especificación; Ecuador queda en Restricciones, etiquetado como indicación del usuario.

**Cosas que faltaban (añadidas, todas de la especificación):**

- Los cinco estados del vehículo.
- Mantenimiento como "módulo prioritario", el cálculo del kilometraje restante y la consulta de garantías vigentes.
- Los cuatro resultados por elemento de inspección.
- La consulta de quién usó un camión en una fecha.
- Los tipos de alerta y las cinco prioridades.
- Reportes de costos, calendario de mantenimientos y API REST documentada.
- Los campos del registro de auditoría.
- La documentación de instalación y operación.
- Reglas: cada camión con su inspección semanal y detección de pendientes; las observaciones críticas generan alertas; los valores de ejemplo no son definitivos; la validación en aplicación y en base de datos.
- Restricciones de seguridad y calidad de la sección 13.

**Otros ajustes:**

- Las reglas de proceso ("no inventar reglas", "sin código incompleto", fases) pasaron de Reglas de negocio a Restricciones.
- La pregunta de vías públicas frente a solo planta quedó explícita en Restricciones y en Excluido, sin suponer respuesta.
- GPS/telemetría, facturación electrónica e integraciones siguen como pendientes, no como exclusión.
- Stack sin versiones, con remisión a `ADR-001`.
- La referencia a `docs/SPEC_ORIGINAL.md` indica que el archivo se crea en la primera tarea y que, si difieren, manda la especificación.
- Ecuador y el reparto de modelos se conservan, etiquetados como "indicación del usuario, no figura en la especificación".

## (b) Ambigüedades, faltantes y preguntas para el usuario (entrada a la Fase 1)

**Contexto operativo**
- **P1.** ¿Los camiones circulan por vías públicas o solo dentro de la planta? De ello dependen matrícula, revisión técnica vehicular y SOAT, y también el significado de "Documentación del vehículo" (elemento de inspección) y de la alerta "Documentación pendiente". La especificación no define qué documentos son ni sus vencimientos.
- **P2.** ¿Solo camiones, o también remolques, montacargas u otros equipos? ¿Una planta o varias? ¿Cuántos vehículos, conductores y usuarios concurrentes?

**Vehículos y kilometraje**
- **P3.** ¿Se puede asignar un vehículo "En mantenimiento" o "Suspendido por seguridad"? La sección 8 solo prohíbe "fuera de servicio". Recomiendo permitir la asignación solo en "Disponible", pero es regla de seguridad y la decide el usuario.
- **P4.** ¿Quién cambia cada estado y con qué transiciones? ¿Cuáles son automáticas (por asignación, apertura de mantenimiento, defecto crítico)?
- **P5.** ¿Qué es un kilometraje "confirmado"? ¿Qué fuentes actualizan el kilometraje actual (asignación, inspección, mantenimiento, registro manual)? ¿Quién autoriza el procedimiento de corrección a la baja?
- **P6.** ¿Hace falta horómetro (horas de motor)? Es habitual en vehículos que solo operan dentro de planta.
- **P7.** El vehículo no tiene un campo de "categoría de licencia requerida", pero la sección 7 exige validarla. ¿Cuál es la correspondencia entre tipo de licencia ANT y vehículo? Nótese que la regla 5 de la sección 8 solo menciona licencia vencida y omite la categoría.

**Mantenimiento**
- **P8.** ¿Los planes son solo por kilometraje, o también por tiempo u horas? Si hay plan por vehículo y por modelo, ¿cuál prevalece?
- **P9.** ¿Qué distingue "próximo", "pendiente" y "vencido", y con qué umbrales? ¿Un mantenimiento vencido bloquea la asignación? La especificación no lo dice.
- **P11.** ¿El mantenimiento tiene flujo de estados (programado, en curso, finalizado)? ¿Hay catálogo de talleres y de repuestos? ¿Inventario de repuestos?
- **P12.** ¿La garantía es solo por fecha, o también por kilometraje? ¿Con cuánta antelación es "próxima a vencer"? ¿Los costos van con o sin IVA? ¿Qué formatos, tamaño máximo y retención tienen los adjuntos?

**Llantas**
- **P13.** ¿Cuál es el esquema de posiciones (configuración de ejes por modelo)? ¿Se gestionan llantas de repuesto y llantas en bodega sin montar? El ejemplo habla de "cuatro llantas".
- **P14.** Si una llanta pasa a otro camión, ¿cómo se acumula su vida útil? ¿Hay reencauche? ¿Se mide la profundidad de labrado? ¿Alcanzar el límite bloquea algo o solo alerta?

**Inspecciones**
- **P10.** ¿El bloqueo por condición crítica es automático o lo decide el Supervisor? ¿Qué elementos o resultados son "críticos"? ¿"Defectuoso" es siempre crítico, o la criticidad se configura por elemento?
- **P15.** Contradicción: la sección 6 dice que "cada conductor" inspecciona una vez por semana y la regla 1 dice "cada camión". ¿Quién inspecciona un camión sin conductor asignado, o uno usado por varios?
- **P16.** ¿"Semana" es calendario (lunes a domingo) o ventana móvil de 7 días?
- **P17.** ¿"Inspección crítica pendiente" significa hallazgo crítico sin liberar, o inspección semanal no realizada? ¿La falta de inspección bloquea la asignación?
- **P18.** ¿Las fotos son obligatorias en defectos? ¿Hay conectividad en toda la planta, o se necesita modo sin conexión? ¿Se versionan las plantillas?

**Conductores**
- **P19.** ¿Cada conductor es usuario del sistema? ¿Puede tener varias licencias? ¿Qué valores tiene "estado laboral"? ¿Se controlan puntos de licencia o exámenes médicos?

**Asignaciones**
- **P20.** ¿Qué es una "asignación incompatible" para un conductor? ¿Hay asignaciones programadas a futuro? ¿Cuál es el flujo (solicitud, autorización, entrega, devolución)? ¿Puede autorizar quien la crea?
- **P21.** ¿En qué unidad va el nivel de combustible? ¿Se registran cargas de combustible y consumo? "Novedades" e "incidencias" aparecen en roles y gráficos, pero ningún módulo las define: ¿qué entidad, estados y flujo tienen?

**Alertas**
- **P22.** ¿El envío real por correo entra en la primera versión? ¿Hay servidor SMTP corporativo?
- **P23.** ¿Cuáles son los estados de una alerta? ¿Cómo se asigna el responsable? ¿Se resuelve sola o a mano? ¿Hay escalamiento? ¿Quién recibe cada tipo? ¿Con qué frecuencia se evalúan?

**Roles, autenticación y auditoría**
- **P24.** Ningún rol tiene asignada la gestión de llantas, la edición de plantillas de inspección ni el registro de kilometraje. ¿Los roles son fijos o configurables? ¿Un usuario puede tener varios?
- **P25.** ¿Qué mecanismo de autenticación, política de contraseñas y 2FA se quiere? ¿Integración con el directorio corporativo? ¿Acceso solo desde la red interna, o también desde fuera? ¿HTTPS con certificado interno?
- **P26.** ¿Qué operaciones son "críticas" para auditoría? ¿Cuánto se retiene y quién la consulta?

**Dashboard y reportes**
- **P27.** ¿Cómo se calcula "disponibilidad de la flota"? ¿Qué reportes concretos se quieren y en qué formato de exportación (PDF, Excel)?

**No funcionales**
- **P28.** ¿Qué servidor (sistema operativo y hardware)? ¿Con qué frecuencia y retención se hacen los respaldos, y qué RPO/RTO se espera? ¿Hay carga inicial de datos (por ejemplo desde Excel)? ¿Idioma solo español? ¿Qué navegadores?

**Conflictos internos de la especificación**
- **C1.** La auditoría está en la Fase 7, pero la corrección de kilometraje "auditada" (Fase 3) y la modificación de inspecciones con trazabilidad (Fase 5) la necesitan antes.
- **C2.** Las "alertas por kilometraje" están en la Fase 4 y el motor de alertas en la Fase 7.
- **C3.** Hay "dashboard inicial" en la Fase 3 y dashboard gerencial en la Fase 7, sin delimitar el alcance de cada uno.
- **C4.** La sección 1 pide que el asistente actúe como arquitecto y desarrollador único, mientras que el proyecto se construye con la fábrica de agentes; las fases 1 a 8 hay que mapearlas a `docs/ROADMAP.md`.

**Disparadores de R3**
- Autenticación, sesiones y RBAC (secciones 11 y 13).
- Datos personales de conductores: identificación, teléfono, correo y licencia. Aplica la Ley Orgánica de Protección de Datos Personales de Ecuador, que la especificación no menciona.
- Infraestructura y secretos (Docker, `.env`).
- Auditoría con dirección IP.

## INFORME
TASK-ID: ninguno
Agente: requirements-analyst
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\PROJECT.md
Comandos ejecutados:
- ninguno
Hallazgos:
- [MINOR] docs/PROJECT.md — referencia a `docs/SPEC_ORIGINAL.md`, que aún no existe; debe crearse en la primera tarea → technical-lead
- [MINOR] spec sección 8 frente a sección 3 — los estados "En mantenimiento" y "Suspendido por seguridad" no figuran entre las prohibiciones de asignación; requiere decisión del usuario (P3) → technical-lead
- [MINOR] spec sección 16 — orden de fases en conflicto con dependencias de auditoría y motor de alertas (C1, C2, C3) → project-manager
- [MINOR] spec sección 6 — contradicción "cada conductor" frente a "cada camión" en la inspección semanal (P15) → technical-lead
Pendientes:
- Confirmar con el usuario si los camiones circulan por vías públicas o solo en planta (P1)
- Confirmar si el envío real por correo entra en la primera versión (P22)
- Confirmar GPS/telemetría, facturación electrónica e integraciones
- Resolver P2 a P28 y C1 a C4 en la tarea de análisis de la Fase 1
- Clasificar el riesgo (R3) de las tareas de autenticación, RBAC y datos personales de conductores
