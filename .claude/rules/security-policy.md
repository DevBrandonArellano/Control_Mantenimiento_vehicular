# Security Policy — Seguridad por diseño

> Aplica a todos los agentes. Herramientas concretas: `.claude/rules/stack/` y `factory.config.json → commands.security_scan`.

## Principios
- **Mínimo privilegio**: cada componente, usuario y agente con los permisos justos.
- **Denegar por defecto**: lo que no está permitido explícitamente está prohibido (autorización, CORS, rutas, puertos).
- **Defensa en profundidad**: validar en el borde y también en el dominio; no confiar en el cliente.
- **Seguro por defecto**: la configuración inicial es la segura; abrir requiere decisión explícita.

## Reglas obligatorias
- **Secretos**: nunca en el código, en el repositorio, en logs ni en mensajes. Van en variables de entorno o gestor de secretos. Ningún agente lee `.env*` (bloqueado en `.claude/settings.json`). Solo se versiona `.env.example` sin valores.
- **Entradas**: toda entrada externa se valida (tipo, rango, longitud, formato) y se codifica en la salida según el contexto (HTML, SQL, shell, URL).
- **Consultas**: siempre parametrizadas. Nada de concatenar SQL ni comandos de shell con datos del usuario.
- **Autenticación**: algoritmos y librerías estándar; contraseñas con hash adaptativo (argon2id/bcrypt); sesiones y tokens con caducidad y rotación.
- **Autorización**: comprobada en el servidor en cada operación, por recurso (evitar IDOR).
- **Dependencias**: versiones fijadas, sin dependencias abandonadas ni con CVE conocidos sin mitigar. Añadir una dependencia de producción requiere tu aprobación.
- **Datos personales**: minimizar, cifrar en tránsito (TLS) y en reposo cuando aplique; no registrarlos en logs.
- **Errores**: sin detalles internos hacia el usuario (ver `coding-standards.md` §5).
- **Referencia**: OWASP Top 10 y OWASP ASVS para el análisis de `security-engineer`.

## Qué dispara riesgo R3
Cualquier cambio que toque: autenticación o autorización · pagos · datos personales o sensibles · migraciones destructivas · infraestructura, CI/CD o secretos · releases · arquitectura. R3 exige revisión de `security-engineer` y `software-architect`, `security_scan` y tu aprobación.

## Si se detecta una vulnerabilidad
`security-engineer` la reporta como hallazgo `[BLOCKER]` o `[MAJOR]` en su informe; technical-lead la registra con `state.sh issue`; el agente dueño la corrige. Nadie la documenta fuera del repositorio.
