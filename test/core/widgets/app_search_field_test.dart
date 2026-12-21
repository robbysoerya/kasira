import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_app_mobile/core/constants/app_constants.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/core/widgets/app_search_field.dart';

void main() {
  testWidgets('debounces rapid typing and fires clear/submit immediately',
      (WidgetTester tester) async {
    final TextEditingController controller = TextEditingController();
    addTearDown(controller.dispose);

    final List<String> received = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AppSearchField(
            controller: controller,
            hintText: 'Cari...',
            onChanged: received.add,
          ),
        ),
      ),
    );

    // Rapid keystrokes within debounce window only emit once after 300ms
    await tester.enterText(find.byType(TextField), 'k');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'ko');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'kopi');
    expect(received, isEmpty);

    await tester.pump(AppConstants.searchDebounceDuration);
    expect(received, <String>['kopi']);

    // Clearing fires immediately without waiting for debounce
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(received, <String>['kopi', '']);

    // Submitting flushes pending query immediately
    await tester.enterText(find.byType(TextField), 'gula');
    expect(received, <String>['kopi', '']);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(received, <String>['kopi', '', 'gula']);
  });
}
