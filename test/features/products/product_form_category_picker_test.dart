import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_app_mobile/core/constants/app_constants.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/categories/domain/entities/category.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';
import 'package:pos_app_mobile/features/products/presentation/widgets/product_form_dialog.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
      'ProductFormDialog uses searchable CategoryPickerSheet to pick a category',
      (WidgetTester tester) async {
    final List<Category> categories = List<Category>.generate(
      25,
      (int i) => Category(id: i + 1, name: 'kategori ${i + 1}'),
    );

    ProductInput? saved;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => ElevatedButton(
              onPressed: () async {
                saved = await ProductFormDialog.show(
                  context,
                  categories: categories,
                  title: 'Tambah Produk',
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Fill required name & price
    await tester.enterText(find.byType(TextField).at(0), 'Teh Botol');
    await tester.enterText(find.byType(TextField).at(2), '6000');

    // Open searchable category picker instead of full-height dropdown
    await tester.tap(find.text('— Tanpa Kategori —'));
    await tester.pumpAndSettle();

    // Search for category 22 with debounce
    await tester.enterText(find.byType(TextField).last, '22');
    await tester.pump(AppConstants.searchDebounceDuration);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kategori 22'));
    await tester.pumpAndSettle();

    expect(find.text('Kategori 22'), findsOneWidget);

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.name, 'Teh Botol');
    expect(saved!.price, 6000);
    expect(saved!.categoryId, 22);
  });
}
