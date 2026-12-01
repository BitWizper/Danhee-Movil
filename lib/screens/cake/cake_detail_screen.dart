import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../backend/services/commerce_service.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../providers/supabase_auth_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/cake_image.dart';

class CakeDetailScreen extends StatefulWidget {
  const CakeDetailScreen({required this.cakeId, super.key});

  final String cakeId;

  @override
  State<CakeDetailScreen> createState() => _CakeDetailScreenState();
}

class _CakeDetailScreenState extends State<CakeDetailScreen> {
  late final CommerceService _service = context.read<CommerceService>();
  late final Future<Map<String, dynamic>> _future;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    final id = int.tryParse(widget.cakeId);
    _future = id == null
        ? Future<Map<String, dynamic>>.error(
            const ServiceException('Pastel no válido.'),
          )
        : _service.cakeById(id);
  }

  Future<void> _addToCart(Map<String, dynamic> cake) async {
    final auth = context.read<SupabaseAuthProvider>();
    if (!auth.isAuthenticated) {
      final from = Uri.encodeComponent('/pastel/${widget.cakeId}');
      context.go('${AppRoutes.login}?from=$from');
      return;
    }
    if (!auth.isClient) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Solo los clientes pueden hacer pedidos.'),
        ),
      );
      return;
    }
    setState(() => _adding = true);
    try {
      await _service.addCartItem(
        cakeId: cake['id'] as int,
        bakerId: cake['baker_id'] as int,
        name: cake['name'] as String,
        price: (cake['price'] as num).toDouble(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Agregado al carrito.')));
      context.push(AppRoutes.cart);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(describeError(e))));
      }
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: AppColors.bg,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            ),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            backgroundColor: AppColors.bg,
            appBar: AppBar(title: const Text('Detalle del pastel')),
            body: const Center(child: Text('No se encontró el pastel.')),
          );
        }
        final cake = snapshot.data!;
        final baker = cake['baker_profiles'] as Map?;
        final category = cake['categories'] as Map?;
        final imageUrl = (cake['image_url'] as String?) ?? '';

        return Scaffold(
          backgroundColor: AppColors.bg,
          appBar: AppBar(title: const Text('Detalle del pastel')),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              CakeImage(
                url: imageUrl,
                categorySlug: category?['slug'] as String?,
                height: 240,
                width: double.infinity,
                iconSize: 90,
                borderRadius: BorderRadius.circular(18),
              ),
              const SizedBox(height: 20),
              Text(
                '${cake['name']}',
                style: const TextStyle(
                  color: AppColors.cream,
                  fontSize: 28,
                  fontFamily: 'Cormorant Garamond',
                ),
              ),
              Text(
                Formatters.money(cake['price'] as num),
                style: const TextStyle(color: AppColors.gold, fontSize: 22),
              ),
              const SizedBox(height: 12),
              Text('${cake['description'] ?? ''}'),
              const SizedBox(height: 10),
              InkWell(
                onTap: baker == null
                    ? null
                    : () => context.push('/repostero/${cake['baker_id']}'),
                child: Text(
                  'Elaborado por ${baker?['business_name'] ?? 'Repostero DAN HEE'}',
                  style: const TextStyle(color: AppColors.gold),
                ),
              ),
              Text('Categoría: ${category?['name'] ?? 'Especial'}'),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _adding ? null : () => _addToCart(cake),
                icon: const Icon(Icons.add_shopping_cart),
                label: Text(_adding ? 'Agregando...' : 'Agregar al carrito'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () =>
                    context.push('${AppRoutes.appointment}/${cake['baker_id']}'),
                child: const Text('Solicitar degustación'),
              ),
            ],
          ),
        );
      },
    );
  }
}
