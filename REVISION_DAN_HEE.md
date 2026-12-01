# Revisión de DAN HEE

## Cambios realizados
- Normalización del correo (trim + minúsculas) al iniciar sesión.
- El inicio de sesión valida que Supabase haya devuelto un usuario.
- La carga del perfil ya no convierte silenciosamente cualquier error en `null`.
- Si falta `public.users`, se intenta recuperar/crear el perfil usando los metadatos de Auth; si RLS impide la reparación, se mantiene la sesión válida con un perfil local mínimo para permitir la navegación.
- Mensajes de autenticación más claros para credenciales incorrectas, correo sin confirmar, conexión y permisos.
- Sustitución de los emojis decorativos por iconografía Material para mantener una interfaz sin emojis.

## Cuentas de demostración
Las cuentas definidas en `backend/supabase/migrations/007_seed_demo_data.sql` usan:
- `cliente@danhee.test`
- `ana.repostera@danhee.test`
- `luis.repostero@danhee.test`

Contraseña: `Demo#2026Dan`

## Importante: verificación pendiente
Este entorno no tiene Flutter ni Dart instalados, por lo que no fue posible ejecutar `flutter analyze`, pruebas ni compilar el APK. Después de abrir el proyecto en tu equipo, ejecutar:

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run
```

Si el login funciona pero el perfil no aparece en otras pantallas, revisar en Supabase que las migraciones 001, 002 y 004 estén aplicadas y que `public.users` contenga una fila cuyo `id` coincida con el `auth.users.id`.
