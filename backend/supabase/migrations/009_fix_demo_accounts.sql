-- =============================================================================
-- DAN HEE 009: REPARAR CUENTAS DE DEMOSTRACIÓN (solo desarrollo)
-- Ejecutar en Supabase SQL Editor si el login con cliente@danhee.test falla.
-- Es idempotente. Corrige: tokens NULL en auth.users ("Database error querying
-- schema"), contraseña/confirmación, identidad de email y fila en public.users.
-- =============================================================================
create extension if not exists pgcrypto with schema extensions;

update auth.users set
  encrypted_password = extensions.crypt('Demo#2026Dan', extensions.gen_salt('bf')),
  email_confirmed_at = coalesce(email_confirmed_at, now()),
  confirmation_token = coalesce(confirmation_token, ''),
  recovery_token = coalesce(recovery_token, ''),
  email_change = coalesce(email_change, ''),
  email_change_token_new = coalesce(email_change_token_new, ''),
  email_change_token_current = coalesce(email_change_token_current, ''),
  phone_change = coalesce(phone_change, ''),
  phone_change_token = coalesce(phone_change_token, ''),
  reauthentication_token = coalesce(reauthentication_token, ''),
  raw_app_meta_data = '{"provider":"email","providers":["email"]}',
  updated_at = now()
where email like '%@danhee.test';

insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text,
       jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
       'email', now(), now(), now()
from auth.users u
where u.email like '%@danhee.test'
  and not exists (select 1 from auth.identities i where i.user_id = u.id and i.provider = 'email');

-- Perfil público (el trigger 004 solo corre al insertar en auth.users).
insert into public.users (id, name, email, role, phone, address)
select u.id,
       coalesce(nullif(u.raw_user_meta_data ->> 'name', ''), 'Usuario DAN HEE'),
       u.email,
       case when u.raw_user_meta_data ->> 'role' = 'baker' then 'baker' else 'client' end,
       nullif(u.raw_user_meta_data ->> 'phone', ''),
       nullif(u.raw_user_meta_data ->> 'address', '')
from auth.users u
where u.email like '%@danhee.test'
on conflict (id) do nothing;

-- Comprobación: debe devolver 3 filas con has_profile = true
select u.email, u.email_confirmed_at is not null as confirmed,
       exists (select 1 from public.users p where p.id = u.id) as has_profile
from auth.users u where u.email like '%@danhee.test';
