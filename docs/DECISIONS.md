# Architecture Decision Records

> **Quién escribe qué**
> - `software-architect` redacta los ADR con `- Estado: PROPOSED`.
> - Solo `scripts/approve.sh ADR-NNN "<motivo>"` los pasa a `ACCEPTED`, y eso exige tu aprobación. El hook bloquea cualquier otro intento.
> - Un ADR aceptado no se edita: se reemplaza con otro ADR (`- Estado: SUPERSEDED por ADR-NNN` lo añade software-architect con la aprobación del nuevo).
> - Cuando haya más de 20 ADR, se mueven a `docs/decisions/ADR-NNN.md` y este archivo queda como índice.
>
> **Formato** (lo leen los scripts):
>
> ```
> ## ADR-NNN: Título
> - Estado: PROPOSED | ACCEPTED (fecha) | SUPERSEDED por ADR-NNN | REJECTED
> - Fecha: YYYY-MM-DD
> - Tarea: TASK-NNN (si aplica)
> ### Contexto
> ### Decisión
> ### Alternativas consideradas
> ### Consecuencias
> ```
>
> `ADR-001` está reservado para la decisión de stack (skill `stack-setup`).
