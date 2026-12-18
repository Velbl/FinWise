import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'theme/fw_theme.dart';
import 'package:provider/provider.dart';
import 'services/google_auth_service.dart';
import 'services/app_settings_service.dart';
import 'l10n/app_localizations.dart';
import 'pages/login_page.dart';
import 'providers/finance_data_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize services
  await GoogleAuthService().init();
  await AppSettingsService().initialize();
  // Loads date symbols for every locale, including the Latin-script `sr_Latn`.
  await initializeDateFormatting();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // A new key per session discards the provider cache and the whole
    // navigation stack on sign-out, so nothing leaks into the next account.
    return ValueListenableBuilder<int>(
      valueListenable: GoogleAuthService().sessionEpoch,
      builder: (context, epoch, child) => ChangeNotifierProvider(
        key: ValueKey(epoch),
        create: (_) => FinanceDataProvider(),
        child: child,
      ),
      // Rebuild the app when the language (or other settings) changes so the
      // active locale updates live.
      child: ListenableBuilder(
        listenable: AppSettingsService(),
        builder: (context, _) {
          return MaterialApp(
            title: 'FinWise',
            theme: buildFwTheme(),
            locale: AppSettingsService().locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            // Sign in, then MainNavigation (the 5 domain tabs).
            home: const LoginPage(),
          );
        },
      ),
    );
  }
}
