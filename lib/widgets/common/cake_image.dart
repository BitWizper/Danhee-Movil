import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../config/app_theme.dart';

/// Imagen de pastel con caché, indicador de carga y respaldo elegante.
///
/// - Con URL válida: usa [CachedNetworkImage] (caché en disco y memoria).
/// - Sin URL o si la descarga falla: muestra un placeholder con degradado e
///   ícono según la categoría (`wedding`, `birthday`, `xv`, ...), de modo que
///   la interfaz nunca se ve "rota" aunque el pastel aún no tenga foto.
class CakeImage extends StatelessWidget {
  const CakeImage({
    this.url,
    this.categorySlug,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.iconSize = 44,
    this.borderRadius = BorderRadius.zero,
    super.key,
  });

  final String? url;
  final String? categorySlug;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double iconSize;
  final BorderRadius borderRadius;

  static IconData iconFor(String? slug) {
    switch (slug) {
      case 'wedding':
        return Icons.favorite_outline;
      case 'birthday':
        return Icons.cake_outlined;
      case 'babyshower':
        return Icons.child_care_outlined;
      case 'corporate':
        return Icons.business_center_outlined;
      case 'graduation':
        return Icons.school_outlined;
      case 'xv':
        return Icons.celebration_outlined;
      case 'anniversary':
        return Icons.local_florist_outlined;
      default:
        return Icons.cake_outlined;
    }
  }

  bool get _hasUrl {
    final value = url?.trim() ?? '';
    return value.startsWith('https://') || value.startsWith('http://');
  }

  Widget _fallback() {
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surface2, AppColors.surface],
        ),
      ),
      child: Center(
        child: Icon(iconFor(categorySlug), size: iconSize, color: AppColors.goldDim),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget child = _hasUrl
        ? CachedNetworkImage(
            imageUrl: url!.trim(),
            width: width,
            height: height,
            fit: fit,
            // Evita decodificar fotos enormes en tarjetas pequeñas.
            memCacheWidth: 900,
            fadeInDuration: const Duration(milliseconds: 220),
            placeholder: (context, _) => Container(
              width: width,
              height: height,
              color: AppColors.surface2,
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.gold,
                  ),
                ),
              ),
            ),
            errorWidget: (context, _, __) => _fallback(),
          )
        : _fallback();
    return ClipRRect(borderRadius: borderRadius, child: child);
  }
}
