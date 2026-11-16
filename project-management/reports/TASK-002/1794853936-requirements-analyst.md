<!-- capturado por capture-report.sh · 2026-11-16 13:32:16 · evento=PostToolUse · agent_id=af2095d6e163b2f54 -->
He terminado el análisis de la Fase 1: las secciones `## Requisitos` y `## Criterios de aceptación` de TASK-002.md están completas. Solo edité ese archivo, y ningún hook ni diálogo de permisos denegó nada. El frontmatter, los encabezados `##` de la plantilla, Objetivo, Justificación del riesgo y el historial de estados están intactos; lo comprobé con grep.

Archivo: D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\project-management\tasks\TASK-002.md

## Contenido
Todo va con subencabezados `###`.

**En `## Requisitos`:**
- **0. Convenciones**: fuentes, prefijos y marcas [SO] y [R3]. Registra las decisiones ya tomadas como DU-1 a DU-6 (vías públicas, Ecuador, stack, C1, C2 y C3).
- **1. Análisis por módulo**: 14 bloques, con lo que pide la especificación, lo que supone y lo que falta.
- **2. Requerimientos funcionales**: 13 módulos con prefijo RF-<MÓDULO>-NN (VEH, DOC, MNT, TIR, INS, DRV, ASG, ALR, DSH, USR, AUD, INF y UI), cada uno trazado a su sección de la especificación o a una decisión del usuario.
- **3. No funcionales**: RNF-01 a RNF-18. Las cifras de rendimiento, disponibilidad, accesibilidad y navegadores van marcadas como SUPUESTO.
- **4. Reglas de negocio**: RN-01 a RN-40, en tabla con origen, marca [SO] y pregunta de la que dependen. Añadí una lista aparte de 9 reglas de seguridad operativa que no existen hasta que el usuario decida, y que no se implementan ni como bloqueo ni como permiso por defecto.
- **5. Casos de uso**: 28 en total (UC-ADS 5, UC-ADF 10, UC-SUP 5, UC-CON 5, UC-GER 3). Cada uno con actor, precondiciones, flujo principal, flujos alternativos y reglas.
- **6. Conflictos**: C1 a C24.
  - C1 y C2 resueltos.
  - C3 resuelto en parte: faltan los indicadores (P33).
  - C4 sigue pendiente.
  - C5 a C24 son nuevos.
- **7. Preguntas**:
  - P1 queda respondida en parte; su detalle pasa a P29, P30, P31 y P34.
  - P2 a P28 conservan su número y he añadido P29 a P50.
  - Cada pregunta indica por qué importa, las opciones, mi recomendación y la fase a la que bloquea.
  - Separo las que bloquean el inicio del desarrollo (17, por orden de urgencia) de las que pueden esperar a su fase, agrupadas por módulo.
- **8. Supuestos**: SUP-01 a SUP-10. Ninguno afecta a la seguridad operativa.

**En `## Criterios de aceptación`:** dos criterios transversales (AC-GEN-01 y 02) y 89 criterios Dado/Cuando/Entonces en los 11 módulos pedidos, más la documentación legal. Cada uno enlaza a sus RF y RN y, si depende de una pregunta abierta, lo indica con "condicionado a PN".

No afirmo como hecho ninguna norma ecuatoriana. La denominación SOAT o SPPAT, las categorías de licencia ANT, la Ley Orgánica de Protección de Datos Personales y la tarifa de IVA quedan "a verificar" y convertidas en preguntas.

## Las diez preguntas más urgentes (bloquean el inicio del desarrollo)
1. **P5: qué es un kilometraje "confirmado", qué fuentes lo actualizan y quién autoriza corregirlo a la baja** [SO]. Recomiendo que toda captura confirme si no es inferior a la última, y que la corrección la solicite el Administrador de flota y la autorice otro rol (Supervisor o Administrador del sistema), con motivo y auditoría.
2. **P4: transiciones de estado del vehículo, quién las hace y cuáles son automáticas** [SO]. Recomiendo que "Asignado" se derive de la asignación activa y que el resto sean manuales con motivo. Quitar "Suspendido por seguridad" equivaldría a la liberación por el Supervisor.
3. **P46: separación de funciones** [SO][R3]. Recomiendo que quien solicita nunca autorice la misma operación, incluido el Administrador del sistema. Se aplicaría a la corrección de kilometraje, a las asignaciones y a las liberaciones.
4. **P24: roles fijos o configurables, varios roles por usuario y funciones que no tienen dueño** (llantas, plantilla de inspección, kilometraje, documentación legal). Recomiendo roles fijos con varios por usuario, y el reparto provisional del supuesto SUP-03.
5. **P25: autenticación, contraseñas, 2FA, directorio corporativo, acceso y HTTPS** [R3]. Recomiendo usuarios locales, 2FA obligatorio para el Administrador del sistema, acceso solo desde la red interna y HTTPS con certificado interno. Si la empresa tiene directorio corporativo, conviene decidirlo ya.
6. **P26: lista de operaciones críticas que se auditan desde la Fase 3.** Recomiendo las que nombra la especificación, más altas, modificaciones y anulaciones de usuarios, roles, vehículos y kilometraje, y los cambios de configuración.
7. **P2: solo camiones o también otros equipos, una o varias plantas, y volumen.** Recomiendo un tipo de vehículo configurable y una sola planta, salvo que ya haya varias.
8. **P28: servidor, respaldos con su RPO/RTO, carga inicial de datos, idioma y navegadores.** Recomiendo seguir la política de TI de la empresa. Si no la hay, respaldo diario con copia fuera del servidor.
9. **P33: indicadores concretos del dashboard inicial.** Recomiendo vehículos por estado y vehículos sin lectura de kilometraje en N días, con N a fijar por el usuario.
10. **P32: Ley Orgánica de Protección de Datos Personales**, con obligaciones a verificar [R3]. Recomiendo aplicar ya minimización, acceso por rol y no registrar datos personales en logs, con revisión del área legal antes de la Fase 5.

C4 (confirmar que la fábrica de agentes sustituye al "único asistente") también hace falta para cerrar MILESTONE-01; es un sí o un no. Las demás bloqueantes están en la sección 7.1 del archivo: P6 horómetro, P35 identificadores y baja del vehículo, P48 tabletas compartidas, P34 fase de la documentación legal, P47 quién anula cada registro y P7 categoría de licencia por vehículo.

## INFORME
TASK-ID: TASK-002
Agente: requirements-analyst
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: PENDIENTE (matizar la Visión de docs/PROJECT.md por C5, con aprobación del usuario; incorporar P29-P50 y la fase de la documentación legal (P34, C20) a docs/ROADMAP.md, con aprobación del usuario)
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\project-management\tasks\TASK-002.md
Comandos ejecutados:
- ninguno (solo lectura y edición de archivos)
Hallazgos:
- [MAJOR] docs/ROADMAP.md — la documentación legal del vehículo (DU-1) no está asignada a ninguna fase (C20); requiere decisión del usuario (P34) y CHANGE:roadmap-* → project-manager
- [MINOR] docs/ROADMAP.md — las listas de "Decisiones del usuario necesarias" de cada hito y el criterio de salida de MILESTONE-01 citan P1 a P28; faltan P29 a P50 y C5 a C24 → project-manager
- [MINOR] docs/PROJECT.md:11 — la Visión dice "dentro de una planta industrial", lo que no encaja con la circulación por vías públicas (C5) → technical-lead (elevar al usuario)
- [MINOR] docs/PROJECT.md:20 — el término "SOAT" puede no ser la denominación vigente (P29, a verificar) → technical-lead (elevar al usuario)
- [MINOR] project-management/tasks/TASK-002.md, sección Criterios de aceptación — los redactó el analista por encargo; según la regla 5, test-analyst debe revisarlos y completarlos antes de VERIFIED → technical-lead
- [MINOR] project-management/tasks/TASK-002.md, sección 6 (C17) — tensión entre "formularios con validaciones" y "no duplicar lógica"; es una decisión técnica, no de negocio → software-architect (TASK-001)
Pendientes:
- Respuesta del usuario a las 17 preguntas BLOQUEA-INICIO de la sección 7.1, en especial las diez listadas arriba, y a C4
- Confirmación del usuario de los supuestos SUP-01 a SUP-10
- Coordinar con TASK-004 (database-engineer) los puntos marcados "afecta a TASK-004": P2, P4, P5, P6, P7, P13, P35, C8, C10 y C21
- Revisión de los criterios de aceptación por test-analyst

