import 'package:flutter/foundation.dart';

/// Switches the bottom-navigation tab (and its segment) from anywhere, so a
/// Home tile opens the real tab instead of pushing a second copy of the page.
///
/// `MainNavigation` registers the handler while it is mounted.
class AppNav {
  AppNav._();

  static const int incomes = 0;
  static const int outcomes = 1; // 0 Variable · 1 Fixed · 2 Loans
  static const int home = 2;
  static const int assets = 3;
  static const int portfolio = 4; // 0 Portfolio · 1 Projection

  static void Function(int tab, int? segment)? _handler;

  static void register(void Function(int tab, int? segment)? handler) =>
      _handler = handler;

  /// Returns false when no navigation shell is mounted (caller may push).
  static bool goTo(int tab, [int? segment]) {
    final h = _handler;
    if (h == null) {
      debugPrint('AppNav.goTo($tab, $segment): no navigation shell');
      return false;
    }
    h(tab, segment);
    return true;
  }
}
