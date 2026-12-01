# Danhee Cake

Aplicación Flutter para explorar pasteles, gestionar un carrito y solicitar citas con reposteros. Por ahora los flujos principales funcionan con repositorios de demostración locales; no necesitan un backend.

## Requisitos

- Flutter compatible con Dart 3.8.1 o superior.
- Dependencias instaladas con `flutter pub get`.

## Ejecutar

```shell
flutter pub get
flutter run
```

La app muestra datos locales de pasteles, carrito y citas. Las cuentas disponibles son:

| Rol | Correo | Contraseña |
|---|---|---|
| Cliente | `cliente@danhee.test` | `cliente123` |
| Repostero | `repostero@danhee.test` | `repostero123` |

También se pueden crear cuentas desde la pantalla de registro. La sesión se conserva en almacenamiento seguro.

## Organización

- `lib/screens/`: pantallas y flujos de interfaz.
- `lib/providers/`: estado de autenticación y carrito.
- `lib/repositories/`: contratos de acceso a datos y sus implementaciones mock.
- `lib/api/api_service.dart`: cliente HTTP para futuras implementaciones remotas.
- `lib/config/api_config.dart`: URL base y endpoints del backend.

Los contratos `CakeRepository`, `CartRepository`, `AppointmentRepository` y `AuthRepository` separan las pantallas de la fuente de datos. Los providers/pantallas usan los mocks por defecto. Cuando esté disponible el backend, se puede implementar cada contrato usando `ApiService` e inyectar esas implementaciones sin cambiar las pantallas.

## Validación

```shell
flutter analyze --no-pub
flutter test --no-pub
```

## Firebase, permisos y seguridad

La app inicia con autenticación demo local. `FirebaseAuthRepository` es una
implementación opcional: configura Firebase con FlutterFire fuera del código
fuente y pásala a `AuthProvider(repository: ...)` después de inicializar Firebase.
No se incluyen archivos de configuración Firebase ni credenciales. Para autorizar
reposteros, inyecta un `bakerRoleProvisioner` respaldado por un servicio confiable;
la app solo acepta el rol desde claims de Firebase y no debe asignarlo localmente.

El registro valida correo, contraseña (12-128 caracteres, mayúscula, minúscula,
número y símbolo) y confirmación. Los tokens se almacenan mediante almacenamiento
seguro; cerrar sesión elimina la sesión, los datos locales del usuario, el carrito
demo y la caché de imágenes. Cámara e imágenes requieren permiso en tiempo de
ejecución; Android e iOS incluyen sus declaraciones y textos de uso.

La única URL configurada por defecto es `http://localhost:4000/api`, destinada al
desarrollo y centralizada en `lib/config/api_config.dart`. Se puede sustituir al
compilar con `--dart-define=API_BASE_URL=https://tu-api`; usa HTTPS en producción.
No guardes secretos ni claves privadas en la app móvil.

## Versionado

`pubspec.yaml` usa el formato `MAJOR.MINOR.PATCH+BUILD`; ahora está en `1.0.0+1`.
Incrementa MAJOR para cambios incompatibles, MINOR para funcionalidades compatibles
y PATCH para correcciones compatibles. Aumenta BUILD en cada binario distribuido;
Android lo utiliza como `versionCode`, que debe ser siempre mayor que el anterior.
Usa tags Git como `v1.0.0` para identificar las liberaciones.

## Firma y compilación Android

Desde la raíz del repositorio, genera una llave de publicación con `keytool`:

```shell
keytool -genkeypair -v -keystore android/app/upload-keystore.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
```

`keytool` solicitará las contraseñas y los datos del certificado. Después crea
`android/key.properties` localmente con este contenido y reemplaza los valores de
ejemplo por los datos que hayas elegido:

```properties
storePassword=REEMPLAZAR
keyPassword=REEMPLAZAR
keyAlias=upload
storeFile=app/upload-keystore.jks
```

No subas `android/key.properties`, `*.jks` ni `*.keystore` a GitHub. Conserva una
copia de respaldo segura de la llave y sus contraseñas: son necesarias para firmar
futuras actualizaciones de la misma app. Los builds debug no necesitan estos archivos;
los builds release se detienen con un error claro si faltan.

Con `android/key.properties` y la llave en su ruta, ejecuta uno de estos comandos:

```shell
flutter build appbundle --release
flutter build apk --release
```

El App Bundle queda en `build/app/outputs/bundle/release/app-release.aab` y el APK
en `build/app/outputs/flutter-apk/app-release.apk`. El AAB está destinado a Google
Play; el APK se puede instalar directamente para pruebas o distribución controlada.

## Distribución y conexión del backend

Para distribuir una versión, sube el código y un tag como `v1.0.0` a
[BitWizper/Danhee-Movil](https://github.com/BitWizper/Danhee-Movil), crea una GitHub
Release desde ese tag y adjunta el AAB o APK firmado. Como alternativa para pruebas
internas, comparte el APK mediante una carpeta compartida con acceso restringido.
Distribuye únicamente los artefactos compilados; nunca la llave ni `key.properties`.

La conexión real del backend queda desacoplada: su URL se configura mediante
`API_BASE_URL` en `lib/config/api_config.dart` (por ejemplo,
`--dart-define=API_BASE_URL=https://tu-api`). Los contratos e implementaciones de
datos están en `lib/repositories/`; ahí se conectará el backend real mediante
`ApiService`, sin cambiar ahora la lógica mock ni la base de datos.

## Configuración de Supabase y registro

1. Copia `.env.example` como `.env` y completa `SUPABASE_URL` y `SUPABASE_ANON_KEY` con la clave publicable/anon de tu propio proyecto. Nunca coloques una `service_role` en la app móvil.
2. Ejecuta las migraciones SQL en orden: `001_create_tables.sql`, `002_rls_policies.sql`, `003_storage_config.sql` (si aplica) y `004_handle_new_user.sql`.
3. La migración `004` crea el registro de `users` y, para el rol repostero, su fila en `baker_profiles`. Los reposteros nuevos quedan con `is_verified = false`.
4. En Supabase Auth configura si exigirás confirmación de correo. La app contempla los dos casos: sesión inmediata o confirmación antes del primer inicio de sesión.

## Personalizador 3D

La ruta `/disenador` muestra un pastel procedural Three.js dentro de un WebView. Permite cambiar niveles, forma, cobertura y decoración, girar la vista con el dedo y guardar la configuración en `cake_designs`. Requiere conexión a internet para cargar Three.js desde jsDelivr. Es una previsualización conceptual; no calcula cotizaciones ni sustituye la aprobación del repostero.

Para compilar después de incorporar dependencias: `flutter pub get`.

## DAN HEE — flujo comercial integrado (migración 005)

Esta versión conecta catálogo, personalizador 3D, cotizaciones, carrito, pedidos y degustaciones con Supabase. No integra pagos ni captura datos bancarios: el pedido se registra como solicitud y el cliente coordina el pago directamente con el repostero fuera de la app.

### Configuración

1. Copia `.env.example` a `.env` y completa `SUPABASE_URL` y `SUPABASE_ANON_KEY`.
2. Ejecuta las migraciones en orden `001` a `005` desde Supabase SQL Editor.
3. Para mostrar a un repostero en el catálogo, un administrador debe aprobar su perfil: `update public.baker_profiles set is_verified = true where user_id = 'UUID_DEL_REPOSTERO';`.
4. Los horarios iniciales de degustación se crean automáticamente para los perfiles existentes y los nuevos. Cada repostero puede modificarlos desde **Disponibilidad**.
5. Ejecuta `flutter pub get`, `flutter analyze`, `flutter test` y `flutter run`.

### Flujo de cliente

- Explorar muestra pasteles de reposteros aprobados y permite agregarlos al carrito.
- El personalizador guarda la configuración 3D y envía una solicitud de cotización. La cifra mostrada es una estimación, no una oferta vinculante.
- El repostero responde desde **Cotizaciones** con su precio final. El cliente acepta y el diseño se agrega al carrito.
- El carrito permite cambiar cantidades y enviar una solicitud de pedido. La función SQL valida que todos los artículos pertenezcan al mismo repostero, calcula el subtotal en servidor, crea la orden y sus partidas y vacía el carrito.
- **Mis pedidos** muestra el avance: solicitud, aceptado, preparación, listo, entregado o cancelado.
- **Agendar degustación** consulta los horarios del repostero y evita reservar un horario ocupado.

### Flujo de repostero

- **Mi catálogo** permite crear, editar y eliminar pasteles.
- **Cotizaciones** permite revisar diseños pendientes y responder con un precio final.
- **Pedidos recibidos** permite actualizar el estado del pedido.
- **Degustaciones** permite confirmar, completar o cancelar solicitudes.
- **Disponibilidad** permite publicar y eliminar horarios.

### Consideraciones

- No se realizan cobros desde esta versión. El botón de carrito crea una solicitud comercial, no un pago.
- El precio dinámico del diseñador es orientativo y se calcula localmente por niveles, forma, cobertura, textura y extras. El precio que se convierte en pedido es el que establece el repostero al cotizar.
- El personalizador 3D usa Three.js cargado desde CDN dentro de WebView; el dispositivo necesita conexión a internet para descargar la librería.
- El catálogo público solo muestra talleres con `is_verified = true`.
- Los pedidos del carrito se separan por repostero: una orden solo puede pertenecer a un taller. Si el carrito contiene productos de varios talleres, la función SQL lo informa y se debe completar un pedido por taller.
