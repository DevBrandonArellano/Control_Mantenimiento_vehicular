---
id: TASK-003
title: Guardar la especificación original del usuario en docs
kind: docs
status: VERIFIED
risk: R1
milestone: MILESTONE-01
owner: documentation-engineer
specialists: 
depends_on: 
branch: task/TASK-003-guardar-la-especificaci-on-original-del
worktree: 
integrated: 2026-11-16
verified_at: 2026-11-16 13:10:20
blocked_from:
blocked_reason:
risks: 
created: 2026-11-16
updated: 2026-11-16
---

# TASK-003: Guardar la especificación original del usuario en docs

## Objetivo
Guardar el texto íntegro de la especificación del usuario como docs/SPEC_ORIGINAL.md, sin alterarlo.

## Justificación del riesgo
R1: solo documentación, un único archivo nuevo.

## Requisitos
Texto íntegro de la especificación del usuario, recuperado de la conversación del 2026-11-16. Es el contenido que debe quedar en `docs/SPEC_ORIGINAL.md`, desde el marcador de inicio hasta el de fin (sin incluir los marcadores).

<!-- SPEC-BEGIN -->
# PROYECTO: SISTEMA DE GESTIÓN Y CONTROL DE FLOTA VEHICULAR

## 1. Rol y objetivo

Actúa como un arquitecto de software senior, ingeniero de sistemas y desarrollador Full Stack especializado en aplicaciones empresariales.

Necesito desarrollar una aplicación web empresarial para gestionar integralmente los camiones que operan dentro de una planta industrial.

El objetivo principal es prevenir accidentes, controlar el mantenimiento preventivo y correctivo, administrar la vida útil de los componentes, gestionar a los conductores y mantener una trazabilidad completa del uso de cada vehículo.

La aplicación debe funcionar localmente dentro de la infraestructura de la empresa mediante Docker.

No quiero desarrollar un simple CRUD de vehículos. Necesito un sistema de gestión de flota con reglas de negocio, alertas automáticas, trazabilidad, indicadores y controles operativos.

## 2. Stack tecnológico obligatorio

### Backend
- Python.
- Django.
- Django REST Framework.
- Arquitectura modular por aplicaciones.
- PostgreSQL como motor de base de datos.
- Autenticación segura.
- API REST documentada.
- Validaciones tanto a nivel de aplicación como de base de datos.

### Frontend
- React.
- TypeScript.
- Vite.
- Tailwind CSS.
- Componentes reutilizables.
- Diseño responsive.
- Consumo de API REST.
- Formularios con validaciones.
- Tablas con filtros, búsqueda y paginación.

### Infraestructura
- Docker.
- Docker Compose.
- Contenedores independientes para frontend, backend y base de datos.
- Persistencia de información mediante volúmenes.
- Variables de entorno mediante archivos .env.
- Servicio de tareas programadas para notificaciones y procesos automáticos.
- Preparación para respaldos y restauración de base de datos.

Puedes utilizar Celery y Redis para tareas asíncronas y notificaciones programadas cuando sea necesario.

## 3. Módulo de gestión de vehículos

Debe permitir registrar y administrar cada camión.

Información requerida:

- Código interno del vehículo.
- Placa.
- Marca.
- Modelo.
- Año de fabricación.
- Número de chasis.
- Número de motor.
- Kilometraje actual.
- Fecha de adquisición.
- Capacidad de carga.
- Tipo de combustible.
- Estado operativo.

Estados del vehículo:
- Disponible.
- Asignado.
- En mantenimiento.
- Fuera de servicio.
- Suspendido por seguridad.

Cada vehículo debe tener una ficha individual con su historial completo.

Debe existir un historial de kilometraje que permita registrar:
- Kilometraje anterior.
- Kilometraje nuevo.
- Fecha de registro.
- Usuario que realizó el registro.
- Observaciones.

No permitir registros de kilometraje inferiores al último valor confirmado, salvo mediante un procedimiento administrativo autorizado y auditado.

## 4. Módulo de mantenimiento preventivo y correctivo

Este módulo es prioritario.

Debe permitir registrar mantenimientos de cualquier tipo:

- Cambio de aceite.
- Cambio de filtros.
- Sistema de frenos.
- Sistema de dirección.
- Sistema eléctrico.
- Suspensión.
- Transmisión.
- Sistema de refrigeración.
- Cambio de llantas.
- Otros trabajos.

Cada mantenimiento debe almacenar:

- Vehículo relacionado.
- Tipo de mantenimiento.
- Descripción del trabajo.
- Fecha de realización.
- Kilometraje al momento del mantenimiento.
- Taller o proveedor donde se realizó.
- Técnico responsable.
- Repuestos utilizados.
- Costo de mano de obra.
- Costo de repuestos.
- Costo total.
- Garantía del trabajo.
- Fecha de inicio de garantía.
- Fecha de vencimiento de garantía.
- Documento o factura adjunta.
- Observaciones.

Debe existir una sección para consultar los mantenimientos históricos y las garantías vigentes.

### Mantenimientos preventivos

El sistema debe permitir configurar planes de mantenimiento por vehículo o modelo.

Ejemplo:

- Cambio de aceite cada 10.000 km.
- Revisión de frenos cada 5.000 km.
- Revisión general cada 10.000 km.

Estos valores son ilustrativos y deben poder modificarse.

El sistema debe calcular automáticamente el kilometraje restante para el siguiente mantenimiento.

Debe generar alertas:
- Mantenimiento próximo.
- Mantenimiento pendiente.
- Mantenimiento vencido.

No utilizar valores fijos para todos los vehículos. Cada plan debe ser configurable.

## 5. Módulo de gestión y vida útil de llantas

Este módulo debe tener un control independiente de cada llanta.

Debe permitir registrar:

- Marca.
- Modelo.
- Medida.
- Número de serie.
- Fecha de instalación.
- Kilometraje de instalación.
- Vida útil estimada en kilómetros.
- Posición dentro del camión.
- Estado actual.
- Fecha de retiro.
- Kilometraje de retiro.
- Motivo de retiro.

Ejemplo:

Un camión instala cuatro llantas nuevas a los 120.000 km.

Se establece una vida útil estimada de 40.000 km.

El sistema debe calcular:

Kilometraje de retiro estimado = 120.000 + 40.000 = 160.000 km.

A partir del kilometraje actual debe calcular automáticamente:

- Vida útil consumida.
- Vida útil restante.
- Porcentaje de desgaste estimado.
- Kilometraje estimado para reemplazo.

Configurar alertas preventivas cuando:
- Se haya consumido el 75% de la vida útil.
- Se haya consumido el 90%.
- Se haya alcanzado el límite establecido.

Los porcentajes deben ser configurables.

IMPORTANTE: La vida útil por kilometraje es una estimación administrativa y no reemplaza la inspección física. Una llanta puede necesitar reemplazo antes de alcanzar el kilometraje estimado.

Debe permitirse registrar rotaciones de llantas entre posiciones, cambios de posición, reparaciones y retiros.

Cada movimiento debe conservar su historial para no perder la trazabilidad.

## 6. Módulo de inspección semanal de vehículos

Necesito implementar un protocolo de inspección visual que cada conductor debe completar una vez por semana.

El sistema debe permitir configurar una plantilla de inspección.

Elementos sugeridos:

### Inspección exterior
- Estado físico de la carrocería.
- Estado de espejos.
- Luces delanteras.
- Luces posteriores.
- Direccionales.
- Luces de freno.
- Parabrisas.
- Limpiaparabrisas.

### Inspección de llantas
- Presión de neumáticos.
- Desgaste visible.
- Cortes o deformaciones.
- Estado de las válvulas.
- Estado de las llantas de repuesto.

### Inspección mecánica
- Nivel de aceite.
- Nivel de refrigerante.
- Nivel de líquido de frenos.
- Posibles fugas.
- Estado visible de mangueras.
- Estado del sistema de frenos.
- Temperatura o anomalías reportadas del sistema.

### Inspección de seguridad
- Cinturones de seguridad.
- Extintor.
- Botiquín.
- Triángulos de seguridad.
- Herramientas básicas.
- Documentación del vehículo.

Cada elemento debe permitir seleccionar:

- Correcto.
- Observación.
- Defectuoso.
- No aplica.

También debe permitir agregar:
- Comentarios.
- Fotografías.
- Fecha y hora.
- Kilometraje.
- Conductor responsable.

### Reglas de negocio

1. Cada camión debe tener su inspección semanal.
2. El sistema debe identificar inspecciones pendientes.
3. Debe registrar quién realizó la inspección.
4. No permitir modificar inspecciones finalizadas sin autorización y trazabilidad.
5. Las observaciones críticas deben generar alertas.
6. Una condición crítica de seguridad debe poder bloquear la asignación del vehículo hasta su revisión y liberación autorizada.

La plantilla debe ser configurable sin necesidad de modificar código.

## 7. Módulo de gestión de conductores

Debe permitir registrar a los conductores.

Información:

- Nombres y apellidos.
- Número de identificación.
- Teléfono.
- Correo electrónico.
- Fecha de ingreso.
- Estado laboral.
- Número de licencia.
- Tipo de licencia.
- Fecha de emisión.
- Fecha de vencimiento.
- Observaciones.

### Control de vencimiento de licencias

El sistema debe generar alertas automáticas:

- Primera alerta: 6 meses antes del vencimiento.
- Segunda alerta: 3 meses antes del vencimiento.
- Tercera alerta: 1 mes antes del vencimiento.
- Alerta adicional cuando la licencia haya vencido.

Los intervalos deben ser configurables.

No permitir asignar un camión a un conductor con licencia vencida o sin la categoría correspondiente al vehículo.

Debe existir un historial de licencias renovadas.

## 8. Módulo de asignación y uso de vehículos

Este módulo debe registrar quién utilizó cada camión y durante qué período.

Debe permitir registrar:

- Vehículo.
- Conductor.
- Fecha y hora de salida.
- Fecha y hora de devolución.
- Kilometraje inicial.
- Kilometraje final.
- Nivel de combustible inicial.
- Nivel de combustible final.
- Motivo de utilización.
- Observaciones.
- Responsable de autorización.

Debe existir un proceso de entrega y recepción del vehículo.

Al entregar el camión se debe registrar su condición física y kilometraje.

Al devolverlo se debe realizar una nueva revisión y registrar novedades.

Reglas:

1. Un camión no puede tener dos asignaciones activas simultáneas.
2. Un conductor no puede tener asignaciones incompatibles.
3. No se debe asignar un camión fuera de servicio.
4. No se debe asignar un camión con inspección crítica pendiente.
5. No se debe asignar un camión a un conductor con licencia vencida.
6. Todas las asignaciones deben conservar su historial.

Debe ser posible consultar quién utilizó un camión en cualquier fecha determinada.

## 9. Sistema de alertas y notificaciones

Implementar un motor de alertas que controle:

- Mantenimientos próximos.
- Mantenimientos vencidos.
- Vida útil de llantas próxima a terminar.
- Garantías próximas a vencer.
- Licencias próximas a vencer.
- Inspecciones semanales pendientes.
- Vehículos fuera de servicio.
- Defectos críticos detectados.
- Documentación pendiente.

Cada alerta debe tener:

- Tipo.
- Prioridad.
- Fecha de generación.
- Vehículo o conductor relacionado.
- Descripción.
- Estado.
- Responsable.
- Fecha de resolución.

Prioridades:
- Informativa.
- Baja.
- Media.
- Alta.
- Crítica.

Las notificaciones deben visualizarse dentro de la aplicación.

Dejar preparada una arquitectura para notificaciones por correo electrónico y posteriormente WhatsApp.

Evitar generar múltiples alertas duplicadas para el mismo evento.

## 10. Dashboard gerencial

Crear un panel principal que permita conocer el estado general de la flota.

Indicadores sugeridos:

- Total de camiones registrados.
- Camiones disponibles.
- Camiones asignados.
- Camiones en mantenimiento.
- Camiones fuera de servicio.
- Mantenimientos próximos.
- Mantenimientos vencidos.
- Llantas próximas a reemplazo.
- Inspecciones semanales pendientes.
- Licencias próximas a vencer.

Incluir gráficos para:

- Costos de mantenimiento por mes.
- Costos por vehículo.
- Historial de mantenimientos.
- Disponibilidad de la flota.
- Vida útil de llantas.
- Incidencias reportadas.

Permitir filtrar por fechas y vehículo.

## 11. Roles y permisos

Implementar control de acceso basado en roles (RBAC).

Roles iniciales:

**Administrador del sistema**
- Acceso completo.
- Configuración de catálogos.
- Gestión de usuarios.
- Configuración de alertas.
- Auditoría.

**Administrador de flota**
- Registrar vehículos.
- Gestionar mantenimientos.
- Consultar costos.
- Administrar asignaciones.
- Gestionar conductores.

**Supervisor**
- Consultar vehículos.
- Autorizar asignaciones.
- Revisar inspecciones.
- Gestionar novedades.
- Autorizar liberaciones de vehículos.

**Conductor**
- Consultar sus asignaciones.
- Realizar inspecciones.
- Reportar novedades.
- Registrar entrega y devolución.

**Gerencia**
- Consultar dashboard.
- Consultar reportes.
- Consultar costos e indicadores.
- Sin permisos para modificar información operativa.

Los permisos deben verificarse en el backend, no solamente ocultando opciones en el frontend.

## 12. Auditoría y trazabilidad

Implementar un registro de auditoría.

Registrar:

- Usuario que realizó la acción.
- Fecha y hora.
- Tipo de operación.
- Registro afectado.
- Valores anteriores.
- Valores nuevos.
- Dirección IP cuando esté disponible.

Las operaciones críticas deben quedar auditadas.

No permitir eliminar físicamente información histórica importante como mantenimientos, inspecciones, asignaciones o registros de kilometraje. Utilizar mecanismos de anulación lógica y conservar el historial.

## 13. Seguridad y calidad

Aplicar buenas prácticas de desarrollo empresarial:

- Validaciones de datos.
- Protección de endpoints.
- Autenticación segura.
- Gestión de sesiones.
- Protección contra CSRF y XSS.
- Control de permisos.
- Gestión segura de secretos.
- Logs de aplicación.
- Manejo centralizado de errores.
- Transacciones de base de datos.
- Prevención de inconsistencias.
- Pruebas unitarias e integración.

Utilizar migraciones de Django para gestionar la evolución de la base de datos.

## 14. Diseño de interfaz

Quiero una interfaz moderna, profesional y empresarial.

Debe tener:

- Menú lateral.
- Dashboard principal.
- Tablas con filtros.
- Formularios claros.
- Indicadores visuales de estado.
- Calendario de mantenimientos.
- Historial por vehículo.
- Centro de notificaciones.

Utilizar Tailwind CSS para mantener consistencia visual.

La aplicación debe ser responsive y especialmente cómoda para utilizarse desde tablets y teléfonos durante las inspecciones.

Evitar interfaces recargadas.

## 15. Arquitectura y estructura del proyecto

Diseñar una estructura modular.

Backend sugerido:

- apps/vehicles
- apps/drivers
- apps/maintenance
- apps/tires
- apps/inspections
- apps/assignments
- apps/notifications
- apps/users
- apps/audit
- apps/reports

Frontend sugerido:

- src/components
- src/pages
- src/modules
- src/services
- src/hooks
- src/types
- src/layouts
- src/utils

Puedes proponer modificaciones justificadas si existe una estructura más adecuada.

## 16. Entregables y metodología de desarrollo

No desarrolles toda la aplicación en una sola respuesta.

Trabaja por etapas:

**FASE 1: Análisis y arquitectura**
- Analizar los requerimientos.
- Identificar reglas de negocio.
- Identificar posibles conflictos.
- Diseñar arquitectura.
- Diseñar modelo entidad-relación.
- Definir relaciones entre entidades.
- Identificar índices y restricciones.
- Definir estructura del proyecto.
- Definir estrategia de notificaciones.

**FASE 2: Infraestructura**
- Crear estructura del repositorio.
- Configurar Docker.
- Crear Docker Compose.
- Configurar PostgreSQL.
- Configurar Django.
- Configurar React, TypeScript y Tailwind.
- Verificar comunicación entre servicios.

**FASE 3: Usuarios y vehículos**
- Autenticación.
- Roles y permisos.
- CRUD de vehículos.
- Registro de kilometraje.
- Dashboard inicial.

**FASE 4: Mantenimientos y llantas**
- Planes preventivos.
- Historial de mantenimientos.
- Control de garantías.
- Gestión de llantas.
- Cálculo de vida útil.
- Alertas por kilometraje.

**FASE 5: Conductores e inspecciones**
- Gestión de conductores.
- Control de licencias.
- Protocolo semanal.
- Registro fotográfico.
- Reporte de novedades.

**FASE 6: Asignaciones**
- Entrega de vehículos.
- Devolución.
- Registro de kilometraje.
- Historial de utilización.
- Validaciones de seguridad.

**FASE 7: Reportes y alertas**
- Dashboard gerencial.
- Indicadores.
- Reportes de costos.
- Notificaciones automáticas.
- Auditoría.

**FASE 8: Pruebas y despliegue**
- Pruebas unitarias.
- Pruebas de integración.
- Pruebas de reglas de negocio.
- Pruebas de seguridad.
- Verificación de persistencia Docker.
- Procedimiento de respaldo y restauración.
- Documentación de instalación y operación.

## 17. Instrucciones importantes

1. No inventes reglas de negocio que puedan afectar la seguridad operativa.
2. Identifica las decisiones que necesitan confirmación antes de implementarlas.
3. No utilices datos ficticios como valores definitivos de mantenimiento.
4. Todos los intervalos de mantenimiento y vida útil deben ser configurables.
5. Mantén el código limpio, modular y documentado.
6. Evita duplicar lógica entre frontend y backend.
7. El backend siempre debe ser la fuente de verdad.
8. Prioriza la integridad de la información.
9. No avances a una fase nueva sin verificar la anterior.
10. No generes código incompleto ni simules funcionalidades que todavía no existen.

## PRIMERA TAREA

Por ahora NO escribas código.

Quiero que realices un análisis técnico y funcional completo del proyecto.

Entrégame:

1. Análisis de requerimientos.
2. Requerimientos funcionales y no funcionales.
3. Reglas de negocio.
4. Casos de uso por cada rol.
5. Modelo entidad-relación.
6. Propuesta de tablas y campos de PostgreSQL.
7. Diagrama de arquitectura.
8. Estructura de carpetas.
9. Estrategia de alertas automáticas.
10. Riesgos técnicos y operativos.
11. Plan de implementación por fases.
12. Criterios de aceptación para cada módulo.

Identifica los requerimientos faltantes y formula las preguntas necesarias antes de comenzar el desarrollo.

El resultado debe tener calidad de un proyecto empresarial que será utilizado en una planta industrial real.
<!-- SPEC-END -->

## Criterios de aceptación
_(test-analyst o technical-lead: escenarios Dado/Cuando/Entonces y casos límite)_

## Contrato
_(si cambia la API: referencia a docs/api/openapi.yaml y a la tarea de api-architect)_

## Hallazgos
_(technical-lead: ISSUE-NNN abiertos por esta tarea)_

## Historial de estados
| Fecha | Transición | Motivo |
|---|---|---|
| 2026-11-16 12:13 | — → PLANNED | creada |
| 2026-11-16 12:14 | PLANNED → IN_PROGRESS | iniciada |
| 2026-11-16 13:07 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-16 13:07 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-16 13:10 | IN_REVIEW → VERIFIED | evidencia comprobada por state.sh |
| 2026-11-16 13:10 | VERIFIED → VERIFIED (integrada en main) | merge aprobado por el usuario |
