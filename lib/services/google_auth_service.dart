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
      'https://www.googleapis.com/auth/spreadsheets', // Changed from readonly to allow write
      'https://www.googleapis.com/auth/drive.file', // Changed to allow file creation
    ],
    clientId: '24927221679-3qeujdhrass7sh5gf3fr0c44fvvoft6i.apps.googleusercontent.com',
    serverClientId: '24927221679-3qeujdhrass7sh5gf3fr0c44fvvoft6i.apps.googleusercontent.com',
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
      print('Error signing in: $error');
      return null;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    _currentUser = null;
  }

  /// Get authenticated HTTP client for API calls
  Future<auth.AuthClient?> getAuthenticatedClient() async {
    if (_currentUser == null) {
      return null;
    }

    try {
      return await _googleSignIn.authenticatedClient();
    } catch (error) {
      print('Error getting authenticated client: $error');
      return null;
    }
  }
}
