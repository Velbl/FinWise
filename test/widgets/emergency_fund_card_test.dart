import 'package:fin_wise/l10n/app_localizations.dart';
import 'package:fin_wise/models/goal.dart';
import 'package:fin_wise/services/app_settings_service.dart';
import 'package:fin_wise/widgets/emergency_fund_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('RSD amounts fit on a phone', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await AppSettingsService().setCurrency(Currency.rsd);
    addTearDown(() => AppSettingsService().setCurrency(Currency.eur));
    tester.view.physicalSize = const Size(361, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: EmergencyFundCard(
          goal: Goal(
              id: 'f',
              name: kEmergencyFundName,
              targetAmount: 5000,
              currentAmount: 5000,
              monthlyAmount: 0),
          monthlyExpenses: 1000,
          onSetup: () {},
          onOpen: () {},
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
  });
}
