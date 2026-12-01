# Danhee Cake

Aplicación móvil multiplataforma desarrollada con Flutter y Dart para conectar clientes con reposteros. El proyecto integra Supabase Auth, PostgreSQL y Supabase Storage.

## Funcionalidades

### Cliente
- Registro e inicio de sesión.
- Explorar catálogo y consultar el detalle de pasteles.
- Agregar productos al carrito y enviar pedidos.
- Diseñar un pastel personalizado y solicitar cotización.
- Solicitar y consultar citas de degustación.
- Consultar el estado de pedidos y cotizaciones.

### Repostero
- Dashboard con resumen de pasteles, pedidos nuevos y citas pendientes.
- Crear, editar y eliminar pasteles del catálogo.
- Subir una fotografía desde la galería o tomarla con la cámara.
- Consultar pedidos y actualizar sus estados.
- Revisar diseños personalizados y enviar cotizaciones.
- Confirmar o completar citas y configurar disponibilidad.

La aplicación no procesa pagos bancarios: el pedido se registra como solicitud para que cliente y repostero coordinen el pago.

## Requisitos

- Flutter compatible con Dart 3.8.1 o superior.
- Proyecto de Supabase configurado.
- Android Studio / Android SDK o Xcode para compilar en iOS.

## Configuración inicial

1. Abre la carpeta `Danhee-Movil`.
2. Completa el archivo `.env` con las credenciales publicables de tu proyecto Supabase:

```env
SUPABASE_URL=https://TU-PROYECTO.supabase.co
SUPABASE_ANON_KEY=TU_ANON_KEY
PERSIST_SESSION=true
```

Nunca coloques una clave `service_role` en la aplicación móvil.

3. En Supabase SQL Editor, ejecuta las migraciones en orden:

| Migración | Propósito |
|---|---|
| `001_create_tables.sql` | Tablas base. |
| `002_rls_policies.sql` | Políticas de acceso por usuario. |
| `003_storage_config.sql` | Buckets y políticas iniciales de Storage. |
| `004_handle_new_user.sql` | Creación automática de perfiles al registrarse. |
| `005_commerce_workflow.sql` | Carrito, pedidos, cotizaciones, disponibilidad y categorías. |
| `006_security_hardening.sql` | Endurecimiento de RLS, integridad y Storage. Obligatoria. |
| `007_seed_demo_data.sql` | Datos de prueba; solo desarrollo. |
| `008_demo_cake_images.sql` | Opcional; URLs de imágenes cargadas manualmente al bucket. |
| `009_fix_demo_accounts.sql` | Opcional; reparación de cuentas demo si presentan errores de acceso. |
| `010_api_grants.sql` | Grants para los roles de la API; ejecutar al final. |

Los reposteros nuevos quedan sin verificar y no aparecen en el catálogo público hasta que un administrador los verifique. Para probar los flujos, puedes utilizar las cuentas creadas por la migración 007. No ejecutes datos de demostración en producción.

4. Instala dependencias y ejecuta:

```shell
flutter pub get
flutter run
```

## Fotografías del catálogo

- En `Mi catálogo`, el repostero puede elegir **Galería** o **Tomar foto**.
- La app solicita permisos de cámara o fotos cuando se utiliza la función.
- La fotografía se limita a 5 MB y se sube al bucket `cake-images`.
- Se conserva la extensión y el tipo MIME del archivo.
- La URL pública de Supabase Storage se guarda en `cakes.image_url`; por eso la foto se muestra en el catálogo del cliente y en el detalle del pastel.
- Se incluyen diez imágenes locales en `assets/demo_cakes/`. Se utilizan como imágenes ilustrativas cuando un pastel no tiene fotografía remota y como galería de inspiración cuando el catálogo está vacío. No representan productos reales.

Android declara permisos de cámara y lectura de imágenes en `android/app/src/main/AndroidManifest.xml`. iOS declara los textos de uso de cámara y fototeca en `ios/Runner/Info.plist`.

## Estructura principal

- `lib/screens/`: pantallas de cliente y repostero.
- `lib/backend/services/`: servicios de Supabase y lógica comercial.
- `lib/backend/config/`: configuración de Supabase.
- `lib/providers/`: estado de autenticación.
- `lib/widgets/`: componentes reutilizables, incluidas las imágenes del catálogo.
- `backend/supabase/migrations/`: esquema, políticas y datos de prueba.
- `assets/demo_cakes/`: fotografías ilustrativas incluidas en la app.

## Compilación

Para generar un APK de depuración:

```shell
flutter build apk --debug
```

Para compilar una versión de publicación, crea tu propio keystore y configura `android/key.properties` localmente. No compartas ni subas el keystore ni sus contraseñas.

```shell
flutter build apk --release
```

## Validación

Antes de entregar o publicar, ejecuta:

```shell
flutter analyze
flutter test
```

Prueba ambos roles con dos cuentas diferentes y verifica el flujo completo: registro/inicio de sesión, publicación de foto, catálogo del cliente, pedido, cotización y cita. La sincronización de ambos lados depende de que Supabase esté configurado y de que las migraciones estén aplicadas.
