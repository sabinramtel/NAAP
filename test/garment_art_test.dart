import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naap/constants/app_theme.dart';
import 'package:naap/data/catalog.dart';
import 'package:naap/models/product.dart';
import 'package:naap/services/theme_controller.dart';
import 'package:naap/utils/pick.dart';
import 'package:naap/widgets/garment_art.dart';
import 'package:naap/widgets/product_card.dart';
import 'package:naap/widgets/product_image.dart';

/// US-022: the drawing that stands in for a missing product photo.
void main() {
  Widget app(Widget child) => MaterialApp(
        theme: AppTheme.build(),
        home: Scaffold(body: Center(child: SizedBox(width: 150, child: child))),
      );

  Finder artPaint() => find.descendant(of: find.byType(GarmentArt), matching: find.byType(CustomPaint));

  GarmentPainter painterOf(WidgetTester tester) => tester.widget<CustomPaint>(artPaint()).painter! as GarmentPainter;

  // The same product without its photo, so the drawing shows.
  Product drawn(Product p) => Product(
        id: p.id,
        name: p.name,
        brandId: p.brandId,
        garment: p.garment,
        look: p.look,
        styles: p.styles,
        priceNpr: p.priceNpr,
        popularity: p.popularity,
        colorValue: p.colorValue,
      );

  tearDown(() => ThemeController.instance.value = AppAppearance.light);

  test('every product has the look its name describes', () {
    const looks = {
      'p01': GarmentLook.tee,
      'p02': GarmentLook.jeans,
      'p03': GarmentLook.shirt,
      'p04': GarmentLook.kurta,
      'p05': GarmentLook.tee,
      'p06': GarmentLook.hoodie,
      'p07': GarmentLook.dress,
      'p08': GarmentLook.jeans,
      'p09': GarmentLook.kurta,
      'p10': GarmentLook.shorts,
      'p11': GarmentLook.tee,
      'p12': GarmentLook.trousers,
      'p13': GarmentLook.dress,
      'p14': GarmentLook.jacket,
      'p15': GarmentLook.jeans,
      'p16': GarmentLook.anarkali,
      'p17': GarmentLook.shirt,
      'p18': GarmentLook.dress,
      'p19': GarmentLook.leggings,
      'p20': GarmentLook.sweatshirt,
      'p21': GarmentLook.jeans,
      'p22': GarmentLook.kurta,
      'p23': GarmentLook.polo,
      'p24': GarmentLook.dress,
    };
    expect({for (final p in Catalog.products) p.id: p.look}, looks);
  });

  test('every product has a photo in the app', () {
    for (final p in Catalog.products) {
      expect(p.imageAsset, 'assets/images/products/${p.id}.jpg');
      expect(File(p.imageAsset!).existsSync(), isTrue, reason: p.name);
    }
  });

  testWidgets('a product with a photo shows it, not the drawing', (tester) async {
    await tester.pumpWidget(app(ProductImage(product: Catalog.byId('p23')!, height: 170)));
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(GarmentArt), findsNothing);
  });

  testWidgets('with no photo it draws the garment, not an icon', (tester) async {
    final polo = drawn(Catalog.byId('p23')!);
    expect(polo.imageAsset, isNull);
    expect(polo.imageUrl, isNull);
    await tester.pumpWidget(app(ProductImage(product: polo, height: 170)));

    expect(find.byType(GarmentArt), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
    expect(find.bySemanticsLabel('Polo shirt, blue'), findsOneWidget);
    expect(tester.getSize(find.byType(GarmentArt)), const Size(150, 170));
  });

  testWidgets('a photo that fails to load falls back to the drawing', (tester) async {
    const product = Product(
      id: 'x',
      name: 'Missing photo',
      brandId: 'gap',
      garment: Garment.top,
      look: GarmentLook.tee,
      styles: [],
      priceNpr: 1,
      popularity: 1,
      colorValue: 0xFF1E40AF,
      imageAsset: 'assets/images/products/missing.jpg',
    );
    await tester.pumpWidget(app(const ProductImage(product: product, height: 170)));
    await tester.pumpAndSettle();
    expect(find.byType(GarmentArt), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a light garment draws an outline and a dark one does not', (tester) async {
    PaintPattern outline(Color color) =>
        paints..path(color: GarmentPainter.outlineColor(color), style: PaintingStyle.stroke, strokeWidth: 4);

    final white = drawn(Catalog.byId('p22')!);
    await tester.pumpWidget(app(ProductImage(product: white, height: 170)));
    expect(artPaint(), outline(Color(white.colorValue)));

    final navy = drawn(Catalog.byId('p02')!);
    await tester.pumpWidget(app(ProductImage(product: navy, height: 170)));
    expect(artPaint(), isNot(outline(Color(navy.colorValue))));
  });

  testWidgets('every card draws in dark mode without throwing', (tester) async {
    ThemeController.instance.value = AppAppearance.dark;
    for (final product in Catalog.products) {
      await tester.pumpWidget(app(ProductCard(product: drawn(product), recommendedSize: 'XXL', onTap: () {})));
      expect(tester.takeException(), isNull, reason: product.name);
      final painter = painterOf(tester);
      expect(painter.dark, isTrue);
      // Near-black clothes must not vanish into the dark background.
      if (product.id == 'p13') {
        expect(GarmentPainter.needsOutline(painter.color, painter.background), isTrue);
      }
    }
  });

  test('repaints only when the look, colour or brightness changes', () {
    GarmentPainter painter({GarmentLook look = GarmentLook.tee, Color color = Colors.red, bool dark = false}) =>
        GarmentPainter(look: look, color: color, dark: dark, background: dark ? Colors.black : Colors.white);

    expect(painter().shouldRepaint(painter()), isFalse);
    expect(painter(look: GarmentLook.polo).shouldRepaint(painter()), isTrue);
    expect(painter(color: Colors.blue).shouldRepaint(painter()), isTrue);
    expect(painter(dark: true).shouldRepaint(painter()), isTrue);
  });
}
