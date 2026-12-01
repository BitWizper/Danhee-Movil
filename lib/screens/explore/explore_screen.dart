import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../backend/services/commerce_service.dart';
import '../../config/app_theme.dart';
import '../../providers/supabase_auth_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/cake_image.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({this.category, super.key});

  final String? category;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  static const _categoryLabels = {
    'wedding': 'Bodas',
    'xv': 'XV años',
    'birthday': 'Cumpleaños',
    'babyshower': 'Baby shower',
    'anniversary': 'Aniversario',
    'corporate': 'Corporativo',
    'graduation': 'Graduación',
  };

  late final CommerceService _service = context.read<CommerceService>();
  final _search = TextEditingController();
  Timer? _debounce;
  late Future<List<Map<String, dynamic>>> _future;
  List<Map<String, dynamic>> _categories = const [];
  String? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.category?.toLowerCase();
    _future = _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    // Las categorías alimentan los filtros; si fallan, el catálogo igual carga.
    if (_categories.isEmpty) {
      try {
        final cats = await _service.categories();
        if (mounted) setState(() => _categories = cats);
      } catch (_) {}
    }
    int? categoryId;
    if (_selected != null) {
      for (final c in _categories) {
        final slug = ((c['slug'] as String?) ?? '').toLowerCase();
        if (slug == _selected) {
          categoryId = c['id'] as int;
          break;
        }
      }
    }
    return _service.catalog(search: _search.text, categoryId: categoryId);
  }

  void _reload() {
    _debounce?.cancel();
    setState(() {
      _future = _load();
    });
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) _reload();
    });
  }

  void _selectCategory(String? slug) {
    if (_selected == slug) return;
    _selected = slug;
    _reload();
  }

  Future<void> _add(Map<String, dynamic> cake) async {
    final auth = context.read<SupabaseAuthProvider>();
    if (!auth.isAuthenticated || !auth.isClient) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inicia sesión como cliente para agregar al carrito.'),
        ),
      );
      return;
    }
    try {
      await _service.addCartItem(
        cakeId: cake['id'] as int,
        bakerId: cake['baker_id'] as int,
        name: cake['name'] as String,
        price: (cake['price'] as num).toDouble(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Agregado al carrito.'),
            action: SnackBarAction(
              label: 'VER CARRITO',
              onPressed: () => context.push('/carrito'),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(describeError(e))));
      }
    }
  }

  Widget _filters() {
    if (_categories.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _chip('Todos', _selected == null, () => _selectCategory(null)),
          for (final c in _categories)
            _chip(
              '${c['name']}',
              _selected == ((c['slug'] as String?) ?? '').toLowerCase(),
              () => _selectCategory(((c['slug'] as String?) ?? '').toLowerCase()),
            ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: AppColors.gold,
        backgroundColor: AppColors.surface,
        side: BorderSide(color: selected ? AppColors.gold : AppColors.border),
        labelStyle: TextStyle(
          color: selected ? AppColors.bg : AppColors.text,
          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = _selected == null ? null : _categoryLabels[_selected];
    final title = _selected == null
        ? 'Catálogo DAN HEE'
        : 'Pasteles · ${label ?? _selected}';
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar pasteles y diseños...',
              ),
              onChanged: _onSearchChanged,
              onSubmitted: (_) => _reload(),
            ),
          ),
          _filters(),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.gold),
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'No se pudo cargar el catálogo: ${describeError(snapshot.error!)}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _reload,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final rows = snapshot.data ?? [];
                if (rows.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No hay pasteles publicados para esta búsqueda.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  color: AppColors.gold,
                  onRefresh: () async => _reload(),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: rows.length,
                    itemBuilder: (context, i) =>
                        _CakeTile(cake: rows[i], onAdd: () => _add(rows[i])),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CakeTile extends StatelessWidget {
  const _CakeTile({required this.cake, required this.onAdd});

  final Map<String, dynamic> cake;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final baker = cake['baker_profiles'] as Map?;
    final category = cake['categories'] as Map?;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // push (no go) conserva la pila: el botón "atrás" vuelve a la lista.
        onTap: () => context.push('/pastel/${cake['id']}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CakeImage(
              url: cake['image_url'] as String?,
              categorySlug: category?['slug'] as String?,
              height: 170,
              width: double.infinity,
              iconSize: 54,
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${cake['name'] ?? 'Pastel'}',
                    style: const TextStyle(color: AppColors.cream, fontSize: 19),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${cake['description'] ?? ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${baker?['business_name'] ?? 'Repostero DAN HEE'}',
                    style: const TextStyle(color: AppColors.gold),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          Formatters.money(cake['price'] as num),
                          style: const TextStyle(
                            color: AppColors.cream,
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: onAdd,
                        icon: const Icon(Icons.add_shopping_cart),
                        label: const Text('Agregar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
