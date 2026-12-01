import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'backend/config/supabase_config.dart';
import 'backend/services/commerce_service.dart';
import 'config/app_theme.dart';
import 'config/routes.dart';
import 'providers/supabase_auth_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Inicializar Supabase (lee SUPABASE_URL y SUPABASE_ANON_KEY de .env)
    await SupabaseConfig.initialize();
  } catch (error) {
    // En lugar de cerrarse, la app explica qué configuración falta.
    runApp(ConfigErrorApp(message: '$error'));
    return;
  }

  // Modo de demostración: cada ejecución comienza en el formulario de login.
  // Se limpia la sesión persistida para evitar entrar directamente al Home
  // durante las pruebas con cuentas de demostración. En producción, elimina
  // este signOut para conservar la sesión del usuario entre aperturas.
  try {
    await SupabaseConfig.auth.signOut();
  } catch (_) {
    // Si no había sesión activa, se continúa normalmente.
  }

  final supabaseAuthProvider = SupabaseAuthProvider();
  await supabaseAuthProvider.initAuth();

  final router = createGoRouter(supabaseAuthProvider);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SupabaseAuthProvider>.value(
          value: supabaseAuthProvider,
        ),
        // Inyección de dependencias: las pantallas obtienen el servicio con
        // context.read<CommerceService>(), lo que permite sustituirlo en pruebas.
        Provider<CommerceService>(create: (_) => CommerceService()),
      ],
      child: DanheeApp(router: router),
    ),
  );
}

class DanheeApp extends StatelessWidget {
  final GoRouter router;

  const DanheeApp({required this.router, super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Danhee Cake',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}

/// Pantalla mostrada cuando falta la configuración de Supabase (.env).
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.settings_suggest_outlined,
                    color: AppColors.gold,
                    size: 56,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Falta configurar la aplicación',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.cream, fontSize: 22),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message.replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Copia .env.example como .env, completa SUPABASE_URL y SUPABASE_ANON_KEY y vuelve a compilar.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.text, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
