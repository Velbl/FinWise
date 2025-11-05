/// Demo file showing how to integrate AnalyticsPage into your app
///
/// You can use this as a reference or directly run it as a standalone demo.
/// To run: Replace the `home:` parameter in main.dart with AnalyticsPage()
///
/// Example:
/// ```dart
/// import 'pages/analytics_page.dart';
///
/// // In your MaterialApp widget:
/// home: const AnalyticsPage(),
/// ```

import 'package:flutter/material.dart';
import 'analytics_page.dart';

void main() {
  runApp(const AnalyticsDemoApp());
}

class AnalyticsDemoApp extends StatelessWidget {
  const AnalyticsDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FinWise Analytics Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4ECDC4),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: const AnalyticsPage(),
    );
  }
}
