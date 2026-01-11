import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/google_auth_service.dart';
import 'services/google_sheets_service.dart';
import 'services/app_settings_service.dart';
import 'models/networth_data.dart';
import 'widgets/networth_chart.dart';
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

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => FinanceDataProvider(),
      child: MaterialApp(
        title: 'Fine Wise',
        theme: ThemeData(
          // This is the theme of your application.
          //
          // TRY THIS: Try running your application with "flutter run". You'll see
          // the application has a blue toolbar. Then, without quitting the app,
          // try changing the seedColor in the colorScheme below to Colors.green
          // and then invoke "hot reload" (save your changes or press the "hot
          // reload" button in a Flutter-supported IDE, or press "r" if you used
          // the command line to start the app).
          //
          // Notice that the counter didn't reset back to zero; the application
          // state is not lost during the reload. To reset the state, use hot
          // restart instead.
          //
          // This works for code too, not just values: Most code changes can be
          // tested with just a hot reload.
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        home: const LoginPage(), // Login page - shows first, then navigates to AnalyticsPage after sign in
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final GoogleAuthService _authService = GoogleAuthService();
  final GoogleSheetsService _sheetsService = GoogleSheetsService();

  bool _isSignedIn = false;
  bool _isLoading = false;
  String _statusMessage = 'Please sign in to access your financial data';
  List<List<dynamic>>? _sheetData;

  @override
  void initState() {
    super.initState();
    _checkSignInStatus();
  }

  void _checkSignInStatus() {
    setState(() {
      _isSignedIn = _authService.isSignedIn;
      if (_isSignedIn) {
        _statusMessage = 'Signed in as ${_authService.currentUser?.email}';
      }
    });
  }

  Future<void> _handleSignIn() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Signing in...';
    });

    final account = await _authService.signIn();

    setState(() {
      _isLoading = false;
      if (account != null) {
        _isSignedIn = true;
        _statusMessage = 'Signed in as ${account.email}';
      } else {
        _statusMessage = 'Sign in failed. Please try again.';
      }
    });
  }

  Future<void> _handleSignOut() async {
    await _authService.signOut();
    setState(() {
      _isSignedIn = false;
      _statusMessage = 'Signed out successfully';
      _sheetData = null;
    });
  }

  Future<void> _fetchNetworthData() async {
    if (!_isSignedIn) {
      setState(() {
        _statusMessage = 'Please sign in first';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'Fetching Networth data...';
    });

    final data = await _sheetsService.fetchNetworthData();

    setState(() {
      _isLoading = false;
      if (data != null && data.isNotEmpty) {
        _statusMessage = 'Networth data loaded successfully';
        // Navigate to chart page
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => NetworthChartPage(data: data),
          ),
        );
      } else {
        _statusMessage = 'No Networth data found';
      }
    });
  }

  Future<void> _fetchSheetData() async {
    if (!_isSignedIn) {
      setState(() {
        _statusMessage = 'Please sign in first';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'Searching for FinWise spreadsheet...';
    });

    // Find the FinWise spreadsheet
    final spreadsheet = await _sheetsService.findSpreadsheetByName('FinWise');

    if (spreadsheet == null) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'No available spreadsheet';
        _sheetData = null;
      });
      return;
    }

    setState(() {
      _statusMessage = 'Found "${spreadsheet.name}", fetching metadata...';
    });

    // Get spreadsheet metadata to find sheet names
    final metadata = await _sheetsService.getSpreadsheetMetadata(
      spreadsheetId: spreadsheet.id!,
    );

    if (metadata == null || metadata.sheets == null || metadata.sheets!.isEmpty) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'No available spreadsheet';
        _sheetData = null;
      });
      return;
    }

    // Get the first sheet name
    final firstSheet = metadata.sheets!.first;
    final sheetName = firstSheet.properties?.title ?? 'Sheet1';

    setState(() {
      _statusMessage = 'Fetching data from "$sheetName"...';
    });

    // Fetch data from the first sheet
    final data = await _sheetsService.fetchSheetData(
      spreadsheetId: spreadsheet.id!,
      range: '$sheetName!A:Z',
    );

    setState(() {
      _isLoading = false;
      if (data != null && data.isNotEmpty) {
        _sheetData = data;
        _statusMessage = '"${spreadsheet.name}" is successfully fetched.';
      } else {
        _statusMessage = 'No available spreadsheet';
        _sheetData = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
        actions: [
          if (_isSignedIn)
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: _handleSignOut,
              tooltip: 'Sign Out',
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(
                      _isSignedIn ? Icons.check_circle : Icons.account_circle,
                      size: 48,
                      color: _isSignedIn ? Colors.green : Colors.grey,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _statusMessage,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (!_isSignedIn)
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _handleSignIn,
                icon: const Icon(Icons.login),
                label: const Text('Sign in with Google'),
              ),
            if (_isSignedIn) ...[
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _fetchSheetData,
                icon: const Icon(Icons.cloud_download),
                label: const Text('Fetch Spreadsheet Data'),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _fetchNetworthData,
                icon: const Icon(Icons.show_chart),
                label: const Text('View Networth Chart'),
              ),
              const SizedBox(height: 16),
            ],
            if (_isLoading)
              const Center(child: CircularProgressIndicator()),
            if (_sheetData != null) ...[
              const SizedBox(height: 16),
              Text(
                'Spreadsheet Data Preview:',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Card(
                  child: ListView.builder(
                    itemCount: _sheetData!.length > 10 ? 10 : _sheetData!.length,
                    itemBuilder: (context, index) {
                      final row = _sheetData![index];
                      return ListTile(
                        title: Text(
                          row.join(' | '),
                          style: index == 0
                              ? const TextStyle(fontWeight: FontWeight.bold)
                              : null,
                        ),
                      );
                    },
                  ),
                ),
              ),
              Text(
                'Showing first ${_sheetData!.length > 10 ? 10 : _sheetData!.length} of ${_sheetData!.length} rows',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class NetworthChartPage extends StatelessWidget {
  final List<NetworthData> data;

  const NetworthChartPage({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Net Worth Chart'),
      ),
      body: ListenableBuilder(
        listenable: AppSettingsService(),
        builder: (context, child) => NetworthChart(data: data),
      ),
    );
  }
}
