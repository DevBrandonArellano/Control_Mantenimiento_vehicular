# Sistema de Gestión y Control de Flota Vehicular

_(Descripción del proyecto: la mantiene documentation-engineer a partir de `docs/PROJECT.md`.)_

## Cómo se trabaja en este repositorio
Este proyecto se desarrolla con la **AI Factory**: un equipo de 22 agentes de Claude Code con estado basado en evidencia. Abre Claude Code en esta carpeta y sigue `docs/FACTORY.md`.

## Base de datos
La inicialización de PostgreSQL (roles `fleet_owner`, `fleet_app`, `fleet_odometer_writer` y `fleet_test`, extensión `btree_gist` y privilegios) y su verificación están en [`src/database/README.md`](src/database/README.md): variables de entorno, secretos `_FILE`, contrato de `FLEET_OWNER_PASSWORD_SCRAM`, cómo repetir la inicialización y `verify-roles.sh`. El diseño del esquema está en [`docs/database/README.md`](docs/database/README.md). El servicio `db` de Compose que monta `src/database/initdb` llega con TASK-009.
