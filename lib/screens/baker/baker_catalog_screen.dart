import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../backend/services/commerce_service.dart';
import '../../backend/services/storage_service.dart';
import '../../config/app_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/permission_service.dart';
import '../../widgets/common/app_nav.dart';
import '../../widgets/common/cake_image.dart';

class BakerCatalogScreen extends StatefulWidget {
  const BakerCatalogScreen({super.key});

  @override
  State<BakerCatalogScreen> createState() => _BakerCatalogScreenState();
}

class _BakerCatalogScreenState extends State<BakerCatalogScreen> {
  late final CommerceService _service = context.read<CommerceService>();
  late final StorageService _storage = StorageService();
  late Future<List<Map<String, dynamic>>> _future;
  final ImagePicker _picker = ImagePicker();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future = _service.bakerCakes();
  }

  void _reload() {
    if (!mounted) return;
    setState(() => _future = _service.bakerCakes());
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<File?> _pickPhoto(ImageSource source) async {
    final permissions = PermissionService();
    final access = source == ImageSource.camera
        ? await permissions.requestCameraAccess()
        : await permissions.requestGalleryAccess();

    if (access != PermissionAccess.granted &&
        access != PermissionAccess.limited) {
      if (!mounted) return null;
      final openSettings = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Permiso necesario'),
          content: Text(source == ImageSource.camera
              ? 'Permite el acceso a la cámara para fotografiar tu pastel.'
              : 'Permite el acceso a tus fotos para elegir una imagen.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Ahora no'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Abrir ajustes'),
            ),
          ],
        ),
      );
      if (openSettings == true) await permissions.openSettings();
      return null;
    }

    try {
      final photo = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1800,
        maxHeight: 1800,
      );
      if (photo == null) return null;
      final file = File(photo.path);
      if (await file.length() > 5 * 1024 * 1024) {
        _message('La imagen supera el límite de 5 MB. Elige otra fotografía.');
        return null;
      }
      return file;
    } catch (e) {
      _message('No se pudo abrir la imagen. Revisa los permisos del dispositivo.');
      return null;
    }
  }

  Future<void> _edit([Map<String, dynamic>? cake]) async {
    List<Map<String, dynamic>> categories;
    try {
      categories = await _service.categories();
    } catch (e) {
      _message(describeError(e));
      return;
    }
    if (categories.isEmpty) {
      _message('No hay categorías disponibles. Ejecuta las migraciones de Supabase.');
      return;
    }
    if (!mounted) return;

    final name = TextEditingController(text: '${cake?['name'] ?? ''}');
    final desc = TextEditingController(text: '${cake?['description'] ?? ''}');
    final price = TextEditingController(text: '${cake?['price'] ?? ''}');
    var selectedCategory =
        (cake?['category_id'] as int?) ?? categories.first['id'] as int;
    var currentImageUrl = '${cake?['image_url'] ?? ''}';
    File? selectedPhoto;

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(cake == null ? 'Nuevo pastel' : 'Editar pastel'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 170,
                    child: selectedPhoto != null
                        ? Image.file(selectedPhoto!, fit: BoxFit.cover)
                        : CakeImage(
                            url: currentImageUrl,
                            height: 170,
                            categorySlug: 'birthday',
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final photo = await _pickPhoto(ImageSource.gallery);
                          if (photo != null) {
                            setDialog(() => selectedPhoto = photo);
                          }
                        },
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Galería'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final photo = await _pickPhoto(ImageSource.camera);
                          if (photo != null) {
                            setDialog(() => selectedPhoto = photo);
                          }
                        },
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Tomar foto'),
                      ),
                    ),
                  ],
                ),
                if (selectedPhoto != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => setDialog(() => selectedPhoto = null),
                      icon: const Icon(Icons.undo, size: 16),
                      label: const Text('Conservar imagen anterior'),
                    ),
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: name,
                  maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Nombre del pastel'),
                ),
                TextField(
                  controller: desc,
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: const InputDecoration(labelText: 'Descripción'),
                ),
                TextField(
                  controller: price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Precio (MXN)'),
                ),
                DropdownButtonFormField<int>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  items: categories.map((c) => DropdownMenuItem<int>(
                    value: c['id'] as int,
                    child: Text('${c['name']}'),
                  )).toList(),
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
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar pastel'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      final parsedPrice = double.tryParse(price.text.trim().replaceAll(',', '.'));
      if (name.text.trim().length < 3) {
        _message('El nombre debe tener al menos 3 caracteres.');
      } else if (parsedPrice == null || parsedPrice <= 0) {
        _message('Escribe un precio válido.');
      } else {
        setState(() => _busy = true);
        try {
          if (selectedPhoto != null) {
            currentImageUrl = await _storage.uploadCakeImage(selectedPhoto!);
          }
          await _service.saveCake(
            id: cake?['id'] as int?,
            name: name.text,
            description: desc.text,
            price: parsedPrice,
            categoryId: selectedCategory,
            imageUrl: currentImageUrl,
          );
          _message(cake == null ? 'Pastel publicado en tu catálogo.' : 'Pastel actualizado.');
          _reload();
        } catch (e) {
          _message(describeError(e));
        } finally {
          if (mounted) setState(() => _busy = false);
        }
      }
    }

    name.dispose();
    desc.dispose();
    price.dispose();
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
      _message('Pastel eliminado.');
      _reload();
    } catch (e) {
      _message(describeError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        leading: AppNav.back(context),
        actions: AppNav.actions(context),
        title: const Text('Mi catálogo'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.bg,
        onPressed: _busy ? null : () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('Agregar pastel'),
      ),
      body: Stack(
        children: [
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(color: AppColors.gold));
              }
              if (snapshot.hasError) {
                return Center(child: Text(describeError(snapshot.error!)));
              }
              final cakes = snapshot.data ?? [];
              if (cakes.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cake_outlined, size: 64, color: AppColors.goldDim),
                        const SizedBox(height: 12),
                        const Text('Tu vitrina está lista', style: TextStyle(fontSize: 22, color: AppColors.cream)),
                        const SizedBox(height: 6),
                        const Text('Agrega tu primer pastel con una foto desde tu galería o cámara.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => _edit(),
                          icon: const Icon(Icons.add_a_photo_outlined),
                          label: const Text('Publicar primer pastel'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: () async => _reload(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                  children: [
                    Text('${cakes.length} ${cakes.length == 1 ? 'pastel publicado' : 'pasteles publicados'}',
                      style: const TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 12),
                    ...cakes.map((cake) => Card(
                      clipBehavior: Clip.antiAlias,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 112,
                            height: 112,
                            child: CakeImage(url: '${cake['image_url'] ?? ''}', categorySlug: '${cake['categories']?['slug'] ?? 'birthday'}'),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${cake['name']}', maxLines: 2, overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: AppColors.cream, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 4),
                                  Text(Formatters.money(cake['price'] as num),
                                    style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.bold)),
                                  Text('${cake['categories']?['name'] ?? 'Sin categoría'}',
                                    style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      TextButton(
                                        onPressed: _busy ? null : () => _edit(cake),
                                        child: const Text('Editar'),
                                      ),
                                      TextButton(
                                        onPressed: _busy ? null : () => _delete(cake),
                                        style: TextButton.styleFrom(foregroundColor: AppColors.rose),
                                        child: const Text('Eliminar'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              );
            },
          ),
          if (_busy)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black45,
                child: const Center(
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
                        SizedBox(width: 14),
                        Text('Guardando pastel...'),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
