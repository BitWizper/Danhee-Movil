import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../backend/services/commerce_service.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/cake_image.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late final CommerceService _service = context.read<CommerceService>();
  late Future<List<Map<String, dynamic>>> _future;
  final _address = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _eventDate;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future = _service.cart();
  }

  @override
  void dispose() {
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _reload() => setState(() {
      _future = _service.cart();
    });

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _change(Map<String, dynamic> item, int delta) async {
    try {
      await _service.updateCartQuantity(
        item['id'] as int,
        (item['quantity'] as int) + delta,
      );
      _reload();
    } catch (e) {
      _message(describeError(e));
    }
  }

  Future<void> _remove(Map<String, dynamic> item) async {
    try {
      await _service.removeCartItem(item['id'] as int);
      _reload();
    } catch (e) {
      _message(describeError(e));
    }
  }

  Future<void> _placeOrder() async {
    setState(() => _busy = true);
    try {
      await _service.placeOrder(
        eventDate: _eventDate,
        address: _address.text.trim(),
        notes: _notes.text.trim(),
      );
      _message('Solicitud de pedido enviada al repostero.');
      _reload();
      if (mounted) context.push(AppRoutes.orders);
    } catch (e) {
      _message(describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Tu selección')),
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
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Tu carrito está vacío. Diseña un pastel o explora el catálogo.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.push(AppRoutes.explore),
                      child: const Text('Explorar catálogo'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => context.push(AppRoutes.cakeDesigner),
                      child: const Text('Diseñar mi pastel'),
                    ),
                  ],
                ),
              ),
            );
          }
          final total = items.fold<double>(
            0,
            (sum, e) =>
                sum +
                (e['unit_price'] as num).toDouble() * (e['quantity'] as int),
          );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ...items.map(
                (e) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        CakeImage(
                          url: e['image_url'] as String?,
                          width: 64,
                          height: 64,
                          iconSize: 30,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${e['item_name']}',
                                style: const TextStyle(color: AppColors.cream),
                              ),
                              Text(
                                '${Formatters.money(e['unit_price'] as num)} c/u',
                                style: const TextStyle(color: AppColors.muted),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () => _change(e, -1),
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                  ),
                                  Text('${e['quantity']}'),
                                  IconButton(
                                    onPressed: () => _change(e, 1),
                                    icon: const Icon(Icons.add_circle_outline),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Text(
                          Formatters.money(
                            (e['unit_price'] as num) * (e['quantity'] as int),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _remove(e),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.rose,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _address,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Dirección de entrega (si aplica)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notes,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Detalles del evento / notas',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 730)),
                    initialDate: DateTime.now().add(const Duration(days: 30)),
                  );
                  if (picked != null) setState(() => _eventDate = picked);
                },
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  _eventDate == null
                      ? 'Fecha del evento (opcional)'
                      : 'Evento: ${Formatters.date(_eventDate!)}',
                ),
              ),
              const Divider(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total estimado',
                    style: TextStyle(color: AppColors.cream, fontSize: 18),
                  ),
                  Text(
                    Formatters.money(total),
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'El pedido se enviará como solicitud. No se realizará ningún cobro desde esta versión.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _busy ? null : _placeOrder,
                child: Text(_busy ? 'Enviando...' : 'Solicitar pedido'),
              ),
            ],
          );
        },
      ),
    );
  }
}
