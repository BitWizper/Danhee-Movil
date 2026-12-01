# Revisión de seguridad – Danhee Cake

Alcance: base de datos Supabase (migraciones 001-005), servicios Dart, enrutado y
configuración de la app. Las correcciones están en `006_security_hardening.sql` y en
el código Dart indicado. Referencia: OWASP Mobile Top 10 (2024).

## Hallazgos y correcciones

| # | Severidad | Hallazgo | Corrección | OWASP |
|---|---|---|---|---|
| 1 | Crítica | `categories` no tenía RLS: cualquiera con la *anon key* podía insertar, editar o borrar categorías. | RLS habilitado, solo lectura pública (006 §2). | M3 |
| 2 | Crítica | El precio del carrito lo enviaba el cliente (`unit_price`): se podía comprar un pastel de $3,200 por $1. | Trigger `enforce_cart_item_integrity`: nombre, precio y repostero se calculan en el servidor (006 §7). | M3, M4 |
| 3 | Crítica | Un repostero podía ponerse `is_verified = true` y alterar su `average_rating`. | Privilegios por columna: solo puede editar datos del negocio (006 §4). El promedio lo calcula un trigger. | M3 |
| 4 | Alta | La política "Public can view user profiles" exponía correo, teléfono y dirección de todos los usuarios, incluso sin sesión. | Política eliminada. Cada usuario ve solo su fila; el repostero ve únicamente a clientes con los que tiene pedido, cita o cotización. Vista `public_profiles` con campos no sensibles (006 §3). | M6, M9 |
| 5 | Alta | Un usuario podía cambiar su propio `role` de `client` a `baker`. | Solo puede actualizar `name, phone, address, avatar_url` (006 §3). | M3 |
| 6 | Alta | Los pedidos podían insertarse directamente con cualquier total y estado. | Se eliminaron las políticas de inserción; los pedidos solo se crean con `place_danhee_order` (SECURITY DEFINER), que calcula el total desde el carrito (006 §8). | M4 |
| 7 | Alta | El repostero podía modificar cualquier columna del pedido (total, cliente) y saltarse estados. | Solo se actualiza `status`; trigger `guard_order_update` valida transiciones. El cliente puede cancelar mientras esté en `requested/quoted`. | M3 |
| 8 | Alta | Un cliente podía insertar citas ya `confirmed` o en horarios no ofrecidos, y confirmarlas él mismo. | Trigger `guard_appointment`: nace `pending`, debe coincidir con la disponibilidad, fecha futura; el cliente solo cancela; transiciones válidas para el repostero (006 §9). | M3, M4 |
| 9 | Alta | Un cliente podía poner su propio `quoted_price` y aceptar una cotización falsa. | Trigger `guard_cake_design`: el cliente no puede tocar precio ni repostero (006 §10). | M3 |
| 10 | Media | Reseñas ilimitadas, sin compra previa, con promedio calculado por el cliente. | Una reseña por cliente/repostero, solo con pedido `delivered`; promedio por trigger (006 §6). | M4 |
| 11 | Media | Storage: cualquier repostero podía sobrescribir o borrar imágenes de otros; la ruta de avatares no coincidía con la política y fallaba. | Política por carpeta `<user_id>/…` y `StorageService` actualizado (006 §12). | M3 |
| 12 | Media | `place_danhee_order` era `SECURITY INVOKER` y dependía de políticas de inserción abiertas. | Pasó a `SECURITY DEFINER` con validación de rol, fecha y longitudes; solo `authenticated` puede ejecutarla. | M3 |
| 13 | Media | Chat: se podía enviar un mensaje con `sender_role` falso. | La política exige que el rol coincida con quien escribe (006 §11). | M3 |
| 14 | Media | Tabla `users` con columna `password_hash` sin uso. | Eliminada. | M9 |
| 15 | Media | `anon` conservaba privilegios de escritura por defecto. | `REVOKE` de insert/update/delete/truncate para `anon` (006 §0). | M8 |
| 16 | Baja | Rutas con `debugLogDiagnostics: true` (registra URL y parámetros en producción). | Ahora `kDebugMode` (`routes.dart`). | M8 |
| 17 | Baja | Visor 3D: script de CDN sin verificación y navegación libre en el WebView. | `integrity` (SRI sha384) en `three.min.js` y bloqueo de navegación externa (`cake_designer_screen.dart`). | M2, M5 |
| 18 | Baja | Errores crudos de la base de datos mostrados al usuario (nombres de tablas, políticas). | `describeError()` traduce a mensajes genéricos. | M8 |
| 19 | Baja | Sin validación local de precios, URLs de imagen, cantidades ni longitudes. | Validaciones en `CommerceService` (imagen solo `https`, precio 1–100,000, cantidad 1–50…) con pruebas unitarias. | M4 |

## Riesgos aceptados / pendientes

- **Verificación de reposteros**: es manual (SQL o panel de Supabase). Falta un panel
  de administración.
- **Contraseñas**: el registro exige 8 caracteres; `SecurityValidators` define 12.
  Conviene alinear la política en *Authentication → Policies* de Supabase y en los formularios.
- **Cobros**: la versión actual no cobra. Al integrar pagos, validar el monto en el
  servidor (Edge Function) y nunca confiar en el cliente.
- **Ofuscación**: compilar el release con `--obfuscate --split-debug-info=build/symbols`.
- **`.env` dentro del APK**: contiene solo la *anon key*, que es pública por diseño; la
  seguridad depende de RLS. Nunca incluir la *service_role key*.
- **Derecho al olvido**: `orders.client_id` usa `ON DELETE RESTRICT`; para borrar una
  cuenta con pedidos habría que anonimizarla en vez de eliminarla.
- **`ApiService` (Dio)** apunta por defecto a `http://localhost:4000/api` y hoy no se
  usa; si se activa, exigir HTTPS en producción.
- **Límite de peticiones**: activar *rate limiting* y CAPTCHA en Auth para evitar abuso del registro.

## Cómo verificarlo (para la evidencia del documento)

Con las migraciones 001-007 ejecutadas, en el SQL Editor:

```sql
-- 1) RLS activo en todas las tablas públicas (todas deben mostrar true)
select tablename, rowsecurity from pg_tables where schemaname = 'public' order by 1;

-- 2) Políticas por tabla
select tablename, policyname, cmd from pg_policies where schemaname = 'public' order by 1, 2;

-- 3) anon no puede escribir (no debe devolver filas)
select table_name, privilege_type from information_schema.role_table_grants
where grantee = 'anon' and table_schema = 'public'
  and privilege_type in ('INSERT','UPDATE','DELETE');
```

Prueba de fraude de precio (debe seguir cobrando el precio real del pastel):

```sql
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"c3333333-3333-4333-8333-333333333333","role":"authenticated"}';
-- El cliente demo intenta poner precio 1 a un pastel
insert into public.cart_items (user_id, cake_id, item_name, unit_price, quantity)
select 'c3333333-3333-4333-8333-333333333333', id, 'Falso', 1, 1 from public.cakes limit 1
returning item_name, unit_price;   -- devuelve el nombre y precio REALES del pastel
rollback;
```
