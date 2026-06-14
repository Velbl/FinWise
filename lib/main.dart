import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/google_auth_service.dart';
import 'services/app_settings_service.dart';
import 'pages/login_page.dart';
import 'providers/finance_data_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize services
  await GoogleAuthService().init();
  await AppSettingsService().initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => FinanceDataProvider(),
      child: MaterialApp(
        title: 'FinWise',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        // Sign in, then MainNavigation (the 5 domain tabs).
        home: const LoginPage(),
      ),
    );
  }
}
