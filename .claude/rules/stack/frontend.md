---
# Regla de stack del frontend. Debe coincidir con factory.config.json → paths.frontend.
paths:
  - "src/frontend/**"
  - ".worktrees/*/src/frontend/**"
---

# Reglas de stack — Frontend (React 19 · TypeScript 6.0 · Vite 8 · Tailwind CSS 4 · Node.js 26 LTS)

> Especializa las reglas generales (`coding-standards.md`, `testing-policy.md`, `security-policy.md`, `documentation-policy.md`); no las contradice. Si hay conflicto, gana la general salvo un ADR aprobado.
> Origen: ADR-001 (la cabecera CSRF la ajusta ADR-002). Dueño: software-architect. Cambios: solo con tu aprobación.

## 1. Estándares de programación
- TypeScript 6.0.x en modo `strict` (más `noUncheckedIndexedAccess`, `noImplicitOverride`, `exactOptionalPropertyTypes`). Prohibido `any` explícito (usa `unknown` y estrecha) y `@ts-ignore` (usa `@ts-expect-error` con motivo y `ISSUE-NNN`). TypeScript 7 (compilador nativo) se adopta con un ADR cuando `typescript-eslint` lo soporte.
- React 19 con componentes funcionales y hooks. Vite 8 como servidor de desarrollo y empaquetador; Tailwind CSS 4 con `@tailwindcss/vite`. Node.js 26 LTS solo para construir y probar (en producción se sirven archivos estáticos con nginx).
- Dependencias con `npm` y `package-lock.json` versionado; instalación con `npm ci`. Una dependencia de producción nueva requiere aprobación del usuario.
- **El backend es la fuente de verdad** (especificación §17.6 y §17.7): el frontend no reimplementa reglas de negocio (elegibilidad de asignación, vencimientos, desgaste, umbrales de alerta). Muestra lo que devuelve la API. La validación de formularios en el cliente es solo de forma (obligatorio, formato, longitud, rango simple) para dar respuesta inmediata; los errores de negocio llegan del backend y se muestran en el campo o en el formulario.
- **Permisos**: ocultar o deshabilitar una opción según los permisos de `/me` es solo usabilidad; nunca sustituye la verificación del backend.
- Tipos de la API generados desde el contrato: `openapi-typescript` produce `src/types/api.gen.ts` a partir de `docs/api/openapi.yaml` (script `npm run gen:api`). El archivo generado no se edita a mano ni se duplican sus tipos.
- Estado: estado de servidor con TanStack Query (caché, reintentos, invalidación); estado local con `useState`/`useReducer`; sesión y usuario actual en un contexto. Sin librería de estado global.
- HTTP: un único cliente en `src/services/http.ts` sobre `fetch`, con `credentials: "same-origin"`, envío de la cabecera `X-CSRF-Token` en métodos que escriben (el token lo entrega el backend como fije el contrato y se guarda solo en memoria, nunca en `localStorage` ni `sessionStorage`; `backend.md` §3), y conversión de la respuesta de error del contrato en un `ApiError` tipado (`code`, `message`, `fields`). Ningún componente llama a `fetch` directamente.
- Seguridad: sin `dangerouslySetInnerHTML` (si fuese imprescindible, requiere revisión de security-engineer); sin tokens ni datos personales en `localStorage`/`sessionStorage` (la sesión va en cookie `HttpOnly`); URLs construidas con `URL`/`URLSearchParams`, nunca concatenando datos del usuario. La SPA cumple la CSP de producción de `infra.md` §3 (sin `'unsafe-inline'` ni `'unsafe-eval'`): sin `<script>` ni `<style>` en línea en `index.html`, sin `eval` ni `new Function`, fuentes e iconos servidos desde el propio origen; las vistas previas de fotos usan `URL.createObjectURL` (`blob:`).
- Formularios con `react-hook-form`; tablas con filtros, búsqueda y paginación del lado del servidor mediante un componente compartido `DataTable`.
- Fechas y moneda: formateo con `Intl` en `src/utils/format.ts`, locale `es-EC`, zona `America/Guayaquil`, moneda USD. La API intercambia fechas ISO 8601.
- **Uso en navegador, en línea, dentro de la red de la empresa** (DU-9): sin versión para celular ni modo sin conexión. Interfaz responsive para escritorio y, si P58 incluye tableta, para tableta en los flujos de planta (inspección, entrega, devolución): objetivos táctiles de al menos 44 × 44 px y formularios de una columna. La foto se captura con la cámara del equipo o se adjunta como archivo según P58.
- **Nada se da por guardado sin confirmación del servidor**: ningún dato de negocio se persiste en el navegador (ni `localStorage`, `sessionStorage`, IndexedDB ni caché de un service worker); si una escritura falla por red, el formulario conserva lo escrito en memoria, lo indica y permite reintentar con el mismo UUID de cliente donde el contrato lo prevé (inspecciones y fotos). Un service worker, si algún día se propone, solo podría guardar recursos estáticos y requiere ADR.
- Accesibilidad WCAG 2.2 AA: HTML semántico, etiquetas en todos los controles, foco visible, contraste suficiente, estado no transmitido solo por color (los indicadores de estado llevan texto o icono además del color).
- Textos de la interfaz en español; identificadores en inglés.

## 2. Estructura de directorios
```
src/frontend/
  package.json  package-lock.json  vite.config.ts  tsconfig*.json  eslint.config.js  index.html
  public/
  src/
    main.tsx
    app/              # arranque: router, proveedores (QueryClient, sesión), guardas de ruta
    layouts/          # AppLayout (menú lateral, cabecera, centro de notificaciones), AuthLayout
    modules/          # una carpeta por funcionalidad de negocio
      <module>/
        pages/        # pantallas enrutables del módulo
        components/   # componentes propios del módulo
        hooks/        # hooks de datos del módulo (TanStack Query)
        api.ts        # llamadas a la API del módulo, tipadas con api.gen.ts
        index.ts      # API pública del módulo (rutas y lo que otros módulos pueden usar)
    components/       # componentes compartidos de interfaz (Button, DataTable, FormField, StatusBadge…)
    hooks/            # hooks compartidos
    services/         # cliente HTTP, sesión, manejo de errores de API
    types/            # api.gen.ts (generado) y tipos compartidos
    utils/            # utilidades puras (formato de fechas, moneda, números)
    styles/           # entrada de Tailwind
```
- Módulos: `auth`, `dashboard`, `vehicles` (incluye el enganche), `documents`, `drivers`, `maintenance`, `tires`, `inspections`, `incidents` (si P21 lo confirma), `assignments`, `alerts` (centro de notificaciones), `reports`, `users`, `audit`, `catalogs` (pantalla que agrupa los catálogos de cada módulo del backend). Se crean cuando su fase llega, no antes.
- Coincide con `factory.config.json → paths.frontend` (`src/frontend/*`).
- Diferencia con la especificación §15: no hay `src/pages` de primer nivel; las páginas viven en `modules/<module>/pages` para que cada funcionalidad quede junta (justificación en `docs/ARCHITECTURE.md` §Estructura de carpetas). Se añade `src/app` para el arranque y `src/styles`.
- Las pruebas unitarias van junto al código (`*.test.ts(x)`); ver `testing.md`.

## 3. Patrones arquitectónicos
- Obligatorios según `docs/ARCHITECTURE.md` §Patrones obligatorios. En este stack:
- **Módulos por funcionalidad** con frontera explícita: un módulo importa de otro solo a través de su `index.ts`; los componentes compartidos no importan de `modules/`. Se hace cumplir con `no-restricted-imports` en ESLint.
- **Contenedor / presentación**: las páginas obtienen datos con hooks del módulo; los componentes de presentación reciben props y no llaman a la API.
- **Capa de acceso a datos única**: `services/http.ts` → `modules/<module>/api.ts` → hooks de TanStack Query. Las claves de consulta se definen por módulo en un solo lugar.
- **Guardas de ruta** por autenticación y permiso (usabilidad); la sesión expirada (401) redirige al inicio de sesión desde el cliente HTTP.
- **Errores**: un `ErrorBoundary` por diseño de página y mensajes accionables; nunca se muestran trazas ni detalles internos.
- **Componentes compartidos sin lógica de negocio**: `StatusBadge` traduce estados que el backend define; no decide estados.
- Enrutado con React Router en modo SPA (sin renderizado en servidor).

## 4. Frameworks de testing
- Unitarias y de componentes: Vitest 5 + Testing Library (`@testing-library/react`, `@testing-library/user-event`, `@testing-library/jest-dom`) + entorno `jsdom` + MSW para simular la API según el contrato → comando `test_unit` (`npm run test:unit` = `vitest run`).
- Integración de extremo a extremo (navegador real contra la pila Docker): Playwright, en la Fase 8 y con su propio ADR; hasta entonces el frontend no aporta pruebas a `test_integration`.
- Ubicación y nomenclatura: junto al archivo probado, `<Nombre>.test.tsx` / `<nombre>.test.ts`. Se prueba comportamiento visible (lo que ve y hace el usuario), no detalles internos.
- Detalle común: `testing.md`.

## 5. Convenciones de nomenclatura
| Elemento | Convención | Ejemplo |
|---|---|---|
| Archivos | componentes `PascalCase.tsx`; resto `camelCase.ts`; carpetas de módulo `kebab-case` | `VehicleForm.tsx`, `useVehicles.ts`, `odometer-readings/` |
| Clases / tipos | `PascalCase`; sin prefijo `I` | `Vehicle`, `AlertPriority` |
| Funciones / variables | `camelCase`; hooks `useX`; manejadores `handleX`; booleanos `is/has/can` | `useVehicleList`, `handleSubmit`, `canAuthorize` |
| Constantes | `UPPER_SNAKE_CASE` | `DEFAULT_PAGE_SIZE` |
| Rutas | `kebab-case` en español o inglés según `docs/ux/` | `/vehicles/:id` |
| Tablas / columnas (BD) | no aplica (ver `database.md`) | — |

## 6. Herramientas de análisis estático
- Linter / formateador: ESLint (configuración plana) con `typescript-eslint` (reglas con tipos), `eslint-plugin-react-hooks`, `eslint-plugin-jsx-a11y` y `eslint-config-prettier`; Prettier con `prettier-plugin-tailwindcss`; comprobación de tipos con `tsc -b` → comando `lint` (`npm run lint` = `eslint . && prettier --check . && tsc -b`).
- Seguridad / dependencias: `npm audit --audit-level=high` → comando `security_scan`.
- `npm run build` = `tsc -b && vite build`; se ejecuta dentro de la construcción de la imagen de producción (comando `build`).
