import 'package:fin_wise/l10n/app_localizations.dart';
import 'package:fin_wise/pages/onboarding_page.dart';
import 'package:fin_wise/services/app_settings_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app root rebuilds on settings changes, as main.dart does.
Widget _app() => ListenableBuilder(
      listenable: AppSettingsService(),
      builder: (_, __) => MaterialApp(
        locale: AppSettingsService().locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const OnboardingPage(),
      ),
    );

Future<void> _toIncomePage(WidgetTester tester) async {
  // Welcome page, then the five tour cards.
  for (var i = 0; i < 6; i++) {
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettingsService().initialize();
  });
  tearDown(() async {
    await AppSettingsService().setLanguage('en');
    await AppSettingsService().setCurrency(Currency.eur);
  });

  testWidgets('the welcome page switches the language', (tester) async {
    await tester.pumpWidget(_app());
    expect(find.text('Continue'), findsOneWidget);

    await tester.tap(find.text('Srpski'));
    await tester.pumpAndSettle();

    expect(AppSettingsService().languageCode, 'sr');
    expect(find.text('Continue'), findsNothing);
    expect(find.text('Jezik'), findsOneWidget);
  });

  testWidgets('the income page picks the currency', (tester) async {
    await tester.pumpWidget(_app());
    await _toIncomePage(tester);

    await tester.tap(find.text('RSD').first);
    await tester.pumpAndSettle();

    expect(AppSettingsService().currency, Currency.rsd);
    final field =
        tester.widget<TextField>(find.byKey(const Key('onboardIncome')));
    expect(field.decoration?.prefixText, 'RSD ');
  });

  testWidgets('the income field stays visible above the keyboard',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await _toIncomePage(tester);

    // A typical phone keyboard: 300 of the 640 px.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.showKeyboard(find.byKey(const Key('onboardIncome')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final field = tester.getRect(find.byKey(const Key('onboardIncome')));
    expect(field.bottom, lessThanOrEqualTo(640 - 300));
  });

  testWidgets('the tour replays on its own and ends with Done', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: OnboardingPage(tourOnly: true),
      ),
    );
    expect(find.text('Incomes'), findsOneWidget);
    expect(find.byKey(const Key('onboardIncome')), findsNothing);

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Portfolio'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });
}
