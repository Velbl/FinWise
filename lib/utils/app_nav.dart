import 'package:flutter/foundation.dart';

/// Switches the bottom-navigation tab (and its segment) from anywhere, so a
/// Home tile opens the real tab instead of pushing a second copy of the page.
///
/// `MainNavigation` registers the handler while it is mounted.
class AppNav {
  AppNav._();

  static const int home = 0;
  static const int spending = 1; // 0 Spending Log · 1 Fixed
  static const int budget = 2; // 0 Plan · 1 Trends
  static const int loans = 3; // 0 Loans · 1 Goals
  static const int invest = 4; // 0 Portfolio · 1 Projection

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
