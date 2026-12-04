import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/finance_repository.dart';
import '../services/google_auth_service.dart';
import '../services/sheet_schema.dart';
import '../services/template_service.dart';
import 'main_navigation.dart';
import 'sheet_upgrade_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final GoogleAuthService _authService = GoogleAuthService();
  final TemplateService _templateService = TemplateService();
  bool _isLoading = false;
  String _loadingMessage = '';

  @override
  void initState() {
    super.initState();
    // Check sign-in status after the first frame is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkSignInStatus();
    });
  }

  Future<void> _checkSignInStatus() async {
    // Check if user is already signed in
    if (_authService.isSignedIn && mounted) {
      await _ensureSpreadsheetAndNavigate();
    }
  }

  /// Ensures user has a FinWise spreadsheet (creates one if needed) then navigates
  Future<void> _ensureSpreadsheetAndNavigate() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _loadingMessage = AppLocalizations.of(context).loginChecking;
    });

    try {
      // This method will throw with detailed error message if something fails.
      // Returns true for a brand-new user (fresh sheet) so we can onboard them.
      final isNewUser =
          await _templateService.ensureFinWiseSpreadsheetExistsOrThrow();

      // An existing sheet may still be on an older (or unknown) layout the
      // app can't read; send the user to the upgrade screen instead.
      if (!isNewUser) {
        final compatibility = await FinanceRepository().checkCompatibility();
        if (compatibility != SheetCompatibility.current) {
          if (!mounted) return;
          await Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => SheetUpgradePage(compatibility: compatibility),
            ),
          );
          return;
        }
      }

      // Success - navigate to home
      _navigateToHome(isNewUser: isNewUser);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadingMessage = '';
        });

        // Extract meaningful error message
        String errorMsg = e.toString();
        if (errorMsg.contains('Exception: ')) {
          errorMsg = errorMsg.replaceFirst('Exception: ', '');
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(AppLocalizations.of(context).loginSetupFailed(errorMsg)),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 8),
          ),
        );
      }
    }
  }

  void _navigateToHome({bool isNewUser = false}) {
    if (!mounted) return;

    // Use pushReplacement to prevent going back to login
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => MainNavigation(isNewUser: isNewUser),
      ),
    );
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _loadingMessage = AppLocalizations.of(context).loginSigningIn;
    });

    try {
      final account = await _authService.signIn();

      if (account != null && mounted) {
        // After successful sign-in, ensure spreadsheet exists
        await _ensureSpreadsheetAndNavigate();
      } else if (mounted) {
        setState(() {
          _isLoading = false;
          _loadingMessage = '';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).loginSignInFailed),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadingMessage = '';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(AppLocalizations.of(context).commonError(e.toString())),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14161F),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Minimalistic F Logo
                Image.asset(
                  'images/f_logo.png',
                  width: 100,
                  height: 100,
                ),
                const SizedBox(height: 32),

                // App Name
                const Text(
                  'FinWise',
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 12),

                // Tagline
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 18,
                      color: Color(0xFF9CA3AF),
                      letterSpacing: 0.5,
                    ),
                    children: [
                      TextSpan(
                          text: AppLocalizations.of(context).loginTaglineA),
                      TextSpan(
                        text: AppLocalizations.of(context).loginTaglineB,
                        style: const TextStyle(
                          color: Color(0xFF4ECDC4),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 80),

                // Loading state with message
                if (_isLoading) ...[
                  Column(
                    children: [
                      const SizedBox(
                        height: 48,
                        width: 48,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Color(0xFF4ECDC4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _loadingMessage,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF9CA3AF),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ] else ...[
                  // Google Sign In Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _handleGoogleSignIn,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF14161F),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.login, size: 24),
                          const SizedBox(width: 12),
                          Text(
                            AppLocalizations.of(context).loginContinueGoogle,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
