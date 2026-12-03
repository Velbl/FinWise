import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis_auth/googleapis_auth.dart' as auth;
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';

class GoogleAuthService {
  static final GoogleAuthService _instance = GoogleAuthService._internal();
  factory GoogleAuthService() => _instance;
  GoogleAuthService._internal();

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    // Only non-sensitive scopes, so the OAuth app can be published without
    // Google verification or a test-user list. drive.file covers the Sheets
    // and Drive calls on files this app created (the FinWise sheet, its
    // backups and exports), and discovery sees only those files.
    scopes: [
      'email',
      'https://www.googleapis.com/auth/drive.file',
    ],
    clientId:
        '24927221679-3qeujdhrass7sh5gf3fr0c44fvvoft6i.apps.googleusercontent.com',
    // Not supported by the web plugin.
    serverClientId: kIsWeb
        ? null
        : '24927221679-3qeujdhrass7sh5gf3fr0c44fvvoft6i.apps.googleusercontent.com',
  );

  GoogleSignInAccount? _currentUser;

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

  /// Get authenticated HTTP client for API calls.
  ///
  /// On the web the access token can arrive a moment after sign-in (or have
  /// to be requested for the scopes first), so `authenticatedClient()` may
  /// return null right after a successful sign-in. Retry a few times, asking
  /// for the scopes and re-signing in silently, before giving up.
  Future<auth.AuthClient?> getAuthenticatedClient() async {
    if (_currentUser == null) {
      return null;
    }

    const delays = [
      Duration.zero,
      Duration(milliseconds: 400),
      Duration(milliseconds: 1000),
      Duration(milliseconds: 2000),
    ];
    for (var attempt = 0; attempt < delays.length; attempt++) {
      if (attempt > 0) {
        await Future<void>.delayed(delays[attempt]);
        await _refreshWebAuthorization();
        if (_currentUser == null) return null;
      }
      try {
        final client = await _googleSignIn.authenticatedClient();
        if (client != null) return client;
        debugPrint('Authenticated client unavailable (attempt ${attempt + 1})');
      } catch (error) {
        debugPrint('Error getting authenticated client: $error');
      }
      if (!kIsWeb) return null; // retries only help on the web
    }
    return null;
  }

  Future<void> _refreshWebAuthorization() async {
    if (!kIsWeb) return;
    try {
      final scopes = _googleSignIn.scopes;
      if (!await _googleSignIn.canAccessScopes(scopes)) {
        await _googleSignIn.requestScopes(scopes);
      }
      final account = await _googleSignIn.signInSilently();
      if (account != null) _currentUser = account;
    } catch (error) {
      debugPrint('Error refreshing web authorization: $error');
    }
  }
}
