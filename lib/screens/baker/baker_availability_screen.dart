import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../backend/services/commerce_service.dart';
import '../../config/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/app_nav.dart';

class BakerAvailabilityScreen extends StatefulWidget {
  const BakerAvailabilityScreen({super.key});

  @override
  State<BakerAvailabilityScreen> createState() =>
      _BakerAvailabilityScreenState();
}

class _BakerAvailabilityScreenState extends State<BakerAvailabilityScreen> {
  late final CommerceService _service = context.read<CommerceService>();
  static const _days = [
    'Domingo',
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
  ];
  static const _slots = [
    '09:00',
    '10:00',
    '11:00',
    '12:00',
    '13:00',
    '15:00',
    '16:00',
    '17:00',
  ];

  int _day = 1;
  String _time = '10:00';
  List<Map<String, dynamic>> _rows = [];
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _load() async {
    try {
      _rows = await _service.myAvailability();
    } catch (e) {
      _message(describeError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _add() async {
    try {
      await _service.addAvailability(weekday: _day, time: _time);
      await _load();
    } catch (e) {
      _message(describeError(e));
    }
  }

  Future<void> _remove(int id) async {
    try {
      await _service.removeAvailability(id);
      await _load();
    } catch (e) {
      _message(describeError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(leading: AppNav.back(context), actions: AppNav.actions(context), title: const Text('Disponibilidad para degustaciones')),
      body: _busy
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Define los días y horarios en los que puedes recibir clientes.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _day,
                  decoration: const InputDecoration(labelText: 'Día'),
                  items: List.generate(
                    7,
                    (i) =>
                        DropdownMenuItem<int>(value: i, child: Text(_days[i])),
                  ),
                  onChanged: (v) => setState(() => _day = v ?? 1),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _time,
                  decoration: const InputDecoration(labelText: 'Horario'),
                  items: _slots
                      .map(
                        (t) =>
                            DropdownMenuItem<String>(value: t, child: Text(t)),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _time = v ?? '10:00'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _add,
                  child: const Text('Agregar horario'),
                ),
                const Divider(height: 32),
                const Text(
                  'Horarios publicados',
                  style: TextStyle(color: AppColors.cream, fontSize: 18),
                ),
                if (_rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('Aún no has publicado horarios.'),
                  ),
                ..._rows.map(
                  (r) => Card(
                    child: ListTile(
                      title: Text(
                        '${_days[(r['weekday'] as num).toInt()]} · ${Formatters.time('${r['time_slot']}')}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.rose,
                        ),
                        onPressed: () => _remove((r['id'] as num).toInt()),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
