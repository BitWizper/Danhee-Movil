import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../backend/services/commerce_service.dart';
import '../../config/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/app_nav.dart';

class BakerCatalogScreen extends StatefulWidget {
  const BakerCatalogScreen({super.key});

  @override
  State<BakerCatalogScreen> createState() => _BakerCatalogScreenState();
}

class _BakerCatalogScreenState extends State<BakerCatalogScreen> {
  late final CommerceService _service = context.read<CommerceService>();
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.bakerCakes();
  }

  void _reload() => setState(() {
      _future = _service.bakerCakes();
    });

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _edit([Map<String, dynamic>? cake]) async {
    final List<Map<String, dynamic>> categories;
    try {
      categories = await _service.categories();
    } catch (e) {
      _message(describeError(e));
      return;
    }
    if (categories.isEmpty) {
      _message('Primero ejecuta la migración 005 para crear las categorías.');
      return;
    }
    if (!mounted) return;

    final name = TextEditingController(text: '${cake?['name'] ?? ''}');
    final desc = TextEditingController(text: '${cake?['description'] ?? ''}');
    final price = TextEditingController(text: '${cake?['price'] ?? ''}');
    final image = TextEditingController(text: '${cake?['image_url'] ?? ''}');
    var selectedCategory =
        (cake?['category_id'] as int?) ?? categories.first['id'] as int;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(cake == null ? 'Nuevo pastel' : 'Editar pastel'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Nombre'),
                ),
                TextField(
                  controller: desc,
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: const InputDecoration(labelText: 'Descripción'),
                ),
                TextField(
                  controller: price,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Precio MXN'),
                ),
                TextField(
                  controller: image,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'URL de imagen https (opcional)',
                  ),
                ),
                DropdownButtonFormField<int>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  items: categories
                      .map(
                        (c) => DropdownMenuItem<int>(
                          value: c['id'] as int,
                          child: Text('${c['name']}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialog(() => selectedCategory = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      final parsedPrice = double.tryParse(
        price.text.trim().replaceAll(',', '.'),
      );
      if (parsedPrice == null) {
        _message('Escribe un precio válido.');
      } else {
        try {
          await _service.saveCake(
            id: cake?['id'] as int?,
            name: name.text,
            description: desc.text,
            price: parsedPrice,
            categoryId: selectedCategory,
            imageUrl: image.text.trim(),
          );
          _reload();
        } catch (e) {
          _message(describeError(e));
        }
      }
    }
    name.dispose();
    desc.dispose();
    price.dispose();
    image.dispose();
  }

  Future<void> _delete(Map<String, dynamic> cake) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Eliminar pastel'),
        content: Text('¿Seguro que quieres eliminar "${cake['name']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await _service.deleteCake(cake['id'] as int);
      _reload();
    } catch (e) {
      _message(describeError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(leading: AppNav.back(context), actions: AppNav.actions(context), title: const Text('Mi catálogo')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.bg,
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('Agregar pastel'),
      ),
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
          final cakes = snapshot.data ?? [];
          if (cakes.isEmpty) {
            return const Center(child: Text('Aún no has publicado pasteles.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: cakes.length,
            itemBuilder: (context, i) {
              final cake = cakes[i];
              return Card(
                child: ListTile(
                  title: Text('${cake['name']}'),
                  subtitle: Text(
                    '${Formatters.money(cake['price'] as num)} · ${cake['description'] ?? ''}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'edit') {
                        _edit(cake);
                      } else {
                        _delete(cake);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Editar')),
                      PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
