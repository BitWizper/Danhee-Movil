import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../backend/services/commerce_service.dart';
import '../../config/app_theme.dart';
import '../../providers/supabase_auth_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/app_nav.dart';

class MyAppointmentsScreen extends StatefulWidget {
  const MyAppointmentsScreen({super.key});

  @override
  State<MyAppointmentsScreen> createState() => _MyAppointmentsScreenState();
}

class _MyAppointmentsScreenState extends State<MyAppointmentsScreen> {
  static const _statusLabels = {
    'pending': 'Pendiente',
    'confirmed': 'Confirmada',
    'completed': 'Completada',
    'cancelled': 'Cancelada',
  };

  late final CommerceService _service = context.read<CommerceService>();
  late final bool _baker = context.read<SupabaseAuthProvider>().isBaker;
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.appointments(baker: _baker);
  }

  void _reload() =>
      setState(() {
      _future = _service.appointments(baker: _baker);
    });

  Future<void> _update(int id, String status) async {
    try {
      await _service.updateAppointment(id, status);
      _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(describeError(e))));
      }
    }
  }

  List<PopupMenuEntry<String>> _actions(String status) {
    if (status == 'cancelled' || status == 'completed') return const [];
    if (_baker) {
      return [
        if (status == 'pending')
          const PopupMenuItem(value: 'confirmed', child: Text('Confirmar')),
        if (status == 'confirmed')
          const PopupMenuItem(value: 'completed', child: Text('Completar')),
        const PopupMenuItem(value: 'cancelled', child: Text('Cancelar')),
      ];
    }
    return const [
      PopupMenuItem(value: 'cancelled', child: Text('Cancelar solicitud')),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        leading: AppNav.back(context),
        actions: AppNav.actions(context),
        title: Text(_baker ? 'Agenda de degustaciones' : 'Mis degustaciones'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            );
          }
          if (snapshot.hasError) {
            return Center(child: Text(describeError(snapshot.error!)));
          }
          final rows = snapshot.data ?? [];
          if (rows.isEmpty) {
            return const Center(
              child: Text('Todavía no tienes degustaciones agendadas.'),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final a = rows[i];
                final status = (a['status'] as String?) ?? 'pending';
                final date = DateTime.tryParse('${a['date']}');
                final who = _baker
                    ? ((a['users'] as Map?)?['name'] ?? 'Cliente')
                    : ((a['baker_profiles'] as Map?)?['business_name'] ??
                          'Repostero');
                final actions = _actions(status);
                return Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.event_available,
                      color: AppColors.gold,
                    ),
                    title: Text('$who'),
                    subtitle: Text(
                      '${date == null ? '' : Formatters.date(date)} · ${Formatters.time('${a['time_slot']}')}\n'
                      'Estado: ${_statusLabels[status] ?? status}\n'
                      '${a['notes'] ?? ''}',
                    ),
                    isThreeLine: true,
                    trailing: actions.isEmpty
                        ? null
                        : PopupMenuButton<String>(
                            onSelected: (v) => _update(a['id'] as int, v),
                            itemBuilder: (_) => actions,
                          ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
