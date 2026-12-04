import 'package:fin_wise/l10n/app_localizations.dart';
import 'package:fin_wise/services/app_settings_service.dart';
import 'package:fin_wise/widgets/add_spending_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(List<List<Object>> saved) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showAddExpenseSheet(
              context,
              categories: const ['Groceries', 'Dining'],
              onAdd: (c, n, a) async {
                saved.add([c, n, a]);
                return null;
              },
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );

Future<void> _tapKeys(WidgetTester tester, List<String> keys) async {
  for (final k in keys) {
    await tester.tap(find.byKey(ValueKey('numpad-$k')));
    await tester.pump();
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettingsService().initialize();
  });

  testWidgets('amount, category, name; Add stays disabled until all are set',
      (tester) async {
    final saved = <List<Object>>[];
    await tester.pumpWidget(_app(saved));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    FilledButton add() =>
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Add'));
    expect(add().onPressed, isNull);

    await _tapKeys(tester, ['1', '2', '.', '5']);
    expect(find.text('€ 12.5'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('numpad-next')));
    await tester.pumpAndSettle();

    // Category step: the chips show, no category is preselected.
    await tester.tap(find.text('Dining'));
    await tester.pumpAndSettle();
    expect(add().onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'Lidl');
    await tester.pump();
    expect(add().onPressed, isNotNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(saved, [
      ['Dining', 'Lidl', 12.5]
    ]);
  });

  testWidgets('the next key needs an amount', (tester) async {
    await tester.pumpWidget(_app([]));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final next =
        tester.widget<FilledButton>(find.byKey(const ValueKey('numpad-next')));
    expect(next.onPressed, isNull);
  });
}
