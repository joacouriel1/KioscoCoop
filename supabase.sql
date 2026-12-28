-- ============================================================
-- COOPERATIVA ESCOLAR - KIOSCO SALUDABLE
-- Script SQL para Supabase (Editor SQL) - CON AUTH Y ROLES
-- Etapa 6 del informe de la precooperativa
-- ============================================================
-- QUÉ HACE:
--   1. Crea las tablas del sistema.
--   2. Crea perfiles vinculados a auth.users con roles según el reglamento.
--   3. Crea funciones de seguridad (mi_rol, es_staff, asignar_rol).
--   4. Crea funciones atómicas para confirmar y cancelar pedidos.
--   5. Aplica políticas RLS RESTRICTIVAS por rol.
--   6. Carga datos de prueba (productos, asociados, pedidos, caja, actas, novedades).
--
-- INSTRUCCIONES:
--   A) Pegá este script en Supabase > SQL Editor > New query y ejecutalo (Run).
--   B) Después creá usuarios en Authentication > Users > Add user
--      (o registralos desde la propia app con "Crear cuenta").
--   C) Al registrarse, el trigger crea automáticamente su perfil (rol 'asociado')
--      y su ficha en asociados con el nombre y curso que ingresó.
--   D) Para darle un rol del Consejo/Comisión a un usuario, al final del script
--      hay un bloque comentado con el UPDATE, o usá la pantalla "Usuarios y roles"
--      ingresando como Consejo.
-- ============================================================

-- Limpieza (por si se ejecuta más de una vez)
-- Primero se borra el trigger de auth.users, luego las tablas (eso elimina sus triggers),
-- y recién después las funciones. Así funciona aunque las tablas todavía no existan.
drop trigger if exists trg_auth_nuevo_usuario on auth.users;
drop table if exists public.perfiles cascade;
drop table if exists public.pedido_items cascade;
drop table if exists public.pedidos cascade;
drop table if exists public.movimientos cascade;
drop table if exists public.novedades cascade;
drop table if exists public.actas cascade;
drop table if exists public.productos cascade;
drop table if exists public.asociados cascade;
drop function if exists public.handle_nuevo_usuario();
drop function if exists public.generar_codigo_pedido();
drop function if exists public.mi_rol();
drop function if exists public.mi_asociado_id();
drop function if exists public.es_staff();
drop function if exists public.asignar_rol(uuid, text, uuid);
drop function if exists public.confirmar_pedido(uuid, text, text, jsonb);
drop function if exists public.cancelar_pedido(uuid);

-- =========================
-- 1. TABLAS DE DATOS
-- =========================

create table public.asociados (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  curso text not null,
  fecha_alta date not null default current_date,
  estado text not null default 'activo' check (estado in ('activo','inactivo')),
  created_at timestamptz not null default now()
);

create table public.productos (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  categoria text not null check (categoria in ('Frutas','Sándwiches','Bebidas','Snacks')),
  precio numeric(10,2) not null check (precio >= 0),
  stock integer not null default 0 check (stock >= 0),
  stock_minimo integer not null default 0 check (stock_minimo >= 0),
  emoji text not null default '📦',
  descripcion text not null default '',
  activo boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.pedidos (
  id uuid primary key default gen_random_uuid(),
  codigo text not null unique,
  asociado_id uuid not null references public.asociados(id) on delete restrict,
  fecha timestamptz not null default now(),
  recreo text not null check (recreo in ('Primer recreo','Segundo recreo')),
  estado text not null default 'pendiente' check (estado in ('pendiente','preparacion','listo','entregado','cancelado')),
  total numeric(10,2) not null default 0 check (total >= 0),
  nota text not null default ''
);

create table public.pedido_items (
  id uuid primary key default gen_random_uuid(),
  pedido_id uuid not null references public.pedidos(id) on delete cascade,
  producto_id uuid not null references public.productos(id) on delete restrict,
  cantidad integer not null check (cantidad > 0),
  precio_unitario numeric(10,2) not null check (precio_unitario >= 0)
);

create table public.movimientos (
  id uuid primary key default gen_random_uuid(),
  fecha date not null default current_date,
  tipo text not null check (tipo in ('ingreso','gasto')),
  concepto text not null,
  monto numeric(10,2) not null check (monto > 0),
  responsable text not null default '',
  created_at timestamptz not null default now()
);

create table public.novedades (
  id uuid primary key default gen_random_uuid(),
  fecha date not null default current_date,
  titulo text not null,
  texto text not null,
  autor text not null default '',
  created_at timestamptz not null default now()
);

create table public.actas (
  id uuid primary key default gen_random_uuid(),
  fecha date not null default current_date,
  tipo text not null default 'Asamblea' check (tipo in ('Asamblea','Consejo','Comisión')),
  tema text not null,
  asistentes text not null default '',
  created_at timestamptz not null default now()
);

-- =========================
-- 2. PERFILES Y ROLES (AUTH)
-- Roles según reglamento (Etapa 2 y 3):
--   asociado | consejo | administracion | tesoreria
--   comunicacion | tecnica | sindicatura | docente
-- =========================

create table public.perfiles (
  id uuid primary key references auth.users(id) on delete cascade,
  rol text not null default 'asociado' check (rol in (
    'asociado','consejo','administracion','tesoreria',
    'comunicacion','tecnica','sindicatura','docente'
  )),
  asociado_id uuid references public.asociados(id) on delete set null,
  nombre text not null default '',
  email text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Trigger: al registrarse un usuario nuevo, se crean su ficha de asociado y su perfil
create or replace function public.handle_nuevo_usuario()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_nombre text;
  v_curso text;
  v_asociado_id uuid;
begin
  v_nombre := coalesce(nullif(new.raw_user_meta_data->>'nombre', ''), split_part(new.email, '@', 1));
  v_curso  := coalesce(nullif(new.raw_user_meta_data->>'curso', ''), 'Sin curso');

  insert into public.asociados (nombre, curso, estado)
  values (v_nombre, v_curso, 'activo')
  returning id into v_asociado_id;

  insert into public.perfiles (id, rol, asociado_id, nombre, email)
  values (new.id, 'asociado', v_asociado_id, v_nombre, new.email)
  on conflict (id) do nothing;

  return new;
end;
$$;

create trigger trg_auth_nuevo_usuario
after insert on auth.users
for each row
execute function public.handle_nuevo_usuario();

-- Helpers de rol (security definer para evitar recursión con RLS)
create or replace function public.mi_rol()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select rol from public.perfiles where id = auth.uid();
$$;

create or replace function public.mi_asociado_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select asociado_id from public.perfiles where id = auth.uid();
$$;

create or replace function public.es_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.mi_rol() <> 'asociado', false);
$$;

-- Asignar rol: solo el Consejo puede hacerlo
create or replace function public.asignar_rol(
  p_usuario_id uuid,
  p_rol text,
  p_asociado_id uuid default null
)
returns public.perfiles
language plpgsql
security definer
set search_path = public
as $$
declare
  v_res public.perfiles;
begin
  if public.mi_rol() is distinct from 'consejo' then
    raise exception 'Solo el Consejo de Administración puede asignar roles.';
  end if;

  if p_rol not in ('asociado','consejo','administracion','tesoreria',
                   'comunicacion','tecnica','sindicatura','docente') then
    raise exception 'Rol inválido.';
  end if;

  update public.perfiles
     set rol = p_rol,
         asociado_id = coalesce(p_asociado_id, asociado_id),
         updated_at = now()
   where id = p_usuario_id
  returning * into v_res;

  if not found then
    raise exception 'Perfil no encontrado.';
  end if;

  return v_res;
end;
$$;

-- =========================
-- 3. CÓDIGO AUTOMÁTICO Y FUNCIONES DE PEDIDO
-- =========================

create or replace function public.generar_codigo_pedido()
returns trigger
language plpgsql
as $$
declare
  siguiente integer;
begin
  if new.codigo is null or new.codigo = '' then
    select coalesce(max(cast(substring(codigo from 3) as integer)), 0) + 1
      into siguiente
      from public.pedidos
     where codigo ~ '^A-[0-9]+$';
    new.codigo := 'A-' || lpad(siguiente::text, 3, '0');
  end if;
  return new;
end;
$$;

create trigger trg_pedidos_codigo
before insert on public.pedidos
for each row
execute function public.generar_codigo_pedido();

-- Confirmar pedido: valida el rol del usuario, crea pedido + ítems y descuenta stock
-- p_asociado_id se ignora para asociados (usan su propio perfil) y es obligatorio para staff
create or replace function public.confirmar_pedido(
  p_asociado_id uuid,
  p_recreo text,
  p_nota text,
  p_items jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rol text := public.mi_rol();
  v_uid uuid := auth.uid();
  v_asociado_id uuid;
  v_pedido_id uuid;
  v_codigo text;
  v_total numeric(10,2) := 0;
  v_item jsonb;
  v_prod record;
  v_cantidad integer;
begin
  if v_uid is null or v_rol is null then
    raise exception 'Tenés que iniciar sesión.';
  end if;

  if p_items is null or jsonb_array_length(p_items) = 0 then
    raise exception 'El carrito está vacío.';
  end if;

  if p_recreo not in ('Primer recreo','Segundo recreo') then
    raise exception 'Recreo inválido.';
  end if;

  if v_rol = 'asociado' then
    v_asociado_id := public.mi_asociado_id();
    if v_asociado_id is null then
      raise exception 'Tu cuenta no está vinculada a un asociado.';
    end if;
    if p_asociado_id is not null and p_asociado_id <> v_asociado_id then
      raise exception 'No podés hacer pedidos en nombre de otra persona.';
    end if;
  else
    v_asociado_id := coalesce(p_asociado_id, public.mi_asociado_id());
    if v_asociado_id is null then
      raise exception 'Indicá el asociado para el pedido.';
    end if;
  end if;

  insert into public.pedidos (asociado_id, recreo, estado, nota, total, codigo)
  values (v_asociado_id, p_recreo, 'pendiente', coalesce(p_nota,''), 0, '')
  returning id, codigo into v_pedido_id, v_codigo;

  for v_item in select * from jsonb_array_elements(p_items)
  loop
    v_cantidad := (v_item->>'cantidad')::integer;
    if v_cantidad is null or v_cantidad <= 0 then
      raise exception 'Cantidad inválida.';
    end if;

    select id, nombre, precio, stock
      into v_prod
      from public.productos
     where id = (v_item->>'producto_id')::uuid
     for update;

    if not found then
      raise exception 'Producto no encontrado.';
    end if;

    if v_prod.stock < v_cantidad then
      raise exception 'Stock insuficiente para % (disponible: %).', v_prod.nombre, v_prod.stock;
    end if;

    v_total := v_total + v_prod.precio * v_cantidad;

    insert into public.pedido_items (pedido_id, producto_id, cantidad, precio_unitario)
    values (v_pedido_id, v_prod.id, v_cantidad, v_prod.precio);

    update public.productos
       set stock = stock - v_cantidad
     where id = v_prod.id;
  end loop;

  update public.pedidos set total = v_total where id = v_pedido_id;

  return jsonb_build_object('pedido_id', v_pedido_id, 'codigo', v_codigo, 'total', v_total);
end;
$$;

-- Cancelar pedido pendiente y devolver stock (solo el dueño o Consejo/Administración)
create or replace function public.cancelar_pedido(p_pedido_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_rol text := public.mi_rol();
  v_pedido public.pedidos;
  v_item record;
begin
  select * into v_pedido from public.pedidos where id = p_pedido_id for update;
  if not found then
    raise exception 'Pedido no encontrado.';
  end if;

  if v_pedido.estado <> 'pendiente' then
    raise exception 'Solo se puede cancelar un pedido pendiente.';
  end if;

  if v_rol = 'asociado' and v_pedido.asociado_id <> public.mi_asociado_id() then
    raise exception 'No podés cancelar el pedido de otra persona.';
  end if;

  if v_rol not in ('asociado','consejo','administracion') then
    raise exception 'No tenés permiso para cancelar pedidos.';
  end if;

  for v_item in select * from public.pedido_items where pedido_id = p_pedido_id
  loop
    update public.productos
       set stock = stock + v_item.cantidad
     where id = v_item.producto_id;
  end loop;

  update public.pedidos set estado = 'cancelado' where id = p_pedido_id;
end;
$$;
-- =========================
-- 4. RLS (ROW LEVEL SECURITY) POR ROL
-- =========================

alter table public.perfiles     enable row level security;
alter table public.asociados    enable row level security;
alter table public.productos    enable row level security;
alter table public.pedidos      enable row level security;
alter table public.pedido_items enable row level security;
alter table public.movimientos  enable row level security;
alter table public.novedades    enable row level security;
alter table public.actas        enable row level security;

-- PERFILES: cada uno ve el suyo; consejo/docente/sindicatura ven todos
create policy "perfiles_select" on public.perfiles for select to authenticated
  using (id = auth.uid() or public.mi_rol() in ('consejo','docente','sindicatura'));
-- Los cambios de rol se hacen SOLO mediante la función asignar_rol()

-- ASOCIADOS: lectura para todos los autenticados; escritura solo Consejo
create policy "asociados_select" on public.asociados for select to authenticated using (true);
create policy "asociados_insert" on public.asociados for insert to authenticated
  with check (public.mi_rol() = 'consejo');
create policy "asociados_update" on public.asociados for update to authenticated
  using (public.mi_rol() = 'consejo') with check (public.mi_rol() = 'consejo');
create policy "asociados_delete" on public.asociados for delete to authenticated
  using (public.mi_rol() = 'consejo');

-- PRODUCTOS: lectura para todos; ABM para Consejo y Administración
create policy "productos_select" on public.productos for select to authenticated using (true);
create policy "productos_insert" on public.productos for insert to authenticated
  with check (public.mi_rol() in ('consejo','administracion'));
create policy "productos_update" on public.productos for update to authenticated
  using (public.mi_rol() in ('consejo','administracion'))
  with check (public.mi_rol() in ('consejo','administracion'));
create policy "productos_delete" on public.productos for delete to authenticated
  using (public.mi_rol() in ('consejo','administracion'));

-- PEDIDOS: el asociado ve solo los suyos; el resto del equipo ve todos
-- La creación se hace únicamente por RPC confirmar_pedido(); la cancelación por RPC cancelar_pedido()
create policy "pedidos_select" on public.pedidos for select to authenticated
  using (asociado_id = public.mi_asociado_id() or public.es_staff());
create policy "pedidos_update" on public.pedidos for update to authenticated
  using (public.mi_rol() in ('consejo','administracion'))
  with check (public.mi_rol() in ('consejo','administracion'));

-- PEDIDO_ITEMS: visibles si el pedido padre es visible
create policy "pedido_items_select" on public.pedido_items for select to authenticated
  using (exists (select 1 from public.pedidos p where p.id = pedido_id
                 and (p.asociado_id = public.mi_asociado_id() or public.es_staff())));

-- MOVIMIENTOS (libro diario): todos los asociados consultan; escriben Tesorería y Consejo
create policy "movimientos_select" on public.movimientos for select to authenticated using (true);
create policy "movimientos_insert" on public.movimientos for insert to authenticated
  with check (public.mi_rol() in ('tesoreria','consejo'));
create policy "movimientos_update" on public.movimientos for update to authenticated
  using (public.mi_rol() in ('tesoreria','consejo'))
  with check (public.mi_rol() in ('tesoreria','consejo'));
create policy "movimientos_delete" on public.movimientos for delete to authenticated
  using (public.mi_rol() in ('tesoreria','consejo'));

-- NOVEDADES: lectura para todos; Comunicación y Consejo publican
create policy "novedades_select" on public.novedades for select to authenticated using (true);
create policy "novedades_insert" on public.novedades for insert to authenticated
  with check (public.mi_rol() in ('comunicacion','consejo'));
create policy "novedades_update" on public.novedades for update to authenticated
  using (public.mi_rol() in ('comunicacion','consejo'))
  with check (public.mi_rol() in ('comunicacion','consejo'));
create policy "novedades_delete" on public.novedades for delete to authenticated
  using (public.mi_rol() in ('comunicacion','consejo'));

-- ACTAS: lectura para todos; escribe Secretaría (Consejo)
create policy "actas_select" on public.actas for select to authenticated using (true);
create policy "actas_insert" on public.actas for insert to authenticated
  with check (public.mi_rol() = 'consejo');
create policy "actas_update" on public.actas for update to authenticated
  using (public.mi_rol() = 'consejo') with check (public.mi_rol() = 'consejo');
create policy "actas_delete" on public.actas for delete to authenticated
  using (public.mi_rol() = 'consejo');

-- =========================
-- 5. PERMISOS (GRANTS)
-- =========================
-- La clave publishable (anon) NO tiene acceso directo; todo pasa por Auth.
revoke all on schema public from anon;
revoke all on all tables in schema public from anon;
revoke all on all functions in schema public from anon;

grant usage on schema public to authenticated;
grant select, insert, update, delete on
  public.asociados, public.productos, public.pedidos, public.pedido_items,
  public.movimientos, public.novedades, public.actas
  to authenticated;
grant select on public.perfiles to authenticated;
grant execute on function public.mi_rol() to authenticated;
grant execute on function public.mi_asociado_id() to authenticated;
grant execute on function public.es_staff() to authenticated;
grant execute on function public.asignar_rol(uuid, text, uuid) to authenticated;
grant execute on function public.confirmar_pedido(uuid, text, text, jsonb) to authenticated;
grant execute on function public.cancelar_pedido(uuid) to authenticated;

-- =========================
-- 6. DATOS DE PRUEBA (simulados)
-- =========================

insert into public.asociados (id, nombre, curso, fecha_alta, estado) values
  ('11111111-1111-1111-1111-111111111111', 'Joaquín Alodi', '7°2da', '2026-03-02', 'activo'),
  ('22222222-2222-2222-2222-222222222222', 'Lucía Benítez', '6°1ra', '2026-03-02', 'activo'),
  ('33333333-3333-3333-3333-333333333333', 'Mateo Ríos', '5°2da', '2026-03-03', 'activo'),
  ('44444444-4444-4444-4444-444444444444', 'Sofía Herrera', '7°1ra', '2026-03-04', 'activo'),
  ('55555555-5555-5555-5555-555555555555', 'Valentina Díaz', '4°3ra', '2026-03-05', 'activo'),
  ('66666666-6666-6666-6666-666666666666', 'Bruno Castillo', '6°2da', '2026-03-05', 'activo');

insert into public.productos (id, nombre, categoria, precio, stock, stock_minimo, emoji, descripcion) values
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Manzana', 'Frutas', 500, 18, 6, '🍎', 'Fruta fresca de estación.'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'Banana', 'Frutas', 450, 15, 6, '🍌', 'Ideal para el recreo.'),
  ('cccccccc-cccc-cccc-cccc-cccccccccccc', 'Ensalada de frutas', 'Frutas', 1200, 8, 4, '🥗', 'Vaso individual con frutas de estación.'),
  ('dddddddd-dddd-dddd-dddd-dddddddddddd', 'Sándwich de pollo', 'Sándwiches', 1800, 12, 5, '🥪', 'Pan integral, pollo y verduras.'),
  ('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'Sándwich de jamón y queso', 'Sándwiches', 1600, 10, 5, '🥪', 'Pan integral con jamón y queso.'),
  ('ffffffff-ffff-ffff-ffff-ffffffffffff', 'Jugo natural de naranja', 'Bebidas', 900, 14, 6, '🧃', 'Exprimido, sin azúcar agregada.'),
  ('11111111-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Agua mineral', 'Bebidas', 700, 20, 8, '💧', 'Botella 500 ml.'),
  ('22222222-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Yogur con granola', 'Snacks', 1100, 7, 4, '🥣', 'Yogur natural con granola casera.'),
  ('33333333-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Barrita de cereal casera', 'Snacks', 800, 3, 5, '🍫', 'Avena, miel y semillas.');

insert into public.pedidos (id, codigo, asociado_id, fecha, recreo, estado, total, nota) values
  ('10000000-0000-0000-0000-000000000001', 'A-001', '11111111-1111-1111-1111-111111111111', '2026-05-20 09:10:00-03', 'Primer recreo', 'entregado', 2300, ''),
  ('10000000-0000-0000-0000-000000000002', 'A-002', '22222222-2222-2222-2222-222222222222', '2026-05-20 09:15:00-03', 'Primer recreo', 'listo', 2100, 'Sin mayonesa'),
  ('10000000-0000-0000-0000-000000000003', 'A-003', '33333333-3333-3333-3333-333333333333', '2026-05-20 09:22:00-03', 'Primer recreo', 'preparacion', 1800, ''),
  ('10000000-0000-0000-0000-000000000004', 'A-004', '44444444-4444-4444-4444-444444444444', '2026-05-20 09:30:00-03', 'Primer recreo', 'pendiente', 1200, ''),
  ('10000000-0000-0000-0000-000000000005', 'A-005', '55555555-5555-5555-5555-555555555555', '2026-05-20 09:40:00-03', 'Segundo recreo', 'pendiente', 2000, ''),
  ('10000000-0000-0000-0000-000000000006', 'A-006', '66666666-6666-6666-6666-666666666666', '2026-05-20 09:45:00-03', 'Segundo recreo', 'cancelado', 800, '');

insert into public.pedido_items (pedido_id, producto_id, cantidad, precio_unitario) values
  ('10000000-0000-0000-0000-000000000001', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 1, 1800),
  ('10000000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 1, 500),
  ('10000000-0000-0000-0000-000000000002', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 1, 1600),
  ('10000000-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 1, 500),
  ('10000000-0000-0000-0000-000000000003', 'ffffffff-ffff-ffff-ffff-ffffffffffff', 2, 900),
  ('10000000-0000-0000-0000-000000000004', 'cccccccc-cccc-cccc-cccc-cccccccccccc', 1, 1200),
  ('10000000-0000-0000-0000-000000000005', '22222222-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 1, 1100),
  ('10000000-0000-0000-0000-000000000005', 'ffffffff-ffff-ffff-ffff-ffffffffffff', 1, 900),
  ('10000000-0000-0000-0000-000000000006', '33333333-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 1, 800);

insert into public.movimientos (fecha, tipo, concepto, monto, responsable) values
  ('2026-03-10', 'ingreso', 'Ventas primer recreo', 18500, 'Tesorería'),
  ('2026-03-10', 'gasto',   'Compra de frutas y verduras', 7200, 'Comisión de Administración'),
  ('2026-03-24', 'ingreso', 'Ventas de la semana', 24300, 'Tesorería'),
  ('2026-03-24', 'gasto',   'Compra de pan integral y fiambres', 9800, 'Comisión de Administración'),
  ('2026-04-14', 'ingreso', 'Ventas quincena abril', 31200, 'Tesorería'),
  ('2026-04-14', 'gasto',   'Compra de insumos y envases', 11500, 'Comisión de Administración'),
  ('2026-05-12', 'ingreso', 'Ventas quincena mayo', 35600, 'Tesorería'),
  ('2026-05-12', 'gasto',   'Reposición de bebidas y frutas', 12800, 'Comisión de Administración');

insert into public.novedades (fecha, titulo, texto, autor) values
  ('2026-05-20', 'Menú saludable del día', 'Hoy hay sándwich de pollo, ensalada de frutas y jugo natural de naranja. ¡Pedí anticipado y retiralo sin fila!', 'Comisión de Comunicación'),
  ('2026-05-18', 'Promo de la semana', 'Combo recreo: sándwich + bebida a precio especial. Consultá en el catálogo.', 'Comisión de Comunicación'),
  ('2026-05-15', 'Asamblea de cierre de mes', 'El viernes se revisan los resultados del mes y se acuerdan compras de la próxima semana.', 'Secretaría');

insert into public.actas (fecha, tipo, tema, asistentes) values
  ('2026-03-03', 'Asamblea', 'Constitución de la precooperativa. Se aprobó el reglamento y se eligieron los roles del Consejo.', 'Joaquín Alodi, Lucía Benítez, Mateo Ríos, Sofía Herrera, Valentina Díaz, Bruno Castillo, Docente guía'),
  ('2026-04-10', 'Consejo', 'Revisión de precios y stock. Se acordó sumar yogur con granola y ajustar la compra semanal de frutas.', 'Consejo de Administración, Comisión de Administración'),
  ('2026-05-15', 'Asamblea', 'Seguimiento de indicadores. Se revisó el margen del trimestre y la satisfacción. Se acordó mejorar la planificación de tareas.', 'Asociados presentes y Docente guía');

-- =========================
-- 7. PROMOVER AL PRIMER CONSEJO (OPCIONAL)
-- =========================
-- Después de registrar tu usuario desde la app (o crearlo en Authentication > Users),
-- ejecutá este UPDATE reemplazando el email para convertirlo en Consejo de Administración:
--
-- update public.perfiles
--    set rol = 'consejo'
--  where id in (select id from auth.users where email = 'TU_EMAIL@ejemplo.com');
--
-- Desde ese usuario ya vas a poder cambiar los roles del resto en la pantalla
-- "Usuarios y roles" del sistema.

-- Verificación rápida
select 'asociados' as tabla, count(*) as filas from public.asociados
union all select 'productos', count(*) from public.productos
union all select 'pedidos', count(*) from public.pedidos
union all select 'pedido_items', count(*) from public.pedido_items
union all select 'movimientos', count(*) from public.movimientos
union all select 'novedades', count(*) from public.novedades
union all select 'actas', count(*) from public.actas
union all select 'perfiles', count(*) from public.perfiles;
