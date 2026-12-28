# KioscoCoop

Sistema web para la gestión de la **Cooperativa Escolar - Kiosco saludable** (precooperativa escolar).  
Frontend en **Vue 3 + Vite** y backend en **Supabase** (PostgreSQL, Auth, RPC y RLS).

- Repositorio: https://github.com/joacouriel1/KioscoCoop
- URL esperada (GitHub Pages): **https://joacouriel1.github.io/KioscoCoop/**

## Funcionalidades (las existentes, preservadas)

- **Autenticación real** con Supabase Auth: registro e inicio de sesión por correo y contraseña.
- **Perfiles y roles** (tabla `perfiles` + RLS): `asociado`, `consejo`, `administracion`, `tesoreria`, `comunicacion`, `tecnica`, `sindicatura`, `docente`.
- **Pantalla "Usuarios y roles"** (solo Consejo): asignación de roles mediante RPC `asignar_rol`.
- **Catálogo** de productos con búsqueda, filtro por categoría y estado de stock.
- **Carrito y confirmación de pedido**: llama a la RPC `confirmar_pedido` (genera código `A-00X`, crea pedido+items y descuenta stock de forma atómica).
- **Mis pedidos**: historial del asociado y cancelación de pedidos pendientes mediante RPC `cancelar_pedido` (devuelve stock).
- **Pedidos del día** (Consejo/Administración): cambio de estado `pendiente → en preparación → listo → entregado`.
- **Productos y stock** (Consejo/Administración): alta, edición, eliminación y alerta de stock bajo.
- **Libro diario y balance** (Tesorería/Consejo): ingresos/gastos, totales y margen de excedente.
- **Novedades / menú del día** (Comunicación/Consejo).
- **Asociados** y **Actas** (Consejo).
- **Tablero de KPI** con 4 indicadores y 3 gráficos (Chart.js).
- **Permisos por rol** en UI y en base de datos (RLS).

## Estructura del proyecto

```text
.
├── .github/workflows/deploy.yml   # Deploy automático a GitHub Pages
├── public/
│   └── 404.html                   # Fallback SPA para GitHub Pages
├── src/
│   ├── App.vue                    # UI + lógica (Vue 3, single-file)
│   ├── main.js                    # Entrada
│   ├── styles.css                 # Estilos
│   └── supabase.js                # Cliente Supabase (URL + publishable key)
├── .gitignore
├── index.html
├── package.json
├── package-lock.json
├── supabase.sql                   # Script completo de BD, Auth/RLS, RPC y datos de prueba
├── vite.config.js                 # base: '/KioscoCoop/' para GitHub Pages
└── README.md
```

> `node_modules/` y `dist/` se generan localmente y están ignorados por Git (no se suben).

## Requisitos

- Node.js 20+ (recomendado LTS). Probado con Node 26.15.1.
- npm.
- Un proyecto Supabase con el SQL de `supabase.sql` ejecutado.

## Instalación y ejecución local

```bash
npm ci
npm run dev
```

Abrí la URL que muestra Vite (normalmente `http://localhost:5173/KioscoCoop/`).

Build de producción y vista previa:

```bash
npm run build
npm run preview
```

> **PowerShell (Windows):** si `npm` falla por política de ejecución de scripts, usá `npm.cmd` (por ejemplo `npm.cmd ci`, `npm.cmd run build`) o habilitá scripts para tu usuario:
> ```powershell
> Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
> ```

## Configuración de Supabase

### 1. Ejecutar el SQL

1. Abrí tu proyecto en https://supabase.com/dashboard
2. **SQL Editor → New query**
3. Pegá todo el contenido de `supabase.sql` y ejecutá **Run**.
4. Verificá el resultado final (conteo de filas por tabla).

El script crea tablas, trigger de alta de perfil al registrarse, funciones/RPC (`confirmar_pedido`, `cancelar_pedido`, `asignar_rol`), políticas RLS por rol y datos de prueba.  
**No elimina datos de producción por sí mismo más allá de la limpieza controlada de objetos del propio esquema que define**; ejecutalo con criterio (en un proyecto nuevo es lo ideal).

### 2. Autenticación (URLs) — importante para GitHub Pages

En Supabase Dashboard: **Authentication → URL Configuration** configurá:

- **Site URL:** `https://joacouriel1.github.io/KioscoCoop/`
- **Redirect URLs** (agregar):
  - `https://joacouriel1.github.io/KioscoCoop/`
  - `https://joacouriel1.github.io/KioscoCoop/**`
  - `http://localhost:5173/KioscoCoop/` (para desarrollo local)
  - `http://localhost:4173/KioscoCoop/` (para `vite preview`)

Esto es necesario para que el flujo de confirmación de correo/redirect de Auth vuelva al sitio correcto.

> La app envía `emailRedirectTo` usando `import.meta.env.BASE_URL`, por lo que funciona tanto en local como en GitHub Pages.

### 3. Confirmación de correo (opcional para pruebas)

Si querés registrar usuarios sin confirmar email durante pruebas: **Authentication → Providers → Email** → desactivá *Confirm email*. Para uso real, dejalo activado.

### 4. Crear el primer usuario Consejo

1. Registrate desde la app (Crear cuenta).
2. En SQL Editor, promovelo a Consejo:

```sql
update public.perfiles
   set rol = 'consejo'
 where email = 'TU_EMAIL@ejemplo.com';
```

3. Volvé a iniciar sesión: verás el menú **Usuarios y roles**.

### 5. Claves

El frontend usa la **publishable (anon) key**, que es pública por diseño.  
**Nunca** pongas la clave `service_role` en el frontend ni en el repositorio. Las reglas de seguridad están en RLS/funciones SQL.

La conexión está en `src/supabase.js`:

```js
const supabaseUrl = 'https://sjtukagfoovhjkjeihyi.supabase.co'
const supabaseKey = 'sb_publishable_...'
```

Para cambiar de proyecto Supabase, actualizá esos dos valores (o movelos a variables de entorno `VITE_SUPABASE_URL` / `VITE_SUPABASE_ANON_KEY` si preferís no versionarlas).

## Despliegue en GitHub Pages

El workflow está en `.github/workflows/deploy.yml`.

### Qué hace

- Se ejecuta en `push` a `main` y manualmente (`workflow_dispatch`).
- Instala dependencias con `npm ci`.
- Compila con `npm run build`.
- Publica `dist/` con las acciones oficiales de GitHub Pages.

### Activarlo en GitHub

1. Subí el proyecto a la rama `main` del repo `joacouriel1/KioscoCoop`.
2. En GitHub: **Settings → Pages → Build and deployment → Source: GitHub Actions**.
3. Hacé un push a `main` (o ejecutá el workflow manualmente en **Actions**).
4. La página quedará disponible en: `https://joacouriel1.github.io/KioscoCoop/`.

## Notas técnicas

- La app es una SPA sin Vue Router (navegación por estado interno). Para GitHub Pages se agregó `public/404.html` como fallback y `base: '/KioscoCoop/'` en Vite.
- Los gráficos (Chart.js) se cargan dentro del bundle (advertencia de chunk > 500 kB en build; no afecta funcionamiento).
- Los datos de KPI de satisfacción/tareas y las series de gráficos del tablero son valores de demostración definidos en la UI (coherentes con el informe); los movimientos, pedidos, productos, asociados, actas y novedades sí se leen/escriben en Supabase.

## Scripts

- `npm run dev` — desarrollo
- `npm run build` — build de producción
- `npm run preview` — previsualizar `dist`
