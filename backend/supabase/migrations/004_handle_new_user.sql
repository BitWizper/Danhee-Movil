-- DAN HEE: crea automáticamente el perfil público y el del repostero.
-- Ejecutar después de 001, 002 y 003 en Supabase SQL Editor.
-- SECURITY DEFINER permite el alta aunque la confirmación de correo esté activa.
create or replace function public.handle_new_danhee_user()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  selected_role text;
  business text;
  baker_location text;
  baker_specialty text;
begin
  selected_role := coalesce(new.raw_user_meta_data ->> 'role', 'client');
  if selected_role not in ('client', 'baker') then selected_role := 'client'; end if;

  insert into public.users (id, name, email, role, phone, address)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data ->> 'name', ''), 'Usuario DAN HEE'),
    new.email,
    selected_role,
    nullif(new.raw_user_meta_data ->> 'phone', ''),
    nullif(new.raw_user_meta_data ->> 'address', '')
  )
  on conflict (id) do update set
    name = excluded.name, email = excluded.email, role = excluded.role,
    phone = excluded.phone, address = excluded.address, updated_at = now();

  if selected_role = 'baker' then
    business := nullif(trim(new.raw_user_meta_data ->> 'business_name'), '');
    baker_location := nullif(trim(new.raw_user_meta_data ->> 'location'), '');
    baker_specialty := nullif(trim(new.raw_user_meta_data ->> 'specialty'), '');
    if business is not null and baker_location is not null and baker_specialty is not null then
      insert into public.baker_profiles (user_id, business_name, location, specialty, is_verified)
      values (new.id, business, baker_location, baker_specialty, false)
      on conflict do nothing;
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_danhee on auth.users;
create trigger on_auth_user_created_danhee
after insert on auth.users for each row execute procedure public.handle_new_danhee_user();
