# Coding Standards — reglas generales de ingeniería

> Aplican a **todos** los agentes, en cualquier stack. Las reglas de `.claude/rules/stack/` las especializan; no las contradicen (si chocan, gana esta salvo un ADR aprobado por el usuario).
> Contiene: Clean Code · SOLID · DRY y KISS · Separation of Concerns · Manejo de errores · Commits y ramas.
> Seguridad por diseño → `security-policy.md` · Testing automatizado → `testing-policy.md` · Documentación técnica → `documentation-policy.md`.

## 1. Clean Code
- Nombres que revelan intención; sin abreviaturas ambiguas ni números mágicos (usa constantes con nombre).
- Funciones pequeñas que hacen una sola cosa; un nivel de abstracción por función.
- Pocos parámetros (3 como referencia; más → objeto de parámetros).
- Sin código muerto, comentado ni `TODO` sin `ISSUE-NNN` asociado.
- Comentarios para el *porqué*, no para el *qué*. El código se explica con nombres.
- Formato y estilo los impone el linter del stack, no la preferencia del agente.

## 2. SOLID
- **S** — Responsabilidad única: un módulo tiene un solo motivo para cambiar.
- **O** — Abierto/cerrado: se extiende con nuevas implementaciones, no editando lógica estable.
- **L** — Sustitución de Liskov: una implementación respeta el contrato de su abstracción.
- **I** — Segregación de interfaces: interfaces pequeñas y específicas del cliente.
- **D** — Inversión de dependencias: el dominio depende de abstracciones; la infraestructura se inyecta.

## 3. DRY y KISS
- **DRY**: cada conocimiento tiene una sola representación. Antes de escribir, busca si ya existe (función, componente, tipo, regla).
- No abstraigas por adelantado: la segunda repetición se anota; la tercera se extrae.
- **KISS**: la solución más simple que cumple los criterios de aceptación. Sin capas, patrones ni dependencias que la tarea no exija.

## 4. Separation of Concerns
- Capas separadas según `docs/ARCHITECTURE.md` (p. ej. presentación · aplicación · dominio · infraestructura).
- La lógica de negocio no conoce HTTP, la UI ni la base de datos.
- Cada agente modifica solo su área (ver la matriz en `factory.config.json → agents`). Lo que sea de otra área se devuelve como hallazgo.

## 5. Manejo de errores
- Nunca silenciar un error (`catch` vacío, `except: pass`, ignorar el código de salida).
- Errores tipados o con código; mensajes accionables para quien los recibe.
- Validar en los bordes (entrada de usuario, API, archivos, colas) y fallar pronto.
- Separar errores esperados (validación, no encontrado) de inesperados (bug, infraestructura).
- No filtrar detalles internos (stack traces, SQL, rutas) a usuarios finales; sí registrarlos en logs.
- Operaciones con efectos: idempotentes o con compensación definida.

## 6. Commits y ramas
- Rama por tarea: `task/TASK-NNN-<slug>` (la crea `state.sh start`). Nunca se commitea código directamente en `main`.
- Mensaje: `TASK-NNN: <qué cambia, en imperativo>`. Sin el ID, el commit no cuenta como evidencia de implementación.
- Commits pequeños y coherentes; cada uno compila.
- En `main` solo se commitean cambios de gestión (`project-management/`, `docs/PROJECT.md`, `docs/ROADMAP.md`, `docs/DECISIONS.md`) con el mensaje `chore(pm): <qué>`.
- Merge a `main` solo con `state.sh integrate`, con tu aprobación.
