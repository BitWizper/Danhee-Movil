-- =============================================================================
-- DAN HEE 007: DATOS DE PRUEBA (SOLO DESARROLLO / DEMOSTRACIÓN)
-- Ejecutar DESPUÉS de 001-006. NO ejecutar en producción.
--
-- Crea 3 cuentas de demostración (contraseña: Demo#2026Dan), 2 talleres
-- verificados con sus horarios, 10 pasteles, una cita, dos pedidos y una reseña.
--
--   Repostera 1 : ana.repostera@danhee.test      (Horno de Ana)
--   Repostero 2 : luis.repostero@danhee.test     (Dulce Atelier)
--   Cliente     : cliente@danhee.test
--
-- Es idempotente: se puede ejecutar varias veces sin duplicar datos.
-- Para borrar todo, al final de este archivo hay un bloque de limpieza.
-- =============================================================================

create extension if not exists pgcrypto with schema extensions;

-- -----------------------------------------------------------------------------
-- 1. Cuentas de autenticación (el trigger 004 crea users y baker_profiles)
-- -----------------------------------------------------------------------------
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, email_change, email_change_token_new, recovery_token
) values
(
  '00000000-0000-0000-0000-000000000000', 'a1111111-1111-4111-8111-111111111111',
  'authenticated', 'authenticated', 'ana.repostera@danhee.test',
  extensions.crypt('Demo#2026Dan', extensions.gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}',
  '{"name":"Ana Gómez","role":"baker","phone":"9991112233","business_name":"Horno de Ana","location":"Mérida, Yucatán","specialty":"Pasteles de boda y XV años"}',
  now(), now(), '', '', '', ''
),
(
  '00000000-0000-0000-0000-000000000000', 'b2222222-2222-4222-8222-222222222222',
  'authenticated', 'authenticated', 'luis.repostero@danhee.test',
  extensions.crypt('Demo#2026Dan', extensions.gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}',
  '{"name":"Luis Herrera","role":"baker","phone":"9994445566","business_name":"Dulce Atelier","location":"Mérida, Yucatán","specialty":"Cumpleaños, baby shower y corporativos"}',
  now(), now(), '', '', '', ''
),
(
  '00000000-0000-0000-0000-000000000000', 'c3333333-3333-4333-8333-333333333333',
  'authenticated', 'authenticated', 'cliente@danhee.test',
  extensions.crypt('Demo#2026Dan', extensions.gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}',
  '{"name":"Cliente de Prueba","role":"client","phone":"9997778899","address":"Calle 60 #123, Centro, Mérida"}',
  now(), now(), '', '', '', ''
)
on conflict (id) do nothing;

insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text,
       jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
       'email', now(), now(), now()
from auth.users u
where u.email like '%@danhee.test'
  and not exists (select 1 from auth.identities i where i.user_id = u.id and i.provider = 'email');

-- -----------------------------------------------------------------------------
-- 2. Verificar los talleres de demostración (decisión administrativa)
--    Los horarios se crean solos con el trigger seed_baker_availability (005).
-- -----------------------------------------------------------------------------
update public.baker_profiles
set is_verified = true,
    bio = case business_name
            when 'Horno de Ana' then 'Repostería artesanal con más de 10 años de experiencia en bodas y XV años.'
            else 'Pasteles divertidos y personalizados para toda ocasión.'
          end,
    updated_at = now()
where user_id in (select id from auth.users where email like '%@danhee.test');

-- -----------------------------------------------------------------------------
-- 3. Catálogo de pasteles (image_url vacío: la app muestra un ícono)
-- -----------------------------------------------------------------------------
insert into public.cakes (baker_id, category_id, name, description, price, image_url, is_featured)
select bp.id, c.id, v.name, v.description, v.price, '', v.featured
from (values
  ('ana.repostera@danhee.test',  'wedding',     'Pastel Elegance de 3 niveles', 'Bizcocho de vainilla con frutos rojos, buttercream marfil y perlas comestibles. Rinde 60 porciones.', 3200.00, true),
  ('ana.repostera@danhee.test',  'wedding',     'Naked Cake Floral',            'Tres capas de bizcocho de almendra con crema de queso y flores naturales. Rinde 40 porciones.',   2400.00, false),
  ('ana.repostera@danhee.test',  'xv',          'Pastel Princesa Dorado',       'Cobertura de fondant rosa con detalles dorados y relleno de ganache de chocolate.',               2800.00, true),
  ('ana.repostera@danhee.test',  'anniversary', 'Corazón de Terciopelo',        'Red velvet en forma de corazón con relleno de queso crema. Ideal para aniversarios.',             980.00,  false),
  ('ana.repostera@danhee.test',  'graduation',  'Pastel Graduación Clásico',    'Bizcocho de chocolate con birrete y diploma de fondant. Se personaliza con el nombre.',           1350.00, false),
  ('luis.repostero@danhee.test', 'birthday',    'Chocolate Intenso',            'Bizcocho húmedo de chocolate con ganache y fresas. Rinde 20 porciones.',                          650.00,  true),
  ('luis.repostero@danhee.test', 'birthday',    'Pastel Arcoíris',              'Capas de colores con buttercream de vainilla y chispas. Favorito de los niños.',                  720.00,  false),
  ('luis.repostero@danhee.test', 'babyshower',  'Pastel Nube y Estrellas',      'Cobertura pastel con nubes de merengue y estrellas de fondant. Personalizable en rosa o azul.',   890.00,  true),
  ('luis.repostero@danhee.test', 'corporate',   'Pastel Logotipo Empresarial',  'Impresión comestible con el logotipo de tu empresa. Pedido mínimo con 7 días de anticipación.',   1500.00, false),
  ('luis.repostero@danhee.test', 'corporate',   'Caja de 24 Cupcakes',          'Veinticuatro cupcakes en sabores surtidos con decoración corporativa.',                           780.00,  false)
) as v(email, slug, name, description, price, featured)
join auth.users u on u.email = v.email
join public.baker_profiles bp on bp.user_id = u.id
join public.categories c on c.slug = v.slug
where not exists (
  select 1 from public.cakes x where x.baker_id = bp.id and x.name = v.name
);

-- -----------------------------------------------------------------------------
-- 4. Una cita de degustación (próximo martes, 10:00) con Ana
-- -----------------------------------------------------------------------------
insert into public.appointments (client_id, baker_id, date, time_slot, notes, status)
select 'c3333333-3333-4333-8333-333333333333', bp.id,
       current_date + (((2 - extract(dow from current_date)::int) + 7) % 7 + 7),
       '10:00'::time, 'Quisiera probar sabores para una boda de 80 personas.', 'pending'
from public.baker_profiles bp
join auth.users u on u.id = bp.user_id
where u.email = 'ana.repostera@danhee.test'
  and not exists (
    select 1 from public.appointments a
    where a.client_id = 'c3333333-3333-4333-8333-333333333333' and a.baker_id = bp.id
  );

-- -----------------------------------------------------------------------------
-- 5. Dos pedidos: uno solicitado y otro entregado (permite reseñar)
-- -----------------------------------------------------------------------------
insert into public.orders (order_number, client_id, baker_id, status, subtotal, total, event_date, delivery_address, notes)
select v.number, 'c3333333-3333-4333-8333-333333333333', bp.id, v.status, v.total, v.total,
       current_date + v.days, 'Calle 60 #123, Centro, Mérida', v.notes
from (values
  ('DH-DEMO-0001', 'ana.repostera@danhee.test',  'requested', 3200.00, 30,  'Boda civil, entrega a las 5 pm.'),
  ('DH-DEMO-0002', 'luis.repostero@danhee.test', 'delivered', 650.00,  -10, 'Cumpleaños de mi hijo.')
) as v(number, email, status, total, days, notes)
join auth.users u on u.email = v.email
join public.baker_profiles bp on bp.user_id = u.id
on conflict (order_number) do nothing;

insert into public.order_items (order_id, cake_id, item_name, unit_price, quantity)
select o.id, k.id, k.name, k.price, 1
from public.orders o
join public.cakes k on k.baker_id = o.baker_id
 and ((o.order_number = 'DH-DEMO-0001' and k.name = 'Pastel Elegance de 3 niveles')
   or (o.order_number = 'DH-DEMO-0002' and k.name = 'Chocolate Intenso'))
where o.order_number in ('DH-DEMO-0001', 'DH-DEMO-0002')
  and not exists (select 1 from public.order_items i where i.order_id = o.id);

-- -----------------------------------------------------------------------------
-- 6. Una reseña (el trigger refresh_baker_rating actualiza el promedio)
-- -----------------------------------------------------------------------------
insert into public.reviews (client_id, baker_id, rating, comment)
select 'c3333333-3333-4333-8333-333333333333', bp.id, 5,
       'Excelente sabor y llegó puntual. ¡Muy recomendable!'
from public.baker_profiles bp
join auth.users u on u.id = bp.user_id
where u.email = 'luis.repostero@danhee.test'
on conflict (client_id, baker_id) do nothing;

-- -----------------------------------------------------------------------------
-- LIMPIEZA (descomenta y ejecuta para borrar los datos de prueba)
-- -----------------------------------------------------------------------------
-- delete from public.orders where order_number like 'DH-DEMO-%';
-- delete from public.users  where email like '%@danhee.test';   -- cascada: perfiles, pasteles, citas
-- delete from auth.users    where email like '%@danhee.test';
