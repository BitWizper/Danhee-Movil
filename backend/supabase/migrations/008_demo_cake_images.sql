-- Migración 008: fotos del catálogo de demostración
--
-- POR QUÉ NO SALÍAN IMÁGENES: la migración 007 inserta los pasteles con
-- image_url = '' (vacío), así que la app solo tenía el ícono de respaldo.
--
-- CÓMO USARLA:
--  1) En Supabase > Storage > bucket público "cake-images", crea la carpeta
--     "demo" y sube una foto por pastel (JPG/PNG/WebP, máx. 5 MB).
--  2) Cambia el nombre de tu proyecto en base_url.
--  3) Ajusta los nombres de archivo a los que subiste y ejecuta el script.
--
-- Solo actualiza pasteles que todavía no tienen imagen; es seguro repetirlo.
do $$
declare
  base_url text := 'https://TU-PROYECTO.supabase.co/storage/v1/object/public/cake-images/demo/';
begin
  update public.cakes c
  set image_url = base_url || v.file,
      updated_at = now()
  from (values
    ('Pastel Elegance de 3 niveles', 'elegance.jpg'),
    ('Naked Cake Floral',            'naked-floral.jpg'),
    ('Pastel Princesa Dorado',       'princesa-dorado.jpg'),
    ('Corazón de Terciopelo',        'corazon-terciopelo.jpg'),
    ('Pastel Graduación Clásico',    'graduacion.jpg'),
    ('Chocolate Intenso',            'chocolate-intenso.jpg'),
    ('Pastel Arcoíris',              'arcoiris.jpg'),
    ('Pastel Nube y Estrellas',      'nube-estrellas.jpg'),
    ('Pastel Logotipo Empresarial',  'logotipo.jpg'),
    ('Caja de 24 Cupcakes',          'cupcakes.jpg')
  ) as v(name, file)
  where c.name = v.name
    and coalesce(c.image_url, '') = '';
end $$;
