import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/review.dart';

/// Servicio de gestión de reseñas
class ReviewService {
  SupabaseClient get _client => SupabaseConfig.client;

  /// Obtener reseñas de un baker
  Future<List<Review>> getReviewsByBaker(int bakerId) async {
    final response = await _client
        .from(SupabaseConfig.tableReviews)
        .select()
        .eq('baker_id', bakerId)
        .order('created_at', ascending: false);

    return (response as List).map((e) => Review.fromJson(e)).toList();
  }

  /// Obtener reseñas de un cliente
  Future<List<Review>> getReviewsByClient(String clientId) async {
    final response = await _client
        .from(SupabaseConfig.tableReviews)
        .select()
        .eq('client_id', clientId)
        .order('created_at', ascending: false);

    return (response as List).map((e) => Review.fromJson(e)).toList();
  }

  /// Crear reseña
  Future<Review> createReview({
    required String clientId,
    required int bakerId,
    required double rating,
    String? comment,
  }) async {
    final response = await _client
        .from(SupabaseConfig.tableReviews)
        .insert({
          'client_id': clientId,
          'baker_id': bakerId,
          'rating': rating,
          'comment': comment,
        })
        .select()
        .single();

    // El promedio del repostero lo recalcula el trigger refresh_baker_rating (migración 006).

    return Review.fromJson(response);
  }

  /// Eliminar reseña
  Future<void> deleteReview(int id) async {
    // El trigger refresh_baker_rating recalcula el promedio al borrar.
    await _client.from(SupabaseConfig.tableReviews).delete().eq('id', id);
  }
}
