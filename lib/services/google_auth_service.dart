import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis_auth/googleapis_auth.dart' as auth;
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';

class GoogleAuthService {
  static final GoogleAuthService _instance = GoogleAuthService._internal();
  factory GoogleAuthService() => _instance;
  GoogleAuthService._internal();

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
      'https://www.googleapis.com/auth/spreadsheets', // read/write + create spreadsheets by id
      'https://www.googleapis.com/auth/drive.readonly', // search/list to discover an existing FinWise spreadsheet (drive.file only sees app-created files)
      'https://www.googleapis.com/auth/drive.file', // create loan-export files (drive.readonly can't write)
    ],
    clientId:
        '24927221679-3qeujdhrass7sh5gf3fr0c44fvvoft6i.apps.googleusercontent.com',
    // Not supported by the web plugin.
    serverClientId: kIsWeb
        ? null
        : '24927221679-3qeujdhrass7sh5gf3fr0c44fvvoft6i.apps.googleusercontent.com',
  );

  GoogleSignInAccount? _currentUser;

  GoogleSignInAccount? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;

  /// Initialize and check for existing sign-in
  Future<void> init() async {
    _googleSignIn.onCurrentUserChanged.listen((account) {
      _currentUser = account;
    });

    // Try to sign in silently on app start
    await _googleSignIn.signInSilently();
  }

  /// Sign in with Google
  Future<GoogleSignInAccount?> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      _currentUser = account;
      return account;
    } catch (error) {
      debugPrint('Error signing in: $error');
      return null;
    }
  }

  /// Changes whenever a session ends. The app root is keyed on it.
  final ValueNotifier<int> sessionEpoch = ValueNotifier<int>(0);

  /// Google sign-out only; UI code goes through `FinanceRepository.signOut`.
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    _currentUser = null;
  }

  void endSession() => sessionEpoch.value++;

  /// Get authenticated HTTP client for API calls
  Future<auth.AuthClient?> getAuthenticatedClient() async {
    if (_currentUser == null) {
      return null;
    }

    try {
      return await _googleSignIn.authenticatedClient();
    } catch (error) {
      debugPrint('Error getting authenticated client: $error');
      return null;
    }
  }
}
