import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../backend/services/commerce_service.dart';
import '../../config/app_theme.dart';
import '../../providers/supabase_auth_provider.dart';
import '../../utils/formatters.dart';
import '../../utils/order_status.dart';
import '../../widgets/common/app_nav.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late final CommerceService _service = context.read<CommerceService>();
  late final bool _baker = context.read<SupabaseAuthProvider>().isBaker;
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.myOrders(baker: _baker);
  }

  void _reload() => setState(() {
      _future = _service.myOrders(baker: _baker);
    });

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(describeError(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(leading: AppNav.back(context), actions: AppNav.actions(context), title: Text(_baker ? 'Pedidos recibidos' : 'Mis pedidos')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'No se pudieron cargar los pedidos: ${describeError(snapshot.error!)}',
              ),
            );
          }
          final rows = snapshot.data ?? [];
          if (rows.isEmpty) {
            return const Center(child: Text('Todavía no hay pedidos.'));
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: rows.length,
              itemBuilder: (context, i) => _orderCard(rows[i]),
            ),
          );
        },
      ),
    );
  }

  Widget _orderCard(Map<String, dynamic> order) {
    final items = (order['order_items'] as List?) ?? const [];
    final status = (order['status'] as String?) ?? 'requested';
    final nextStates = OrderStatus.nextFor(status);
    final who = _baker
        ? 'Cliente: ${(order['users'] as Map?)?['name'] ?? 'Cliente'}'
        : 'Taller: ${(order['baker_profiles'] as Map?)?['business_name'] ?? 'Repostero'}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${order['order_number'] ?? 'Pedido #${order['id']}'}',
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(Formatters.money(order['total'] as num)),
              ],
            ),
            const SizedBox(height: 6),
            Text(who),
            Text(
              'Estado: ${OrderStatus.label(status)}',
              style: const TextStyle(color: AppColors.gold),
            ),
            const Divider(),
            ...items.map(
              (it) => Text(
                '${it['quantity']} × ${it['item_name']}  ·  ${Formatters.money(it['unit_price'] as num)}',
              ),
            ),
            if (_baker && nextStates.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: nextStates
                    .map(
                      (next) => next == 'cancelled'
                          ? OutlinedButton(
                              onPressed: () => _run(
                                () => _service.updateOrderStatus(
                                  order['id'] as int,
                                  next,
                                ),
                              ),
                              child: const Text('Cancelar pedido'),
                            )
                          : ElevatedButton(
                              onPressed: () => _run(
                                () => _service.updateOrderStatus(
                                  order['id'] as int,
                                  next,
                                ),
                              ),
                              child: Text(OrderStatus.label(next)),
                            ),
                    )
                    .toList(),
              ),
            ],
            if (!_baker && OrderStatus.clientCanCancel(status)) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () =>
                    _run(() => _service.cancelOrder(order['id'] as int)),
                child: const Text('Cancelar pedido'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
