import 'package:flutter/material.dart';

import '../models/product.dart';
import 'garment_art.dart';
import 'skeleton_box.dart';

/// US-022: a product picture that never leaves a blank gap.
/// It uses the photo in the app first, then the network photo with a
/// placeholder block while it loads. With no photo, or when one fails to
/// load, the garment is drawn instead.
class ProductImage extends StatelessWidget {
  final Product product;
  final double height;
  final double radius;

  const ProductImage({super.key, required this.product, required this.height, this.radius = 16});

  Widget _art() => SizedBox(
        height: height,
        width: double.infinity,
        child: GarmentArt(look: product.look, color: Color(product.colorValue)),
      );

  Widget _network(int cacheHeight) {
    final url = product.imageUrl;
    if (url == null) return _art();
    return Image.network(
      url,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      cacheHeight: cacheHeight,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : SkeletonBox(height: height, radius: radius),
      errorBuilder: (_, __, ___) => _art(),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Decode at the size we draw, not the full photo: less memory per card.
    // Only the height is set, because setting both would stretch the photo.
    final cacheHeight = (height * MediaQuery.of(context).devicePixelRatio).round();
    final asset = product.imageAsset;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: asset == null
          ? _network(cacheHeight)
          : Image.asset(
              asset,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              cacheHeight: cacheHeight,
              errorBuilder: (_, __, ___) => _network(cacheHeight),
            ),
    );
  }
}
