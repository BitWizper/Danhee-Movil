import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/cake.dart';
import '../common/shimmer_effect.dart';
import '../common/cake_image.dart';

/// Card para mostrar un pastel
class CakeCard extends StatelessWidget {
  final Cake cake;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;
  
  const CakeCard({
    required this.cake,
    this.onTap,
    this.onAddToCart,
    super.key,
  });
  
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ShimmerEffect(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // Imagen real del catálogo o fotografía local de demostración.
            CakeImage(
              url: cake.imageUrl,
              categorySlug: cake.categoryId,
              height: 180,
              width: double.infinity,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),

            // Información del pastel
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nombre
                  Text(
                    cake.name,
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  
                  // Descripción
                  Text(
                    cake.description,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  
                  // Precio y botón agregar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cake.formattedPrice,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.gold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (onAddToCart != null)
                        IconButton(
                          onPressed: onAddToCart,
                          icon: const Icon(Icons.add_shopping_cart),
                          color: AppColors.gold,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }
}
