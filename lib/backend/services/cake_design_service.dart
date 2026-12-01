import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// Persistencia de diseños personalizados del cliente.
class CakeDesignService {
  final SupabaseClient _client = SupabaseConfig.client;

  Future<void> createDesign({
    required String clientId,
    required int tiers,
    required String shape,
    required String icing,
    required String decoration,
  }) async {
    await _client.from(SupabaseConfig.tableCakeDesigns).insert({
      'client_id': clientId,
      'sponge': 'Por definir con el repostero',
      'filling': 'Por definir con el repostero',
      'decoration': '$decoration | cobertura $icing',
      'size': '$tiers niveles | $shape',
      'notes': 'Diseño conceptual creado en el personalizador 3D DAN HEE.',
    });
  }
}
