import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../backend/services/commerce_service.dart';
import '../../config/app_theme.dart';
import '../../utils/formatters.dart';

class AppointmentScreen extends StatefulWidget {
  const AppointmentScreen({this.bakerId, super.key});

  final String? bakerId;

  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends State<AppointmentScreen> {
  late final CommerceService _service = context.read<CommerceService>();
  final _notes = TextEditingController();

  List<Map<String, dynamic>> _bakers = [];
  int? _baker;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  List<String> _slots = [];
  String? _slot;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _init() async {
    try {
      _bakers = await _service.availableBakers();
      final requested = widget.bakerId == null
          ? null
          : int.tryParse(widget.bakerId!);
      final exists = _bakers.any((b) => b['id'] == requested);
      _baker = exists
          ? requested
          : (_bakers.isEmpty ? null : _bakers.first['id'] as int);
      if (_baker != null) await _loadSlots();
    } catch (e) {
      _message(describeError(e));
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadSlots() async {
    final baker = _baker;
    if (baker == null) return;
    try {
      _slots = await _service.availableSlots(baker, _date);
    } catch (e) {
      _slots = [];
      _message(describeError(e));
    }
    _slot = _slots.isEmpty ? null : _slots.first;
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      await _service.requestTasting(
        bakerId: _baker!,
        date: _date,
        time: _slot!,
        notes: _notes.text,
      );
      _message('Solicitud enviada. El repostero debe confirmarla.');
      await _loadSlots();
    } catch (e) {
      _message('No se pudo reservar: ${describeError(e)}');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Degustación y cita')),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            )
          : _bakers.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Todavía no hay reposteros verificados con horarios disponibles.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Agenda una degustación',
                  style: TextStyle(fontSize: 26, color: AppColors.cream),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Elige un repostero, fecha y horario disponible para conocer sabores y opciones.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 22),
                DropdownButtonFormField<int>(
                  key: ValueKey('baker-$_baker'),
                  initialValue: _baker,
                  decoration: const InputDecoration(labelText: 'Repostero'),
                  items: _bakers
                      .map(
                        (b) => DropdownMenuItem<int>(
                          value: b['id'] as int,
                          child: Text(
                            '${b['business_name']} · ${b['location']}',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) async {
                    setState(() => _baker = v);
                    await _loadSlots();
                    if (mounted) setState(() {});
                  },
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      firstDate: DateTime.now().add(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 180)),
                      initialDate: _date,
                    );
                    if (picked != null) {
                      setState(() => _date = picked);
                      await _loadSlots();
                      if (mounted) setState(() {});
                    }
                  },
                  icon: const Icon(Icons.calendar_month),
                  label: Text(Formatters.date(_date)),
                ),
                const SizedBox(height: 16),
                if (_slots.isEmpty)
                  const Text(
                    'No hay horarios disponibles para esta fecha. Prueba otro día o consulta al repostero.',
                    style: TextStyle(color: AppColors.warning),
                  )
                else
                  DropdownButtonFormField<String>(
                    key: ValueKey(
                      'slot-$_baker-${_date.toIso8601String()}-${_slots.length}',
                    ),
                    initialValue: _slot,
                    decoration: const InputDecoration(
                      labelText: 'Horario disponible',
                    ),
                    items: _slots
                        .map(
                          (s) => DropdownMenuItem<String>(
                            value: s,
                            child: Text(s),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _slot = v),
                  ),
                const SizedBox(height: 16),
                TextField(
                  controller: _notes,
                  maxLines: 3,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: '¿Qué te gustaría probar o consultar?',
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _saving || _baker == null || _slot == null
                      ? null
                      : _submit,
                  child: Text(
                    _saving ? 'Enviando...' : 'Solicitar degustación',
                  ),
                ),
              ],
            ),
    );
  }
}
