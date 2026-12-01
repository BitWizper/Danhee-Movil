import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../providers/supabase_auth_provider.dart';
import '../../widgets/common/app_nav.dart';

/// Panel de inicio del repostero.
class BakerDashboardScreen extends StatelessWidget {
  const BakerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SupabaseAuthProvider>().user;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Panel de repostero'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => AppNav.confirmLogout(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            'Hola, ${user?.name ?? 'repostero'}',
            style: const TextStyle(
              color: AppColors.cream,
              fontSize: 28,
              fontFamily: 'Cormorant Garamond',
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Administra tu taller, tus pedidos y las experiencias de degustación.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 22),
          _tile(
            context,
            Icons.cake_outlined,
            'Mi catálogo',
            'Publica, edita y elimina tus pasteles',
            AppRoutes.bakerCatalog,
          ),
          _tile(
            context,
            Icons.receipt_long_outlined,
            'Pedidos recibidos',
            'Actualiza el estado de cada pedido',
            AppRoutes.orders,
          ),
          _tile(
            context,
            Icons.design_services_outlined,
            'Cotizaciones de diseños',
            'Revisa diseños 3D y envía precios',
            AppRoutes.quotes,
          ),
          _tile(
            context,
            Icons.event_available_outlined,
            'Degustaciones',
            'Confirma o completa citas',
            AppRoutes.myAppointments,
          ),
          _tile(
            context,
            Icons.schedule_outlined,
            'Disponibilidad',
            'Configura tus días y horarios',
            AppRoutes.bakerAvailability,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => AppNav.confirmLogout(context),
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }

  // push (no go) conserva la pila: el botón "atrás" vuelve al panel.
  Widget _tile(
    BuildContext c,
    IconData icon,
    String title,
    String subtitle,
    String route,
  ) => Card(
    child: ListTile(
      leading: Icon(icon, color: AppColors.gold, size: 28),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
      onTap: () => GoRouter.of(c).push(route),
    ),
  );
}
