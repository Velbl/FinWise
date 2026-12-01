import 'package:fin_wise/l10n/app_localizations.dart';
import 'package:fin_wise/main.dart';
import 'package:fin_wise/pages/login_page.dart';
import 'package:fin_wise/pages/sheet_upgrade_page.dart';
import 'package:fin_wise/providers/finance_data_provider.dart';
import 'package:fin_wise/services/app_settings_service.dart';
import 'package:fin_wise/services/finance_repository.dart';
import 'package:fin_wise/services/google_auth_service.dart';
import 'package:fin_wise/services/sheet_schema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fin_wise/services/tax/tax_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const signInChannel = MethodChannel('plugins.flutter.io/google_sign_in');

  setUp(() async {
    // JMBG and address must not outlive the session.
    FlutterSecureStorage.setMockInitialValues({'taxProfile': '{"jmbg":"1"}'});
    SharedPreferences.setMockInitialValues({
      'currency': 'RSD',
      'fixedExpensesLastModified': '2026-01-01',
    });
    await AppSettingsService().initialize();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(signInChannel, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(signInChannel, null);
  });

  Widget app(SheetCompatibility compatibility, {String language = 'en'}) =>
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SheetUpgradePage(compatibility: compatibility),
      );

  testWidgets('legacy sheet offers the upgrade in both languages',
      (tester) async {
    await tester.pumpWidget(app(SheetCompatibility.legacy));
    await tester.pumpAndSettle();
    expect(find.text('Upgrade now'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);

    await tester.pumpWidget(app(SheetCompatibility.legacy, language: 'sr'));
    await tester.pumpAndSettle();
    expect(find.text('Nadogradi sada'), findsOneWidget);
  });

  testWidgets('outdated template offers the in-place upgrade', (tester) async {
    await tester.pumpWidget(app(SheetCompatibility.outdated));
    await tester.pumpAndSettle();
    expect(find.textContaining('A backup'), findsOneWidget);

    // Signed out, so upgrade() fails before any request is made.
    await tester.tap(find.text('Upgrade now'));
    await tester.pumpAndSettle();
    expect(find.textContaining('did not finish'), findsOneWidget);
    expect(find.textContaining('Not signed in'), findsOneWidget);
  });

  testWidgets('unrecognized sheet never offers migration', (tester) async {
    await tester.pumpWidget(app(SheetCompatibility.unrecognized));
    await tester.pumpAndSettle();
    expect(find.text('Upgrade now'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('failed migration reports it and allows a retry', (tester) async {
    // Signed out, so migrate() fails before any request is made.
    await tester.pumpWidget(app(SheetCompatibility.legacy));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upgrade now'));
    await tester.pumpAndSettle();

    expect(find.textContaining('MIGRATION FAILED'), findsOneWidget);
    expect(find.textContaining('The upgrade was not applied'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('sign-out resets navigation, provider and account data',
      (tester) async {
    await GoogleAuthService().init();
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final before = Provider.of<FinanceDataProvider>(
      tester.element(find.byType(LoginPage)),
      listen: false,
    );
    tester.state<NavigatorState>(find.byType(Navigator)).push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('inner page')),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text('inner page'), findsOneWidget);

    await FinanceRepository().signOut();
    await tester.pumpAndSettle();

    expect(find.text('inner page'), findsNothing);
    final after = Provider.of<FinanceDataProvider>(
      tester.element(find.byType(LoginPage)),
      listen: false,
    );
    expect(identical(before, after), isFalse);
    // A load finishing late must not throw on the disposed provider.
    expect(before.clearAllCache, returnsNormally);

    expect(AppSettingsService().fixedExpensesLastModified, isNull);
    expect(AppSettingsService().currency, Currency.rsd);
    expect((await TaxProfileStore().load()).jmbg, isEmpty);
  });
}
