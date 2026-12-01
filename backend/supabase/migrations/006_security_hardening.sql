-- =============================================================================
-- DAN HEE 006: endurecimiento de seguridad
-- Ejecutar en Supabase SQL Editor DESPUÉS de 001-005. Es idempotente.
--
-- Problemas que corrige (ver backend/SECURITY_REVIEW.md):
--  1. categories no tenía RLS: cualquiera con la anon key podía editarla.
--  2. users era legible por todo el mundo (correo, teléfono, dirección).
--  3. Un usuario podía cambiarse el rol; un repostero podía auto-verificarse.
--  4. El precio del carrito lo decidía el cliente (fraude de precios).
--  5. Pedidos, citas y cotizaciones aceptaban estados y datos arbitrarios.
--  6. Reseñas sin límite, sin compra y con promedio calculado por el cliente.
--  7. Storage: cualquier repostero podía sobrescribir imágenes de otros.
--
-- Nota: los triggers "guard_*" dejan pasar las operaciones sin sesión de usuario
-- (auth.uid() es null), es decir, el SQL Editor y la service_role.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 0. Defensa en profundidad: anon no escribe nada en public
-- -----------------------------------------------------------------------------
revoke insert, update, delete, truncate on all tables in schema public from anon;
alter default privileges in schema public revoke insert, update, delete, truncate on tables from anon;

-- -----------------------------------------------------------------------------
-- 1. Funciones auxiliares (SECURITY DEFINER para evitar recursión de RLS)
-- -----------------------------------------------------------------------------
create or replace function public.current_baker_id()
returns integer language sql stable security definer set search_path = public as $$
  select id from public.baker_profiles where user_id = auth.uid() limit 1
$$;

-- ¿El repostero actual puede ver a este cliente? (pedido, cita o cotización)
create or replace function public.baker_can_see_client(p_client uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select
    public.current_baker_id() is not null and (
      exists (select 1 from public.orders o
              where o.client_id = p_client and o.baker_id = public.current_baker_id())
      or exists (select 1 from public.appointments a
              where a.client_id = p_client and a.baker_id = public.current_baker_id())
      or exists (select 1 from public.cake_designs d
              where d.client_id = p_client and d.quote_status in ('requested','quoted'))
    )
$$;

revoke all on function public.current_baker_id() from public, anon;
revoke all on function public.baker_can_see_client(uuid) from public, anon;
grant execute on function public.current_baker_id() to authenticated;
grant execute on function public.baker_can_see_client(uuid) to authenticated;

-- -----------------------------------------------------------------------------
-- 2. categories: habilitar RLS (solo lectura pública)
-- -----------------------------------------------------------------------------
alter table public.categories enable row level security;
drop policy if exists "Anyone can view categories" on public.categories;
create policy "Anyone can view categories" on public.categories for select using (true);

-- -----------------------------------------------------------------------------
-- 3. users: privacidad e integridad
-- -----------------------------------------------------------------------------
alter table public.users drop column if exists password_hash;  -- nunca se usó

drop policy if exists "Public can view user profiles" on public.users;
drop policy if exists "Users can insert own profile" on public.users;  -- lo crea el trigger 004
drop policy if exists "Bakers view related clients" on public.users;
create policy "Bakers view related clients" on public.users for select
  using (public.baker_can_see_client(id));

-- El usuario solo puede editar sus datos de contacto (no rol ni correo).
revoke insert, delete on public.users from authenticated;
revoke update on public.users from authenticated;
grant update (name, phone, address, avatar_url, updated_at) on public.users to authenticated;

-- Vista pública con los únicos campos que cualquiera puede ver (para reseñas).
create or replace view public.public_profiles as
  select id, name, avatar_url, role from public.users;
revoke all on public.public_profiles from anon, authenticated;
grant select on public.public_profiles to anon, authenticated;

-- Si se elimina la cuenta de auth, se elimina el perfil.
do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'users_id_auth_fkey') then
    alter table public.users
      add constraint users_id_auth_fkey
      foreign key (id) references auth.users(id) on delete cascade not valid;
  end if;
end $$;

-- -----------------------------------------------------------------------------
-- 4. baker_profiles: el repostero NO puede verificarse ni cambiar su calificación
-- -----------------------------------------------------------------------------
drop policy if exists "Bakers can view own profile" on public.baker_profiles;  -- redundante y causaba recursión
drop policy if exists "Bakers can update own profile" on public.baker_profiles;
create policy "Bakers can update own profile" on public.baker_profiles for update
  using (user_id = auth.uid()) with check (user_id = auth.uid());

revoke insert, delete on public.baker_profiles from authenticated;
revoke update on public.baker_profiles from authenticated;
grant update (business_name, location, specialty, bio, portfolio_url, business_hours, updated_at)
  on public.baker_profiles to authenticated;

-- -----------------------------------------------------------------------------
-- 5. cakes: columnas editables, rango de precio y visibilidad
-- -----------------------------------------------------------------------------
revoke insert, update on public.cakes from authenticated;
grant insert (baker_id, category_id, name, description, price, image_url, updated_at)
  on public.cakes to authenticated;
grant update (category_id, name, description, price, image_url, updated_at)
  on public.cakes to authenticated;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'cakes_price_range') then
    alter table public.cakes add constraint cakes_price_range
      check (price > 0 and price <= 100000) not valid;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'cakes_image_https') then
    alter table public.cakes add constraint cakes_image_https
      check (image_url = '' or image_url ~* '^https://') not valid;
  end if;
end $$;

-- Solo se ven pasteles de reposteros verificados (o los propios).
drop policy if exists "Anyone can view cakes" on public.cakes;
drop policy if exists "Anyone can view verified cakes" on public.cakes;
create policy "Anyone can view verified cakes" on public.cakes for select using (
  exists (select 1 from public.baker_profiles bp
          where bp.id = cakes.baker_id and (bp.is_verified or bp.user_id = auth.uid()))
);

-- -----------------------------------------------------------------------------
-- 6. reseñas: solo con pedido entregado, una por cliente y repostero
-- -----------------------------------------------------------------------------
drop policy if exists "Clients can insert own reviews" on public.reviews;
drop policy if exists "Clients review delivered orders" on public.reviews;
create policy "Clients review delivered orders" on public.reviews for insert with check (
  auth.uid() = client_id and exists (
    select 1 from public.orders o
    where o.client_id = auth.uid() and o.baker_id = reviews.baker_id and o.status = 'delivered'
  )
);
create unique index if not exists uq_reviews_client_baker on public.reviews(client_id, baker_id);

create or replace function public.refresh_baker_rating()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_baker integer;
begin
  if tg_op = 'DELETE' then v_baker := old.baker_id; else v_baker := new.baker_id; end if;
  update public.baker_profiles set
    average_rating = coalesce((select round(avg(rating)::numeric, 1) from public.reviews where baker_id = v_baker), 0),
    total_reviews  = (select count(*) from public.reviews where baker_id = v_baker),
    updated_at = now()
  where id = v_baker;
  return null;
end $$;
drop trigger if exists trg_reviews_rating on public.reviews;
create trigger trg_reviews_rating after insert or update or delete on public.reviews
  for each row execute function public.refresh_baker_rating();

-- -----------------------------------------------------------------------------
-- 7. Carrito: el servidor decide nombre, precio y repostero
-- -----------------------------------------------------------------------------
alter table public.cart_items drop constraint if exists cart_items_cake_id_fkey;
alter table public.cart_items add constraint cart_items_cake_id_fkey
  foreign key (cake_id) references public.cakes(id) on delete cascade;
alter table public.cart_items drop constraint if exists cart_items_design_id_fkey;
alter table public.cart_items add constraint cart_items_design_id_fkey
  foreign key (design_id) references public.cake_designs(id) on delete cascade;

revoke update on public.cart_items from authenticated;
grant update (quantity, notes) on public.cart_items to authenticated;

create or replace function public.enforce_cart_item_integrity()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  c record;
  d record;
begin
  if tg_op = 'UPDATE' then
    new.user_id := old.user_id;     new.baker_id := old.baker_id;
    new.cake_id := old.cake_id;     new.design_id := old.design_id;
    new.item_name := old.item_name; new.unit_price := old.unit_price;
    new.image_url := old.image_url; new.configuration := old.configuration;
    return new;
  end if;

  if new.cake_id is not null and new.design_id is not null then
    raise exception 'Indica un pastel o un diseño, no ambos.';
  end if;
  if (select count(*) from public.cart_items where user_id = new.user_id) >= 30 then
    raise exception 'Tu carrito alcanzó el máximo de artículos.';
  end if;

  if new.cake_id is not null then
    select k.name, k.price, k.baker_id, k.image_url into c
      from public.cakes k join public.baker_profiles bp on bp.id = k.baker_id
      where k.id = new.cake_id and bp.is_verified;
    if not found then raise exception 'El pastel ya no está disponible.'; end if;
    new.item_name := c.name;
    new.unit_price := c.price;
    new.baker_id := c.baker_id;
    new.image_url := nullif(c.image_url, '');
  elsif new.design_id is not null then
    select client_id, quote_status, quoted_price, baker_id, tiers into d
      from public.cake_designs where id = new.design_id;
    if not found or d.client_id <> new.user_id then raise exception 'Diseño no válido.'; end if;
    if d.quote_status not in ('quoted','accepted') or d.quoted_price is null or d.baker_id is null then
      raise exception 'El diseño todavía no tiene una cotización.';
    end if;
    new.item_name := 'Pastel personalizado · ' || d.tiers || ' niveles';
    new.unit_price := d.quoted_price;
    new.baker_id := d.baker_id;
  else
    raise exception 'Artículo no válido.';
  end if;
  return new;
end $$;
drop trigger if exists trg_cart_item_integrity on public.cart_items;
create trigger trg_cart_item_integrity before insert or update on public.cart_items
  for each row execute function public.enforce_cart_item_integrity();

-- -----------------------------------------------------------------------------
-- 8. Pedidos: solo se crean con place_danhee_order; estados controlados
-- -----------------------------------------------------------------------------
drop policy if exists "Clients create own orders" on public.orders;
drop policy if exists "Clients add order items" on public.order_items;
revoke insert, delete on public.orders from authenticated;
revoke insert, update, delete on public.order_items from authenticated;
revoke update on public.orders from authenticated;
grant update (status, updated_at) on public.orders to authenticated;

drop policy if exists "Clients cancel own pending orders" on public.orders;
create policy "Clients cancel own pending orders" on public.orders for update
  using (auth.uid() = client_id and status in ('requested','quoted'))
  with check (auth.uid() = client_id and status = 'cancelled');

create or replace function public.place_danhee_order(
  p_event_date date default null,
  p_delivery_address text default null,
  p_notes text default null
) returns bigint
language plpgsql security definer set search_path = public as $$
declare
  v_client uuid := auth.uid();
  v_baker integer;
  v_subtotal numeric(10,2);
  v_order_id bigint;
  v_number text;
begin
  if v_client is null then raise exception 'Debes iniciar sesión'; end if;
  if not exists (select 1 from public.users where id = v_client and role = 'client') then
    raise exception 'Solo los clientes pueden hacer pedidos';
  end if;
  if p_event_date is not null and p_event_date < current_date then
    raise exception 'La fecha del evento no puede estar en el pasado';
  end if;
  if length(coalesce(p_delivery_address, '')) > 300 or length(coalesce(p_notes, '')) > 1000 then
    raise exception 'La dirección o las notas son demasiado largas';
  end if;
  if not exists (select 1 from public.cart_items where user_id = v_client) then
    raise exception 'El carrito está vacío';
  end if;
  if exists (select 1 from public.cart_items where user_id = v_client and baker_id is null) then
    raise exception 'Uno de los artículos no tiene repostero asignado';
  end if;

  select min(baker_id), sum(unit_price * quantity) into v_baker, v_subtotal
    from public.cart_items where user_id = v_client;
  if exists (select 1 from public.cart_items where user_id = v_client and baker_id <> v_baker) then
    raise exception 'Realiza un pedido por repostero. Separa los artículos de distintos talleres.';
  end if;

  v_number := 'DH-' || to_char(now(), 'YYMMDD') || '-' ||
              upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 6));
  insert into public.orders(order_number, client_id, baker_id, subtotal, total, event_date, delivery_address, notes)
  values (v_number, v_client, v_baker, v_subtotal, v_subtotal, p_event_date,
          nullif(trim(p_delivery_address), ''), nullif(trim(p_notes), ''))
  returning id into v_order_id;

  insert into public.order_items(order_id, cake_id, design_id, item_name, unit_price, quantity, configuration, notes)
  select v_order_id, cake_id, design_id, item_name, unit_price, quantity, configuration, notes
  from public.cart_items where user_id = v_client;

  delete from public.cart_items where user_id = v_client;
  return v_order_id;
end $$;
revoke all on function public.place_danhee_order(date, text, text) from public, anon;
grant execute on function public.place_danhee_order(date, text, text) to authenticated;

create or replace function public.guard_order_update()
returns trigger language plpgsql as $$
begin
  if auth.uid() is null then return new; end if;  -- SQL Editor / service_role
  if new.status is distinct from old.status then
    if not (
         (old.status in ('requested','quoted') and new.status in ('accepted','cancelled'))
      or (old.status = 'accepted'       and new.status in ('in_preparation','cancelled'))
      or (old.status = 'in_preparation' and new.status in ('ready','cancelled'))
      or (old.status = 'ready'          and new.status in ('delivered','cancelled'))
    ) then
      raise exception 'Transición de estado no permitida: % → %', old.status, new.status;
    end if;
  end if;
  new.client_id := old.client_id;
  new.baker_id := old.baker_id;
  new.order_number := old.order_number;
  new.subtotal := old.subtotal;
  new.total := old.total;
  new.updated_at := now();
  return new;
end $$;
drop trigger if exists trg_guard_order_update on public.orders;
create trigger trg_guard_order_update before update on public.orders
  for each row execute function public.guard_order_update();

-- -----------------------------------------------------------------------------
-- 9. Citas de degustación: horario válido y transiciones controladas
-- -----------------------------------------------------------------------------
drop policy if exists "Clients can create appointments" on public.appointments;
create policy "Clients can create appointments" on public.appointments for insert
  with check (auth.uid() = client_id and status = 'pending');

revoke update on public.appointments from authenticated;
grant update (status) on public.appointments to authenticated;

create or replace function public.guard_appointment()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_weekday integer;
begin
  if auth.uid() is null then return new; end if;  -- SQL Editor / service_role

  if tg_op = 'INSERT' then
    new.status := 'pending';
    if new.date <= current_date then raise exception 'Elige una fecha posterior a hoy'; end if;
    if new.date > current_date + 180 then raise exception 'La fecha es demasiado lejana'; end if;
    if length(coalesce(new.notes, '')) > 500 then raise exception 'Las notas son demasiado largas'; end if;
    if not exists (select 1 from public.baker_profiles bp where bp.id = new.baker_id and bp.is_verified) then
      raise exception 'El repostero no está disponible';
    end if;
    v_weekday := extract(dow from new.date)::int;
    if not exists (
      select 1 from public.baker_availability ba
      where ba.baker_id = new.baker_id and ba.weekday = v_weekday
        and ba.time_slot = new.time_slot and ba.is_available
    ) then
      raise exception 'El horario seleccionado no está disponible';
    end if;
    return new;
  end if;

  -- UPDATE
  if auth.uid() = old.client_id then
    if new.status <> 'cancelled' or old.status in ('completed','cancelled') then
      raise exception 'Solo puedes cancelar tus citas activas';
    end if;
  elsif not (
       old.status = new.status
    or (old.status = 'pending'   and new.status in ('confirmed','cancelled'))
    or (old.status = 'confirmed' and new.status in ('completed','cancelled'))
  ) then
    raise exception 'Transición de estado no permitida';
  end if;
  new.client_id := old.client_id;
  new.baker_id := old.baker_id;
  new.date := old.date;
  new.time_slot := old.time_slot;
  new.notes := old.notes;
  return new;
end $$;
drop trigger if exists trg_guard_appointment on public.appointments;
create trigger trg_guard_appointment before insert or update on public.appointments
  for each row execute function public.guard_appointment();

-- -----------------------------------------------------------------------------
-- 10. Cotizaciones de diseños: el cliente no toca el precio
-- -----------------------------------------------------------------------------
create or replace function public.guard_cake_design()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_baker integer;
begin
  if auth.uid() is null then return new; end if;  -- SQL Editor / service_role

  if tg_op = 'INSERT' then
    new.client_id := auth.uid();
    new.baker_id := null;
    new.quoted_price := null;
    new.status := 'pending';
    if new.quote_status not in ('draft','requested') then new.quote_status := 'requested'; end if;
    if new.tiers < 1 or new.tiers > 4 then raise exception 'El diseño debe tener entre 1 y 4 niveles'; end if;
    if new.estimated_price < 0 or new.estimated_price > 1000000 then raise exception 'Estimación no válida'; end if;
    return new;
  end if;

  if auth.uid() = old.client_id then
    -- el cliente solo puede solicitar, aceptar o rechazar una cotización
    new.baker_id := old.baker_id;
    new.quoted_price := old.quoted_price;
    new.status := old.status;
    if new.quote_status is distinct from old.quote_status and not (
         (old.quote_status = 'draft'  and new.quote_status = 'requested')
      or (old.quote_status = 'quoted' and new.quote_status in ('accepted','declined'))
    ) then
      raise exception 'Cambio de estado no permitido';
    end if;
    return new;
  end if;

  -- repostero que cotiza
  v_baker := public.current_baker_id();
  if v_baker is null then raise exception 'Solo los reposteros pueden cotizar'; end if;
  if old.quote_status <> 'requested' or new.quote_status <> 'quoted' then
    raise exception 'Solo puedes cotizar solicitudes pendientes';
  end if;
  if new.quoted_price is null or new.quoted_price <= 0 or new.quoted_price > 1000000 then
    raise exception 'El precio cotizado no es válido';
  end if;
  new.baker_id := v_baker;
  new.status := 'approved';
  new.client_id := old.client_id;      new.sponge := old.sponge;
  new.filling := old.filling;         new.decoration := old.decoration;
  new.size := old.size;               new.tiers := old.tiers;
  new.shape := old.shape;             new.icing := old.icing;
  new.texture := old.texture;         new.toppings := old.toppings;
  new.configuration := old.configuration;
  new.estimated_price := old.estimated_price;
  return new;
end $$;
drop trigger if exists trg_guard_cake_design on public.cake_designs;
create trigger trg_guard_cake_design before insert or update on public.cake_designs
  for each row execute function public.guard_cake_design();

-- -----------------------------------------------------------------------------
-- 11. Chat: el rol del remitente debe corresponder a quien escribe
-- -----------------------------------------------------------------------------
drop policy if exists "Participants can insert messages" on public.chat_messages;
create policy "Participants can insert messages" on public.chat_messages for insert with check (
  exists (
    select 1 from public.chat_sessions s
    where s.conversation_id = chat_messages.conversation_id and (
      (chat_messages.sender_role = 'client' and s.client_id = auth.uid())
      or (chat_messages.sender_role = 'baker' and exists (
            select 1 from public.baker_profiles bp
            where bp.id = s.baker_id and bp.user_id = auth.uid()))
    )
  )
);

-- -----------------------------------------------------------------------------
-- 12. Storage: cada usuario solo escribe en su propia carpeta
--     (ruta: <user_id>/<archivo>, como hace StorageService)
-- -----------------------------------------------------------------------------
drop policy if exists "Bakers can upload cake images" on storage.objects;
drop policy if exists "Bakers can update own cake images" on storage.objects;
drop policy if exists "Bakers can delete own cake images" on storage.objects;

create policy "Bakers can upload cake images" on storage.objects for insert with check (
  bucket_id = 'cake-images' and auth.role() = 'authenticated'
  and (storage.foldername(name))[1] = auth.uid()::text
  and exists (select 1 from public.baker_profiles where user_id = auth.uid())
);
create policy "Bakers can update own cake images" on storage.objects for update
  using (
    bucket_id = 'cake-images' and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'cake-images' and (storage.foldername(name))[1] = auth.uid()::text
  );
create policy "Bakers can delete own cake images" on storage.objects for delete using (
  bucket_id = 'cake-images' and (storage.foldername(name))[1] = auth.uid()::text
);
