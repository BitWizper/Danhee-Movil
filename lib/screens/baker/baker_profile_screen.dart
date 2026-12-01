import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../backend/services/commerce_service.dart';
import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../utils/formatters.dart';

import '../../widgets/common/cake_image.dart';
/// Perfil público de un repostero, cargado desde Supabase.
class BakerProfileScreen extends StatefulWidget {
  const BakerProfileScreen({required this.bakerId, super.key});

  final String bakerId;

  @override
  State<BakerProfileScreen> createState() => _BakerProfileScreenState();
}

class _BakerProfileScreenState extends State<BakerProfileScreen> {
  late final CommerceService _service = context.read<CommerceService>();
  late final Future<_BakerData> _future;

  @override
  void initState() {
    super.initState();
    final id = int.tryParse(widget.bakerId);
    _future = id == null
        ? Future<_BakerData>.error(
            const ServiceException('Repostero no válido.'),
          )
        : _load(id);
  }

  Future<_BakerData> _load(int id) async {
    final profile = await _service.bakerProfile(id);
    final cakes = await _service.cakesOfBaker(id);
    return _BakerData(profile, cakes);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Perfil del Repostero')),
      body: FutureBuilder<_BakerData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            );
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(child: Text('No se encontró al repostero.'));
          }
          final profile = snapshot.data!.profile;
          final cakes = snapshot.data!.cakes;
          final rating = (profile['average_rating'] as num?)?.toDouble() ?? 0;
          final reviews = (profile['total_reviews'] as num?)?.toInt() ?? 0;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Center(
                child: CircleAvatar(
                  radius: 42,
                  backgroundColor: AppColors.surface2,
                  child: Icon(
                    Icons.storefront,
                    size: 40,
                    color: AppColors.gold,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '${profile['business_name']}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text('${profile['specialty']}'),
              const SizedBox(height: 6),
              Text('Ubicación: ${profile['location']}'),
              const SizedBox(height: 6),
              Text(
                reviews == 0
                    ? 'Aún sin reseñas'
                    : '★ ${rating.toStringAsFixed(1)} · $reviews reseñas',
                style: const TextStyle(color: AppColors.gold),
              ),
              if ((profile['bio'] as String?)?.isNotEmpty == true) ...[
                const SizedBox(height: 12),
                Text('${profile['bio']}'),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.push(
                  AppRoutes.appointmentWithBaker.replaceFirst(
                    ':id',
                    '${profile['id']}',
                  ),
                ),
                child: const Text('Agendar degustación'),
              ),
              const SizedBox(height: 24),
              const Text(
                'Sus pasteles',
                style: TextStyle(color: AppColors.cream, fontSize: 18),
              ),
              const SizedBox(height: 8),
              if (cakes.isEmpty) const Text('Todavía no publica pasteles.'),
              ...cakes.map(
                (cake) => Card(
                  child: ListTile(
                    leading: CakeImage(
                      url: cake['image_url'] as String?,
                      width: 56,
                      height: 56,
                      iconSize: 26,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    title: Text('${cake['name']}'),
                    trailing: Text(
                      Formatters.money(cake['price'] as num),
                      style: const TextStyle(color: AppColors.gold),
                    ),
                    onTap: () => context.push('/pastel/${cake['id']}'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BakerData {
  const _BakerData(this.profile, this.cakes);
  final Map<String, dynamic> profile;
  final List<Map<String, dynamic>> cakes;
}
