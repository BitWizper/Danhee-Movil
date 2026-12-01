-- =============================================================================
-- DAN HEE 010: PERMISOS (GRANT) PARA LA API DE SUPABASE
-- Ejecutar en el SQL Editor DESPUÉS de 001-009. Es idempotente.
--
-- Corrige "No tienes permiso para realizar esta acción" (SQLSTATE 42501) al
-- cargar el catálogo. Las migraciones 001-009 definen RLS, pero ningún GRANT:
-- dependían de los privilegios automáticos que Supabase daba a las tablas
-- nuevas de `public`. Si tu proyecto ya no los da, el rol `authenticated` no
-- puede ni leer las tablas aunque las políticas RLS lo permitan.
--
-- Escritura amplia en tablas operativas; users, baker_profiles y cakes conservan
-- permisos por columna (006). RLS sigue decidiendo QUÉ FILAS toca cada usuario.
-- =============================================================================

grant usage on schema public to anon, authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- Lectura -------------------------------------------------------------------
grant select on all tables in schema public to authenticated;
grant select on public.categories, public.cakes, public.baker_profiles,
                public.reviews, public.baker_availability, public.public_profiles
  to anon;

-- Escritura AMPLIA en las tablas operativas -----------------------------------
-- RLS decide qué filas puede tocar cada usuario y los triggers guard_* de 006
-- validan estados, precios y fechas, así que aquí se da el permiso completo.
grant select, insert, update, delete on
  public.cart_items, public.appointments, public.cake_designs,
  public.reviews, public.chat_sessions, public.chat_messages,
  public.baker_availability, public.orders, public.order_items
  to authenticated;
-- (orders/order_items: sus políticas RLS y place_danhee_order siguen mandando)

-- Tablas con permisos por COLUMNA (006): NO tienen trigger de respaldo, así que
-- abrirlas del todo permitiría ponerse rol 'baker', auto-verificarse o editar
-- la calificación/destacado de un pastel. Se mantienen acotadas:
grant update (name, phone, address, avatar_url, updated_at) on public.users to authenticated;
grant update (business_name, location, specialty, bio, portfolio_url, business_hours, updated_at)
  on public.baker_profiles to authenticated;
grant insert (baker_id, category_id, name, description, price, image_url, updated_at)
  on public.cakes to authenticated;
grant update (category_id, name, description, price, image_url, updated_at)
  on public.cakes to authenticated;
grant delete on public.cakes to authenticated;

-- Comprobación: debe listar SELECT para authenticated en cakes/categories/baker_profiles
select table_name, grantee, privilege_type
from information_schema.role_table_grants
where table_schema = 'public'
  and table_name in ('cakes', 'categories', 'baker_profiles')
  and grantee in ('anon', 'authenticated')
order by table_name, grantee;
