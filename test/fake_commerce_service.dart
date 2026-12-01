import 'package:danhee_movil/backend/services/commerce_service.dart';

/// Servicio falso para pruebas: devuelve datos fijos y no usa Supabase.
class FakeCommerceService extends CommerceService {
  FakeCommerceService({
    this.cakes = const [],
    this.cartRows = const [],
    this.failCatalog = false,
  });

  final List<JsonMap> cakes;
  final List<JsonMap> cartRows;
  final bool failCatalog;
  final List<String> calls = [];

  @override
  Future<List<JsonMap>> catalog({
    String? search,
    int? categoryId,
    int? limit,
    bool featuredOnly = false,
  }) async {
    calls.add('catalog:${search ?? ''}');
    if (failCatalog) throw const ServiceException('Catálogo no disponible');
    final term = (search ?? '').trim().toLowerCase();
    final rows = cakes
        .where(
          (c) => term.isEmpty || '${c['name']}'.toLowerCase().contains(term),
        )
        .toList();
    return limit == null ? rows : rows.take(limit).toList();
  }

  @override
  Future<List<JsonMap>> categories() async => [
    {'id': 1, 'name': 'Bodas', 'slug': 'wedding'},
    {'id': 2, 'name': 'Cumpleaños', 'slug': 'birthday'},
  ];

  @override
  Future<List<JsonMap>> cart() async => cartRows;
}

/// Pastel de ejemplo con la misma forma que devuelve Supabase.
JsonMap sampleCake({
  int id = 1,
  String name = 'Pastel de prueba',
  num price = 650,
  String baker = 'Dulce Atelier',
}) => {
  'id': id,
  'name': name,
  'description': 'Descripción de prueba',
  'price': price,
  'image_url': '',
  'baker_id': 10,
  'baker_profiles': {'id': 10, 'business_name': baker},
  'categories': {'id': 1, 'name': 'Bodas'},
};
