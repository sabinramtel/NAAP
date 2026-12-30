import '../models/product.dart';
import '../utils/pick.dart';

/// Sample products for Home until the shop backend exists (US-020).
/// Style tags use the ids in data/style_options.dart; brand ids come from data/brands.dart.
class Catalog {
  Catalog._();

  // Photos are in assets/images/products/<id>.jpg (sources: product_photos.md).
  // A product without one, or one that fails to load, is drawn instead (US-022).
  static const List<Product> products = [
    Product(id: 'p01', name: 'Everyday cotton tee', brandId: 'uniqlo', garment: Garment.top, look: GarmentLook.tee, styles: ['casual', 'minimal'], priceNpr: 1490, popularity: 95, colorValue: 0xFF93C5FD, imageAsset: 'assets/images/products/p01.jpg'),
    Product(id: 'p02', name: '511 slim jeans', brandId: 'levis', garment: Garment.jeans, look: GarmentLook.jeans, styles: ['casual', 'street'], priceNpr: 5990, popularity: 92, colorValue: 0xFF1E3A8A, imageAsset: 'assets/images/products/p02.jpg'),
    Product(id: 'p03', name: 'Linen office shirt', brandId: 'vanheusen', garment: Garment.top, look: GarmentLook.shirt, styles: ['formal'], priceNpr: 3290, popularity: 70, colorValue: 0xFFE0F2FE, imageAsset: 'assets/images/products/p03.jpg'),
    Product(id: 'p04', name: 'Printed kurta dress', brandId: 'biba', garment: Garment.dress, look: GarmentLook.kurta, styles: ['ethnic'], priceNpr: 4490, popularity: 81, colorValue: 0xFFF9A8D4, imageAsset: 'assets/images/products/p04.jpg'),
    Product(id: 'p05', name: 'Dri-fit training tee', brandId: 'nike', garment: Garment.top, look: GarmentLook.tee, styles: ['sporty'], priceNpr: 3490, popularity: 88, colorValue: 0xFF111827, imageAsset: 'assets/images/products/p05.jpg'),
    Product(id: 'p06', name: 'Oversized hoodie', brandId: 'hm', garment: Garment.top, look: GarmentLook.hoodie, styles: ['street', 'casual'], priceNpr: 3990, popularity: 90, colorValue: 0xFF6B7280, imageAsset: 'assets/images/products/p06.jpg'),
    Product(id: 'p07', name: 'Wrap midi dress', brandId: 'mango', garment: Garment.dress, look: GarmentLook.dress, styles: ['formal', 'minimal'], priceNpr: 6490, popularity: 66, colorValue: 0xFF7C2D12, imageAsset: 'assets/images/products/p07.jpg'),
    Product(id: 'p08', name: 'Straight fit jeans', brandId: 'pepe', garment: Garment.jeans, look: GarmentLook.jeans, styles: ['casual'], priceNpr: 4290, popularity: 74, colorValue: 0xFF1D4ED8, imageAsset: 'assets/images/products/p08.jpg'),
    Product(id: 'p09', name: 'Cotton kurta', brandId: 'fabindia', garment: Garment.top, look: GarmentLook.kurta, styles: ['ethnic', 'minimal'], priceNpr: 2990, popularity: 77, colorValue: 0xFFFDE68A, imageAsset: 'assets/images/products/p09.jpg'),
    Product(id: 'p10', name: 'Running shorts set', brandId: 'decathlon', garment: Garment.top, look: GarmentLook.shorts, styles: ['sporty'], priceNpr: 1990, popularity: 69, colorValue: 0xFF22C55E, imageAsset: 'assets/images/products/p10.jpg'),
    Product(id: 'p11', name: 'Graphic street tee', brandId: 'jackjones', garment: Garment.top, look: GarmentLook.tee, styles: ['street'], priceNpr: 2190, popularity: 72, colorValue: 0xFFF97316, imageAsset: 'assets/images/products/p11.jpg'),
    Product(id: 'p12', name: 'Tailored trousers', brandId: 'allensolly', garment: Garment.jeans, look: GarmentLook.trousers, styles: ['formal'], priceNpr: 3790, popularity: 63, colorValue: 0xFF374151, imageAsset: 'assets/images/products/p12.jpg'),
    Product(id: 'p13', name: 'Slip dress', brandId: 'zara', garment: Garment.dress, look: GarmentLook.dress, styles: ['minimal', 'formal'], priceNpr: 5490, popularity: 85, colorValue: 0xFF0F172A, imageAsset: 'assets/images/products/p13.jpg'),
    Product(id: 'p14', name: 'Track jacket', brandId: 'adidas', garment: Garment.top, look: GarmentLook.jacket, styles: ['sporty', 'street'], priceNpr: 6990, popularity: 86, colorValue: 0xFF1F2937, imageAsset: 'assets/images/products/p14.jpg'),
    Product(id: 'p15', name: 'High-rise mom jeans', brandId: 'only', garment: Garment.jeans, look: GarmentLook.jeans, styles: ['casual', 'street'], priceNpr: 4790, popularity: 79, colorValue: 0xFF60A5FA, imageAsset: 'assets/images/products/p15.jpg'),
    Product(id: 'p16', name: 'Anarkali dress', brandId: 'biba', garment: Garment.dress, look: GarmentLook.anarkali, styles: ['ethnic'], priceNpr: 7490, popularity: 68, colorValue: 0xFFBE185D, imageAsset: 'assets/images/products/p16.jpg'),
    Product(id: 'p17', name: 'Oxford shirt', brandId: 'peterengland', garment: Garment.top, look: GarmentLook.shirt, styles: ['formal', 'minimal'], priceNpr: 2790, popularity: 71, colorValue: 0xFFBFDBFE, imageAsset: 'assets/images/products/p17.jpg'),
    Product(id: 'p18', name: 'Floral summer dress', brandId: 'veromoda', garment: Garment.dress, look: GarmentLook.dress, styles: ['casual'], priceNpr: 3990, popularity: 76, colorValue: 0xFFFBCFE8, imageAsset: 'assets/images/products/p18.jpg'),
    Product(id: 'p19', name: 'Yoga leggings', brandId: 'puma', garment: Garment.jeans, look: GarmentLook.leggings, styles: ['sporty'], priceNpr: 2990, popularity: 73, colorValue: 0xFF4C1D95, imageAsset: 'assets/images/products/p19.jpg'),
    Product(id: 'p20', name: 'Plain crew sweatshirt', brandId: 'gap', garment: Garment.top, look: GarmentLook.sweatshirt, styles: ['minimal', 'casual'], priceNpr: 3290, popularity: 80, colorValue: 0xFFD1D5DB, imageAsset: 'assets/images/products/p20.jpg'),
    Product(id: 'p21', name: 'Cargo jeans', brandId: 'hm', garment: Garment.jeans, look: GarmentLook.jeans, styles: ['street'], priceNpr: 3990, popularity: 83, colorValue: 0xFF57534E, imageAsset: 'assets/images/products/p21.jpg'),
    Product(id: 'p22', name: 'Daura-inspired shirt', brandId: 'fabindia', garment: Garment.top, look: GarmentLook.kurta, styles: ['ethnic', 'formal'], priceNpr: 3590, popularity: 60, colorValue: 0xFFF5F5F4, imageAsset: 'assets/images/products/p22.jpg'),
    Product(id: 'p23', name: 'Polo shirt', brandId: 'tommy', garment: Garment.top, look: GarmentLook.polo, styles: ['casual', 'formal'], priceNpr: 5990, popularity: 78, colorValue: 0xFF1E40AF, imageAsset: 'assets/images/products/p23.jpg'),
    Product(id: 'p24', name: 'Knit bodycon dress', brandId: 'forever21', garment: Garment.dress, look: GarmentLook.dress, styles: ['street', 'minimal'], priceNpr: 2990, popularity: 67, colorValue: 0xFF9F1239, imageAsset: 'assets/images/products/p24.jpg'),
  ];

  static final Map<String, Product> _byId = {for (final p in products) p.id: p};

  /// O(1) lookup, used by notifications to open the right product.
  static Product? byId(String id) => _byId[id];
}