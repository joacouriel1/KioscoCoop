# Sistema web - Cooperativa Escolar "Kiosco saludable"

Proyecto **Vite + Vue 3** conectado a **Supabase** con **autenticación real (Supabase Auth)** y **roles con RLS** (Etapa 6 del informe).

## Qué incluye

- **Login / Registro** con Supabase Auth (correo + contraseña).
- **Perfiles con roles** según el reglamento: `asociado`, `consejo`, `administracion`, `tesoreria`, `comunicacion`, `tecnica`, `sindicatura`, `docente`.
- **Pantalla "Usuarios y roles"** (solo Consejo) para asignar roles a las cuentas registradas.
- **RLS restrictiva** en PostgreSQL: cada rol ve/modifica solo lo que le corresponde.
- **Catálogo**, **carrito** y **confirmación de pedido** (función SQL atómica, genera código `A-00X` y descuenta stock).
- **Mis pedidos** con cancelación (devuelve stock mediante función SQL).
- **Pedidos del día** (Consejo/Administración): `pendiente → en preparación → listo → entregado`.
- **Productos y stock** (Consejo/Administración) con alerta de stock bajo.
- **Libro diario y balance** (Tesorería/Consejo; todos los asociados consultan).
- **Novedades** (Comunicación/Consejo), **Asociados** y **Actas** (Consejo).
- **Tablero de KPI** con 4 indicadores y 3 gráficos (Chart.js).

## 1) Base de datos (Supabase SQL Editor)

1. Abrí tu proyecto en https://supabase.com/dashboard
2. **SQL Editor** → **New query**
3. Pegá todo `supabase.sql` y hacé **Run**.
4. Al final verás la tabla de verificación con la cantidad de filas creadas.

Esto crea tablas, perfiles, trigger denuevos usuarios, funciones de pedido, políticas RLS y datos de prueba.

## 2) Crear cuentas y asignar roles

1. En la app, hacé clic en **Crear cuenta** y registrate con nombre, curso, correo y contraseña (mín. 6 caracteres).
   - El trigger crea automáticamente tu perfil (`asociado`) y tu ficha en `asociados`.
   - Si Supabase pide confirmación de correo, abrí el link del mail o desactivá *Confirm email* en **Authentication → Providers → Email** para pruebas rápidas.
2. Para convertir tu usuario en **Consejo** (primer administrador), ejecutá en el SQL Editor:

```sql
update public.perfiles
   set rol = 'consejo'
 where email = 'TU_EMAIL@ejemplo.com';
```

3. Ingresá con ese usuario. En el menú aparecerá **Usuarios y roles**, donde podés cambiar el rol al resto de las cuentas (por ejemplo, `administracion`, `tesoreria`, `comunicacion`, `sindicatura`, `docente`).

### Permisos por rol (resumen)

| Rol | Puede hacer |
|---|---|
| `asociado` | Ver catálogo, hacer y cancelar sus propios pedidos, consultar actas/novedades/libro |
| `consejo` | Todo: roles, asociados, actas, productos, caja, novedades, estados de pedidos |
| `administracion` | Productos y stock, preparar pedidos, ver todo |
| `tesoreria` | Libro diario, ver todo |
| `comunicacion` | Novedades, ver todo |
| `tecnica` | Consulta general (sin modificar datos) |
| `sindicatura` | Solo consulta y control |
| `docente` | Solo consulta y acompañamiento |

## 3) Ejecutar el proyecto

Node.js ya está instalado en esta máquina (v26.15.1 LTS).

```bash
npm install
npm run dev
```

Abrí `http://localhost:5173/`.

Para producción:

```bash
npm run build
npm run preview
```

> En PowerShell, si `npm` da error de política de ejecución, usá `npm.cmd` o ejecutá una vez:
> `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`

## Estructura

- `supabase.sql` — script completo de base de datos, roles, RLS y datos de prueba.
- `src/supabase.js` — cliente Supabase (URL + publishable key).
- `src/App.vue` — interfaz, Auth y lógica Vue 3.
- `src/main.js`, `src/styles.css`, `index.html`, `package.json`, `vite.config.js`.
