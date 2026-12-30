import '../utils/pick.dart';

/// What the garment looks like, so it can be drawn when there is no photo (US-022).
enum GarmentLook {
  tee,
  polo,
  shirt,
  kurta,
  hoodie,
  jacket,
  sweatshirt,
  jeans,
  trousers,
  shorts,
  leggings,
  dress,
  anarkali,
}

/// A product shown on Home and its product page (US-020).
class Product {
  final String id;
  final String name;
  final String brandId;
  final Garment garment;
  final GarmentLook look; // which drawing stands in for a missing photo
  final List<String> styles;
  final int priceNpr;
  final int popularity; // higher means more people opened it
  final int colorValue; // colour of the drawing until real photos exist
  final String? imageUrl; // null until the shop backend has photos
  final String? imageAsset; // assets/images/products/<id>.jpg, only when that file exists

  const Product({
    required this.id,
    required this.name,
    required this.brandId,
    required this.garment,
    required this.look,
    required this.styles,
    required this.priceNpr,
    required this.popularity,
    required this.colorValue,
    this.imageUrl,
    this.imageAsset,
  });
}