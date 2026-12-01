import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../backend/services/commerce_service.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../providers/supabase_auth_provider.dart';
import '../../widgets/common/app_nav.dart';

class BakerDashboardScreen extends StatefulWidget {
  const BakerDashboardScreen({super.key});

  @override
  State<BakerDashboardScreen> createState() => _BakerDashboardScreenState();
}

class _BakerDashboardScreenState extends State<BakerDashboardScreen> {
  late final CommerceService _service = context.read<CommerceService>();
  late Future<_BakerSummary> _summary = _loadSummary();

  Future<_BakerSummary> _loadSummary() async {
    final results = await Future.wait([
      _service.bakerCakes(),
      _service.myOrders(baker: true),
      _service.appointments(baker: true),
    ]);
    final cakes = results[0] as List<Map<String, dynamic>>;
    final orders = results[1] as List<Map<String, dynamic>>;
    final appointments = results[2] as List<Map<String, dynamic>>;
    return _BakerSummary(
      cakes: cakes.length,
      orders: orders.length,
      pendingOrders: orders.where((o) => o['status'] == 'requested').length,
      pendingAppointments:
          appointments.where((a) => a['status'] == 'pending').length,
    );
  }

  Future<void> _refresh() async {
    setState(() => _summary = _loadSummary());
    await _summary;
  }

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
            tooltip: 'Actualizar información',
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => AppNav.confirmLogout(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [Color(0xFF3A2921), Color(0xFF17110E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: AppColors.goldDim.withValues(alpha: .6)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('TU TALLER, EN UN SOLO LUGAR',
                          style: TextStyle(color: AppColors.gold, fontSize: 10, letterSpacing: 1.4)),
                        const SizedBox(height: 8),
                        Text('¡Hola, ${user?.name ?? 'repostero'}!',
                          style: const TextStyle(color: AppColors.cream, fontSize: 27, fontFamily: 'Cormorant Garamond')),
                        const SizedBox(height: 6),
                        const Text('Organiza tus creaciones, pedidos y citas desde aquí.',
                          style: TextStyle(color: AppColors.muted, height: 1.4)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  const CircleAvatar(
                    radius: 31,
                    backgroundColor: Color(0xFF57402C),
                    child: Icon(Icons.cake_rounded, color: AppColors.gold, size: 34),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                const Expanded(child: Text('Resumen de tu negocio',
                  style: TextStyle(color: AppColors.cream, fontSize: 19, fontWeight: FontWeight.w600))),
                TextButton.icon(onPressed: _refresh,
                  icon: const Icon(Icons.sync, size: 16), label: const Text('Actualizar')),
              ],
            ),
            const SizedBox(height: 10),
            FutureBuilder<_BakerSummary>(
              future: _summary,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
                  );
                }
                if (snapshot.hasError) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Text('No pudimos cargar el resumen.'),
                          const SizedBox(height: 8),
                          TextButton(onPressed: _refresh, child: const Text('Reintentar')),
                        ],
                      ),
                    ),
                  );
                }
                final data = snapshot.data!;
                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.65,
                  children: [
                    _MetricCard(icon: Icons.cake_outlined, label: 'Pasteles publicados', value: '${data.cakes}'),
                    _MetricCard(icon: Icons.receipt_long_outlined, label: 'Pedidos recibidos', value: '${data.orders}'),
                    _MetricCard(icon: Icons.notifications_active_outlined, label: 'Pedidos nuevos', value: '${data.pendingOrders}', highlight: data.pendingOrders > 0),
                    _MetricCard(icon: Icons.event_available_outlined, label: 'Citas pendientes', value: '${data.pendingAppointments}', highlight: data.pendingAppointments > 0),
                  ],
                );
              },
            ),
            const SizedBox(height: 26),
            const Text('Administrar mi negocio',
              style: TextStyle(color: AppColors.cream, fontSize: 19, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            _ActionTile(
              icon: Icons.storefront_outlined,
              title: 'Mi catálogo',
              subtitle: 'Sube fotos, publica y edita tus pasteles',
              tag: 'VITRINA',
              onTap: () => context.push(AppRoutes.bakerCatalog),
            ),
            _ActionTile(
              icon: Icons.receipt_long_outlined,
              title: 'Pedidos recibidos',
              subtitle: 'Consulta solicitudes y actualiza su estado',
              onTap: () => context.push(AppRoutes.orders),
            ),
            _ActionTile(
              icon: Icons.design_services_outlined,
              title: 'Cotizaciones de diseños',
              subtitle: 'Revisa diseños personalizados y envía precios',
              onTap: () => context.push(AppRoutes.quotes),
            ),
            _ActionTile(
              icon: Icons.event_available_outlined,
              title: 'Agenda de degustaciones',
              subtitle: 'Confirma, completa o cancela citas',
              onTap: () => context.push(AppRoutes.myAppointments),
            ),
            _ActionTile(
              icon: Icons.schedule_outlined,
              title: 'Disponibilidad',
              subtitle: 'Configura los días y horarios de atención',
              onTap: () => context.push(AppRoutes.bakerAvailability),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () => AppNav.confirmLogout(context),
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BakerSummary {
  const _BakerSummary({
    required this.cakes,
    required this.orders,
    required this.pendingOrders,
    required this.pendingAppointments,
  });
  final int cakes;
  final int orders;
  final int pendingOrders;
  final int pendingAppointments;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: highlight ? AppColors.goldDim : AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(icon, color: highlight ? AppColors.gold : AppColors.muted, size: 21),
        Text(value, style: const TextStyle(color: AppColors.cream, fontSize: 23, fontWeight: FontWeight.bold)),
        Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.muted, fontSize: 11)),
      ],
    ),
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.tag,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? tag;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.gold.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icon, color: AppColors.gold),
      ),
      title: Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
          if (tag != null)
            const Text('VITRINA', style: TextStyle(color: AppColors.gold, fontSize: 9, letterSpacing: 1)),
        ],
      ),
      subtitle: Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
      onTap: onTap,
    ),
  );
}
