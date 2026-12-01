import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../backend/services/commerce_service.dart';
import '../../config/app_theme.dart';
import '../../providers/supabase_auth_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/app_nav.dart';

class QuotesScreen extends StatefulWidget {
  const QuotesScreen({super.key});
  @override
  State<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends State<QuotesScreen> {
  late final CommerceService _service = context.read<CommerceService>();
  late Future<List<Map<String, dynamic>>> _future;
  late final bool _baker = context.read<SupabaseAuthProvider>().isBaker;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => _future = _baker
      ? _service.pendingDesignQuotes()
      : _service.myDesignQuotes();
  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bg,
    appBar: AppBar(
      leading: AppNav.back(context),
      actions: AppNav.actions(context),
      title: Text(_baker ? 'Solicitudes de cotización' : 'Mis cotizaciones'),
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done)
          return const Center(
            child: CircularProgressIndicator(color: AppColors.gold),
          );
        if (snapshot.hasError)
          return Center(
            child: Text(
              'No se pudieron cargar: ${describeError(snapshot.error!)}',
            ),
          );
        final rows = snapshot.data ?? [];
        if (rows.isEmpty)
          return Center(
            child: Text(
              _baker
                  ? 'No hay diseños por cotizar.'
                  : 'Todavía no has solicitado cotizaciones.',
            ),
          );
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: rows.length,
            itemBuilder: (context, index) {
              final design = rows[index];
              final toppings = (design['toppings'] as List? ?? []).join(', ');
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Diseño #${design['id']}',
                        style: const TextStyle(
                          color: AppColors.gold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${design['tiers']} niveles · ${design['shape']} · ${design['icing']}',
                      ),
                      Text(
                        'Bizcocho: ${design['sponge']} · Relleno: ${design['filling']}',
                      ),
                      Text(
                        'Textura: ${design['texture']} · Detalles: $toppings',
                      ),
                      if (design['users'] != null)
                        Text('Cliente: ${design['users']['name']}'),
                      Text('Estado: ${design['quote_status']}'),
                      if (_baker && design['quote_status'] == 'requested')
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: () => _quote(design),
                            child: const Text('Enviar cotización'),
                          ),
                        ),
                      if (!_baker && design['quote_status'] == 'quoted') ...[
                        const SizedBox(height: 8),
                        Text(
                          'Precio final: ${Formatters.money(design['quoted_price'] as num)}',
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontSize: 19,
                          ),
                        ),
                        if ((design['notes'] as String?)?.isNotEmpty == true)
                          Text('Nota del repostero: ${design['notes']}'),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: () => _accept(design),
                            child: const Text('Aceptar cotización'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    ),
  );

  Future<void> _quote(Map<String, dynamic> design) async {
    final price = TextEditingController(
      text: (design['estimated_price'] ?? 0).toString(),
    );
    final notes = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Cotizar diseño'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Estimación del cliente: ${Formatters.money((design['estimated_price'] ?? 0) as num)}',
            ),
            TextField(
              controller: price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Precio final MXN'),
            ),
            TextField(
              controller: notes,
              decoration: const InputDecoration(
                labelText: 'Notas para el cliente',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
    if (accepted == true) {
      try {
        await _service.sendQuote(
          designId: design['id'] as int,
          price: double.tryParse(price.text.trim().replaceAll(',', '.')) ?? 0,
          notes: notes.text,
        );
        await _refresh();
      } catch (error) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('No se pudo enviar: ${describeError(error)}'),
            ),
          );
      }
    }
    price.dispose();
    notes.dispose();
  }

  Future<void> _accept(Map<String, dynamic> design) async {
    try {
      await _service.acceptQuote(design);
      await _refresh();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cotización aceptada y agregada al carrito.'),
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo aceptar: ${describeError(error)}'),
          ),
        );
    }
  }
}
