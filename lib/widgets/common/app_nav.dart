import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../providers/supabase_auth_provider.dart';

/// Navegación común de las barras superiores: regresar, ir al inicio y
/// cerrar sesión. Pensada para las pantallas del repostero, que se abren
/// desde el panel y antes no tenían cómo volver ni salir.
class AppNav {
  AppNav._();

  /// Inicio según el rol: panel para el repostero, Home para el cliente.
  static String homeRoute(BuildContext context) {
    final auth = context.read<SupabaseAuthProvider>();
    return auth.isBaker ? AppRoutes.bakerDashboard : AppRoutes.home;
  }

  /// Flecha de regreso: vuelve a la pantalla anterior o, si no hay historial
  /// (se llegó con `go`), al inicio del rol.
  static Widget back(BuildContext context) => IconButton(
    tooltip: 'Regresar',
    icon: const Icon(Icons.arrow_back),
    onPressed: () {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(homeRoute(context));
      }
    },
  );

  /// Botones de la derecha: inicio y (para el repostero) cerrar sesión.
  static List<Widget> actions(BuildContext context) {
    final auth = context.read<SupabaseAuthProvider>();
    return [
      IconButton(
        tooltip: auth.isBaker ? 'Panel' : 'Inicio',
        icon: const Icon(Icons.home_outlined),
        onPressed: () => context.go(homeRoute(context)),
      ),
      if (auth.isBaker)
        IconButton(
          tooltip: 'Cerrar sesión',
          icon: const Icon(Icons.logout),
          onPressed: () => confirmLogout(context),
        ),
    ];
  }

  /// Pide confirmación, cierra la sesión y vuelve al login.
  static Future<void> confirmLogout(BuildContext context) async {
    final auth = context.read<SupabaseAuthProvider>();
    final router = GoRouter.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bg,
        title: const Text('Cerrar sesión'),
        content: const Text('¿Seguro que quieres cerrar tu sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await auth.logout();
    router.go(AppRoutes.login);
  }
}
