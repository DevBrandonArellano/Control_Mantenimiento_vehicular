# Dominio 1 — Usuarios, roles y permisos

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 9.
> Estado: **FIRME** el uso de un modelo de usuario propio y de los grupos de Django como roles. **SUPUESTO (pendiente de confirmar, P24 y P25)**: roles configurables y múltiples por usuario, mecanismo de autenticación.

## Decisión: reutilizar `django.contrib.auth`
- La sección 11 pide RBAC con cinco roles iniciales. Django ya trae usuarios, grupos y permisos con sus tablas y su verificación en el backend; reimplementarlos violaría DRY y KISS.
- **Rol = grupo de Django** (`auth_group`). Los cinco roles iniciales se crean con una migración de datos (nombres de la sección 11). Los permisos de negocio que no son CRUD (autorizar asignación, liberar vehículo, corregir kilometraje, enmendar inspección, configurar alertas) se declaran como permisos personalizados en `Meta.permissions` del modelo correspondiente y quedan en `auth_permission`.
- **Modelo de usuario propio** (`users_user`, `AUTH_USER_MODEL = "users.User"`) desde la primera migración, aunque al principio sea igual al de Django: cambiar de modelo de usuario con datos ya creados es una migración difícil. Esto es **FIRME** y se comunica a TASK-001.
- Este esquema admite las dos respuestas razonables a P24:
  - roles configurables y varios por usuario: es el comportamiento nativo (`users_user_groups` es N:M);
  - roles fijos y uno por usuario: se añade `UNIQUE (user_id)` en `users_user_groups` y se impide crear grupos desde la interfaz.
- Sesiones o tokens (`django_session` u otras tablas de la librería de autenticación) dependen de P25 y los define TASK-001; no se detallan aquí.

## `users_user`
Usuario que inicia sesión. No se borra: se desactiva.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `username` | `varchar(150)` | NO | | Identificador de inicio de sesión |
| `password` | `varchar(128)` | NO | | Hash de Django (argon2id según `security-policy.md`). Nunca se audita su valor |
| `first_name` | `varchar(150)` | NO | `''` | |
| `last_name` | `varchar(150)` | NO | `''` | |
| `email` | `varchar(254)` | NO | `''` | |
| `is_active` | `boolean` | NO | `true` | Desactivación en lugar de borrado |
| `is_staff` | `boolean` | NO | `false` | Acceso al admin de Django (si se habilita) |
| `is_superuser` | `boolean` | NO | `false` | |
| `last_login` | `timestamptz` | SÍ | | |
| `date_joined` | `timestamptz` | NO | `now()` | |

- Restricciones:
  - `users_user_username_uniq`: `UNIQUE (lower(username))`. Evita dos cuentas que solo difieren en mayúsculas.
  - `users_user_email_uniq`: `UNIQUE (lower(email)) WHERE email <> ''`. Parcial porque el correo puede faltar (P25: si el inicio de sesión es por correo, pasa a `NOT NULL` y único total).
- Índices: los de las restricciones únicas sirven el inicio de sesión y la búsqueda por correo.
- `ON DELETE`: todas las FK que apuntan a `users_user` en el esquema son `RESTRICT`. Un usuario con historial no puede borrarse.

## `auth_group` (Django) — rol
| Columna | Tipo | Nulo | Notas |
|---|---|---|---|
| `id` | `integer` identity | NO | PK |
| `name` | `varchar(150)` | NO | `UNIQUE`. Nombre del rol |

## `auth_permission` (Django) — permiso
| Columna | Tipo | Nulo | Notas |
|---|---|---|---|
| `id` | `integer` identity | NO | PK |
| `name` | `varchar(255)` | NO | Descripción |
| `content_type_id` | `integer` | NO | FK `django_content_type` |
| `codename` | `varchar(100)` | NO | `UNIQUE (content_type_id, codename)` |

## `users_user_groups` — usuario ↔ rol (N:M)
| Columna | Tipo | Nulo | Notas |
|---|---|---|---|
| `id` | `bigint` identity | NO | PK |
| `user_id` | `bigint` | NO | FK `users_user` `CASCADE` (fila de unión; el usuario nunca se borra en la práctica) |
| `group_id` | `integer` | NO | FK `auth_group` `CASCADE` |

- `UNIQUE (user_id, group_id)` (Django). **SUPUESTO P24**: si cada usuario tiene un solo rol, se añade `UNIQUE (user_id)`.
- Los cambios de esta tabla se auditan (alta y baja de roles es operación crítica, P26).

## `auth_group_permissions` (Django) — rol ↔ permiso (N:M)
`id`, `group_id` (FK `auth_group` `CASCADE`), `permission_id` (FK `auth_permission` `CASCADE`), `UNIQUE (group_id, permission_id)`.

## `users_user_user_permissions` (Django) — permisos directos
La crea Django para el modelo de usuario propio. **Propuesta**: no usarla (los permisos se dan solo por rol, para que la matriz de la sección 11 sea auditable) y vigilar en una prueba que esté vacía. Se cuenta porque existe físicamente.

## Tablas de Django que no se cuentan
`django_content_type`, `django_migrations`, `django_admin_log` y las de sesión: infraestructura del framework, sin decisiones de este diseño.
