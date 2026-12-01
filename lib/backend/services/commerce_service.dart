import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

typedef JsonMap = Map<String, dynamic>;

/// Error de validación o de regla de negocio con un mensaje apto para el usuario.
class ServiceException implements Exception {
  const ServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Convierte cualquier error en un mensaje comprensible y sin detalles internos.
String describeError(Object error) {
  if (kDebugMode) debugPrint('[DanHee] $error');
  if (error is ServiceException) return error.message;
  if (error is AuthException) return error.message;
  if (error is PostgrestException) {
    switch (error.code) {
      case '42501':
        return 'No tienes permiso para realizar esta acción.';
      case '23505':
        return 'Ese registro ya existe o el horario ya fue reservado.';
      case '23514':
      case '22P02':
        return 'Alguno de los datos no es válido.';
      case 'PGRST116':
        return 'No se encontró la información solicitada.';
    }
    // Los mensajes de RAISE EXCEPTION de nuestras funciones están en español.
    return error.message;
  }
  return 'Ocurrió un error inesperado. Intenta de nuevo.';
}

/// Acceso a catálogo, carrito, cotizaciones, pedidos y agenda de DAN HEE.
///
/// Todas las operaciones usan el usuario autenticado y respetan RLS.
/// El cliente de Supabase se obtiene de forma perezosa para que se pueda
/// crear el servicio (y sustituirlo en pruebas) sin inicializar Supabase.
class CommerceService {
  CommerceService({SupabaseClient? client}) : _injected = client;

  final SupabaseClient? _injected;
  SupabaseClient get _db => _injected ?? SupabaseConfig.client;

  // ---------------------------------------------------------------- catálogo

  Future<List<JsonMap>> catalog({
    String? search,
    int? categoryId,
    int? limit,
    bool featuredOnly = false,
  }) async {
    var query = _db
        .from('cakes')
        .select(
          '*, baker_profiles!inner(id,business_name,location,is_verified), categories(id,name,slug)',
        )
        .eq('baker_profiles.is_verified', true);
    if (categoryId != null) query = query.eq('category_id', categoryId);
    if (featuredOnly) query = query.eq('is_featured', true);
    final term = _cleanSearch(search);
    if (term.isNotEmpty) query = query.ilike('name', '%$term%');
    var ordered = query.order('created_at', ascending: false);
    if (limit != null) ordered = ordered.limit(limit);
    return _rows(await ordered);
  }

  Future<JsonMap> cakeById(int id) async {
    return await _db
        .from('cakes')
        .select(
          '*, baker_profiles(id,business_name,location,is_verified), categories(id,name,slug)',
        )
        .eq('id', id)
        .single();
  }

  Future<List<JsonMap>> categories() async {
    final rows = await _db
        .from('categories')
        .select('id,name,slug')
        .eq('is_active', true)
        .order('sort_order');
    return _rows(rows);
  }

  Future<JsonMap> bakerProfile(int id) async {
    return await _db
        .from('baker_profiles')
        .select(
          'id,business_name,location,specialty,bio,average_rating,total_reviews,is_verified',
        )
        .eq('id', id)
        .single();
  }

  Future<List<JsonMap>> cakesOfBaker(int bakerId) async {
    final rows = await _db
        .from('cakes')
        .select('id,name,description,price,image_url')
        .eq('baker_id', bakerId)
        .order('created_at', ascending: false);
    return _rows(rows);
  }

  // ------------------------------------------------- catálogo del repostero

  Future<List<JsonMap>> bakerCakes() async {
    final bakerId = await _bakerProfileId();
    final rows = await _db
        .from('cakes')
        .select('*, categories(name,slug)')
        .eq('baker_id', bakerId)
        .order('created_at', ascending: false);
    return _rows(rows);
  }

  Future<void> saveCake({
    int? id,
    required String name,
    required String description,
    required double price,
    required int categoryId,
    String imageUrl = '',
  }) async {
    final cleanName = name.trim();
    final cleanDescription = description.trim();
    final cleanImage = imageUrl.trim();
    if (cleanName.length < 3 || cleanName.length > 120) {
      throw const ServiceException(
        'El nombre debe tener entre 3 y 120 caracteres.',
      );
    }
    if (cleanDescription.length > 1000) {
      throw const ServiceException(
        'La descripción no puede superar 1000 caracteres.',
      );
    }
    if (price.isNaN || price <= 0 || price > 100000) {
      throw const ServiceException(
        'El precio debe estar entre 1 y 100,000 MXN.',
      );
    }
    if (cleanImage.isNotEmpty && !_isHttpsUrl(cleanImage)) {
      throw const ServiceException(
        'La imagen debe ser una URL que empiece con https://',
      );
    }

    final bakerId = await _bakerProfileId();
    final data = <String, dynamic>{
      'name': cleanName,
      'description': cleanDescription,
      'price': price,
      'category_id': categoryId,
      'image_url': cleanImage,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (id == null) {
      await _db.from('cakes').insert({...data, 'baker_id': bakerId});
    } else {
      await _db.from('cakes').update(data).eq('id', id).eq('baker_id', bakerId);
    }
  }

  Future<void> deleteCake(int id) async {
    final bakerId = await _bakerProfileId();
    await _db.from('cakes').delete().eq('id', id).eq('baker_id', bakerId);
  }

  // ----------------------------------------------------------------- carrito

  Future<void> addCartItem({
    int? cakeId,
    int? designId,
    required int bakerId,
    required String name,
    required double price,
    int quantity = 1,
    Map<String, dynamic> configuration = const {},
    String? notes,
  }) async {
    if ((cakeId == null) == (designId == null)) {
      throw const ServiceException('Indica un pastel o un diseño, no ambos.');
    }
    if (quantity < 1 || quantity > 50) {
      throw const ServiceException('La cantidad debe estar entre 1 y 50.');
    }
    final uid = _requireUser();
    // El servidor vuelve a calcular nombre, precio y repostero (migración 006).
    await _db.from('cart_items').insert({
      'user_id': uid,
      'baker_id': bakerId,
      'cake_id': cakeId,
      'design_id': designId,
      'item_name': name,
      'unit_price': price,
      'quantity': quantity,
      'configuration': configuration,
      'notes': notes,
    });
  }

  Future<List<JsonMap>> cart() async {
    final rows = await _db
        .from('cart_items')
        .select()
        .eq('user_id', _requireUser())
        .order('created_at');
    return _rows(rows);
  }

  Future<void> updateCartQuantity(int id, int quantity) async {
    if (quantity < 1) {
      await removeCartItem(id);
      return;
    }
    if (quantity > 50) {
      throw const ServiceException('Máximo 50 piezas por artículo.');
    }
    await _db
        .from('cart_items')
        .update({'quantity': quantity})
        .eq('id', id)
        .eq('user_id', _requireUser());
  }

  Future<void> removeCartItem(int id) async {
    await _db
        .from('cart_items')
        .delete()
        .eq('id', id)
        .eq('user_id', _requireUser());
  }

  // ----------------------------------------------------------------- pedidos

  Future<int> placeOrder({
    DateTime? eventDate,
    String? address,
    String? notes,
  }) async {
    if ((address ?? '').length > 300 || (notes ?? '').length > 1000) {
      throw const ServiceException(
        'La dirección o las notas son demasiado largas.',
      );
    }
    final result = await _db.rpc(
      'place_danhee_order',
      params: {
        'p_event_date': eventDate == null ? null : _ymd(eventDate),
        'p_delivery_address': (address ?? '').isEmpty ? null : address,
        'p_notes': (notes ?? '').isEmpty ? null : notes,
      },
    );
    return (result as num).toInt();
  }

  Future<List<JsonMap>> myOrders({required bool baker}) async {
    if (baker) {
      final bakerId = await _bakerProfileId();
      final rows = await _db
          .from('orders')
          .select('*, users!orders_client_id_fkey(name,phone), order_items(*)')
          .eq('baker_id', bakerId)
          .order('created_at', ascending: false);
      return _rows(rows);
    }
    final rows = await _db
        .from('orders')
        .select('*, baker_profiles(business_name), order_items(*)')
        .eq('client_id', _requireUser())
        .order('created_at', ascending: false);
    return _rows(rows);
  }

  Future<void> updateOrderStatus(int orderId, String status) async {
    const allowed = {
      'accepted',
      'in_preparation',
      'ready',
      'delivered',
      'cancelled',
    };
    if (!allowed.contains(status)) {
      throw const ServiceException('Estado no permitido.');
    }
    await _db.from('orders').update({'status': status}).eq('id', orderId);
  }

  /// El cliente cancela su pedido mientras no haya sido aceptado.
  Future<void> cancelOrder(int orderId) async {
    await _db.from('orders').update({'status': 'cancelled'}).eq('id', orderId);
  }

  // ------------------------------------------------------------ cotizaciones

  /// Solicita cotización del diseño. La estimación es orientativa, no es precio final.
  Future<int> saveDesignAndRequestQuote({
    required int tiers,
    required String shape,
    required String icing,
    required String texture,
    required String sponge,
    required String filling,
    required List<String> toppings,
    required double estimate,
    required Map<String, dynamic> configuration,
    String? notes,
  }) async {
    if (tiers < 1 || tiers > 4) {
      throw const ServiceException('El diseño debe tener entre 1 y 4 niveles.');
    }
    final uid = _requireUser();
    final row = await _db
        .from('cake_designs')
        .insert({
          'client_id': uid,
          'sponge': sponge,
          'filling': filling,
          'decoration': toppings.join(', '),
          'size': '$tiers niveles',
          'notes': notes,
          'tiers': tiers,
          'shape': shape,
          'icing': icing,
          'texture': texture,
          'toppings': toppings,
          'configuration': configuration,
          'estimated_price': estimate,
          'quote_status': 'requested',
          'status': 'pending',
        })
        .select('id')
        .single();
    return row['id'] as int;
  }

  Future<List<JsonMap>> myDesignQuotes() async {
    final rows = await _db
        .from('cake_designs')
        .select()
        .eq('client_id', _requireUser())
        .order('created_at', ascending: false);
    return _rows(rows);
  }

  Future<List<JsonMap>> pendingDesignQuotes() async {
    final rows = await _db
        .from('cake_designs')
        .select('*, users!cake_designs_client_id_fkey(name,phone)')
        .eq('quote_status', 'requested')
        .order('created_at');
    return _rows(rows);
  }

  Future<void> sendQuote({
    required int designId,
    required double price,
    String? notes,
  }) async {
    if (price.isNaN || price <= 0 || price > 1000000) {
      throw const ServiceException('El precio debe ser mayor que cero.');
    }
    final bakerId = await _bakerProfileId();
    await _db
        .from('cake_designs')
        .update({
          'baker_id': bakerId,
          'quoted_price': price,
          'quote_status': 'quoted',
          'notes': notes,
          'status': 'approved',
        })
        .eq('id', designId);
  }

  Future<void> acceptQuote(JsonMap design) async {
    final bakerId = design['baker_id'] as int?;
    final price = (design['quoted_price'] as num?)?.toDouble();
    if (bakerId == null || price == null) {
      throw const ServiceException('La cotización todavía no está lista.');
    }
    await addCartItem(
      designId: design['id'] as int,
      bakerId: bakerId,
      name: 'Pastel personalizado · ${design['tiers']} niveles',
      price: price,
      configuration: Map<String, dynamic>.from(
        design['configuration'] as Map? ?? {},
      ),
      notes: design['notes'] as String?,
    );
    await _db
        .from('cake_designs')
        .update({'quote_status': 'accepted'})
        .eq('id', design['id']);
  }

  // ------------------------------------------------------- degustaciones

  Future<List<JsonMap>> availableBakers() async {
    final rows = await _db
        .from('baker_profiles')
        .select('id,business_name,location,specialty')
        .eq('is_verified', true)
        .order('business_name');
    return _rows(rows);
  }

  Future<List<String>> availableSlots(int bakerId, DateTime date) async {
    final weekday = date.weekday % 7; // 0 = domingo ... 6 = sábado
    final rows = await _db
        .from('baker_availability')
        .select('time_slot')
        .eq('baker_id', bakerId)
        .eq('weekday', weekday)
        .eq('is_available', true);
    final booked = await _db
        .from('appointments')
        .select('time_slot')
        .eq('baker_id', bakerId)
        .eq('date', _ymd(date))
        .neq('status', 'cancelled');
    final occupied = (booked as List)
        .map((e) => _hhmm(e['time_slot'].toString()))
        .toSet();
    final slots =
        (rows as List)
            .map((e) => _hhmm(e['time_slot'].toString()))
            .where((slot) => !occupied.contains(slot))
            .toList()
          ..sort();
    return slots;
  }

  Future<void> requestTasting({
    required int bakerId,
    required DateTime date,
    required String time,
    String? notes,
  }) async {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final minDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    if (DateTime(date.year, date.month, date.day).isBefore(minDate)) {
      throw const ServiceException('Elige una fecha a partir de mañana.');
    }
    if (!RegExp(r'^\d{2}:\d{2}$').hasMatch(time)) {
      throw const ServiceException('Horario no válido.');
    }
    if ((notes ?? '').length > 500) {
      throw const ServiceException(
        'Las notas no pueden superar 500 caracteres.',
      );
    }
    await _db.from('appointments').insert({
      'client_id': _requireUser(),
      'baker_id': bakerId,
      'date': _ymd(date),
      'time_slot': '$time:00',
      'notes': (notes ?? '').trim().isEmpty ? null : notes!.trim(),
      'status': 'pending',
    });
  }

  Future<void> updateAppointment(int id, String status) async {
    if (!{'confirmed', 'cancelled', 'completed'}.contains(status)) {
      throw const ServiceException('Estado no permitido.');
    }
    await _db.from('appointments').update({'status': status}).eq('id', id);
  }

  Future<List<JsonMap>> appointments({required bool baker}) async {
    if (baker) {
      final bakerId = await _bakerProfileId();
      final rows = await _db
          .from('appointments')
          .select('*, users!appointments_client_id_fkey(name,phone)')
          .eq('baker_id', bakerId)
          .order('date');
      return _rows(rows);
    }
    final rows = await _db
        .from('appointments')
        .select('*, baker_profiles(business_name)')
        .eq('client_id', _requireUser())
        .order('date');
    return _rows(rows);
  }

  // -------------------------------------------- disponibilidad del repostero

  Future<List<JsonMap>> myAvailability() async {
    final bakerId = await _bakerProfileId();
    final rows = await _db
        .from('baker_availability')
        .select()
        .eq('baker_id', bakerId)
        .order('weekday')
        .order('time_slot');
    return _rows(rows);
  }

  Future<void> addAvailability({
    required int weekday,
    required String time,
  }) async {
    if (weekday < 0 || weekday > 6) {
      throw const ServiceException('Día no válido.');
    }
    if (!RegExp(r'^\d{2}:\d{2}$').hasMatch(time)) {
      throw const ServiceException('Horario no válido.');
    }
    final bakerId = await _bakerProfileId();
    await _db.from('baker_availability').upsert({
      'baker_id': bakerId,
      'weekday': weekday,
      'time_slot': '$time:00',
      'is_available': true,
    }, onConflict: 'baker_id,weekday,time_slot');
  }

  Future<void> removeAvailability(int id) async {
    final bakerId = await _bakerProfileId();
    await _db
        .from('baker_availability')
        .delete()
        .eq('id', id)
        .eq('baker_id', bakerId);
  }

  // ----------------------------------------------------------------- helpers

  Future<int> _bakerProfileId() async {
    final uid = _requireUser();
    final row = await _db
        .from('baker_profiles')
        .select('id')
        .eq('user_id', uid)
        .single();
    return row['id'] as int;
  }

  String _requireUser() {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) {
      throw const ServiceException('Inicia sesión para continuar.');
    }
    return uid;
  }

  List<JsonMap> _rows(dynamic data) => List<JsonMap>.from(data as List);

  String _cleanSearch(String? value) =>
      (value ?? '').trim().replaceAll(RegExp(r'[%_\\,()]'), ' ').trim();

  bool _isHttpsUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _hhmm(String value) =>
      value.length >= 5 ? value.substring(0, 5) : value;
}
