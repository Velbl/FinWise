import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../services/finance_repository.dart';
import '../utils/amount_input.dart';
import 'budget_config_page.dart';

/// Optional first-run onboarding shown to brand-new users over the dashboard.
///
/// Lightweight and fully skippable: it captures the user's monthly income and
/// points them at the (already-seeded) budget defaults they can tweak now or
/// later. Nothing here is mandatory — closing it leaves the template defaults
/// in place, and everything is reachable again from the normal tabs.
class OnboardingPage extends StatefulWidget {
  /// Replay mode (settings menu): only the feature tour, no setup steps.
  final bool tourOnly;

  const OnboardingPage({super.key, this.tourOnly = false});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const _accent = Color(0xFF4ECDC4);
  static const _bg = Color(0xFF14161F);

  final PageController _controller = PageController();
  final TextEditingController _incomeController = TextEditingController();
  final FinanceRepository _repo = FinanceRepository();

  int _page = 0;
  bool _savingIncome = false;
  bool _incomeSaved = false;

  /// Feature tour cards: same icons as the bottom navigation.
  static const _tourCount = 5;

  /// Page layout: welcome, tour cards, income, budget (tour only: cards).
  int get _incomeIndex => 1 + _tourCount;
  int get _lastPage => widget.tourOnly ? _tourCount - 1 : _tourCount + 2;

  @override
  void dispose() {
    _controller.dispose();
    _incomeController.dispose();
    super.dispose();
  }

  void _finish() => Navigator.of(context).maybePop();

  Future<void> _next() async {
    if (!widget.tourOnly && _page == _incomeIndex) {
      await _saveIncome(); // persist before moving on / opening budget
    }
    if (_page >= _lastPage) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  /// Saves the entered income (if any). Safe to call repeatedly — it no-ops
  /// once saved or when the field is empty/invalid.
  Future<void> _saveIncome() async {
    if (_incomeSaved) return;
    final entered = parseAmount(_incomeController.text);
    if (entered == null || entered <= 0) return;
    setState(() => _savingIncome = true);
    final inEur = AppSettingsService().convertToEur(entered);
    final provider = context.read<FinanceDataProvider>();
    final ok = await _repo.setRecurringIncome('Income', inEur);
    // The entry may be written even when the budget sync fails.
    await provider.invalidateIncome();
    if (!mounted) return;
    setState(() {
      _savingIncome = false;
      _incomeSaved = ok;
    });
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).onboardIncomeError),
          backgroundColor: const Color(0xFFFF6B6B),
        ),
      );
    }
  }

  Future<void> _openBudget() async {
    await _saveIncome(); // so the budget's percent rows compute on real income
    if (!mounted) return;
    await Navigator.of(context).push(
      // Brand-new user: no spending logged yet, so actual life = 0.
      MaterialPageRoute(
        builder: (_) => const BudgetConfigPage(actualLife: 0),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: _finish,
            child: Text(AppLocalizations.of(context).commonSkip,
                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 15)),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView(
              controller: _controller,
              onPageChanged: (i) => setState(() => _page = i),
              children: [
                if (!widget.tourOnly) _welcomePage(),
                ..._tourPages(),
                if (!widget.tourOnly) ...[_incomePage(), _budgetPage()],
              ],
            ),
          ),
          // Give the field room while the keyboard is open.
          if (!keyboardOpen) _dots(),
          _bottomBar(compact: keyboardOpen),
        ],
      ),
    );
  }

  Widget _dots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i <= _lastPage; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == _page ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == _page ? _accent : const Color(0xFF3A3F50),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }

  Widget _bottomBar({bool compact = false}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, compact ? 8 : 16, 24, compact ? 8 : 28),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: FilledButton(
          onPressed: _savingIncome ? null : _next,
          style: FilledButton.styleFrom(
            backgroundColor: _accent,
            foregroundColor: const Color(0xFF14161F),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: _savingIncome
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Color(0xFF14161F)),
                )
              : Text(
                  _page == _lastPage
                      ? (widget.tourOnly
                          ? AppLocalizations.of(context).tourDone
                          : AppLocalizations.of(context).commonGetStarted)
                      : AppLocalizations.of(context).commonContinue,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
        ),
      ),
    );
  }

  Widget _scaffoldPage({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? child,
  }) {
    // Scrollable, so the open keyboard can't cover the field: the content
    // stays centred while it fits and scrolls once it doesn't.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: _accent, size: 36),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                subtitle,
                style: const TextStyle(
                    color: Color(0xFF9CA3AF), fontSize: 15, height: 1.4),
              ),
              if (child != null) ...[
                const SizedBox(height: 28),
                child,
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  ButtonStyle get _segmentStyle => SegmentedButton.styleFrom(
        foregroundColor: Colors.white,
        selectedForegroundColor: _bg,
        selectedBackgroundColor: _accent,
        side: const BorderSide(color: Color(0xFF3A3F50)),
      );

  List<Widget> _tourPages() {
    final t = AppLocalizations.of(context);
    final cards = [
      _TourCard(Icons.payments, t.tourIncomesTitle, t.tourIncomesBody),
      _TourCard(Icons.shopping_cart, t.tourOutcomesTitle, t.tourOutcomesBody),
      _TourCard(Icons.dashboard_rounded, t.tourHomeTitle, t.tourHomeBody),
      _TourCard(Icons.house, t.tourAssetsTitle, t.tourAssetsBody),
      _TourCard(Icons.trending_up, t.tourPortfolioTitle, t.tourPortfolioBody),
    ];
    return [
      for (final c in cards)
        _scaffoldPage(icon: c.icon, title: c.title, subtitle: c.body),
    ];
  }

  Widget _welcomePage() {
    final t = AppLocalizations.of(context);
    final settings = AppSettingsService();
    return _scaffoldPage(
      icon: Icons.savings_outlined,
      title: t.onboardWelcomeTitle,
      subtitle: t.onboardWelcomeBody,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(t.onboardLanguageLabel),
          SegmentedButton<String>(
            key: const Key('onboardLanguage'),
            showSelectedIcon: false,
            style: _segmentStyle,
            segments: [
              for (final entry in AppSettingsService.supportedLanguages.entries)
                ButtonSegment(value: entry.key, label: Text(entry.value)),
            ],
            selected: {settings.languageCode},
            // The app root listens to the settings, so the whole onboarding
            // is translated at once.
            onSelectionChanged: (s) => settings.setLanguage(s.first),
          ),
        ],
      ),
    );
  }

  Future<void> _selectCurrency(Currency currency) async {
    await AppSettingsService().setCurrency(currency);
    if (!mounted) return;
    // A saved amount was converted with the old currency: save it again.
    setState(() => _incomeSaved = false);
  }

  Widget _incomePage() {
    final t = AppLocalizations.of(context);
    final currency = AppSettingsService().currency;
    return _scaffoldPage(
      icon: Icons.payments_outlined,
      title: t.onboardIncomeTitle,
      subtitle: t.onboardIncomeBody,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(t.onboardCurrencyLabel),
          SegmentedButton<Currency>(
            key: const Key('onboardCurrency'),
            showSelectedIcon: false,
            style: _segmentStyle,
            segments: [
              for (final c in const [Currency.eur, Currency.rsd, Currency.usd])
                ButtonSegment(value: c, label: Text(c.code)),
            ],
            selected: {currency},
            onSelectionChanged: (s) => _selectCurrency(s.first),
          ),
          const SizedBox(height: 8),
          Text(
            t.onboardCurrencyHint,
            style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
          ),
          const SizedBox(height: 20),
          TextField(
            key: const Key('onboardIncome'),
            controller: _incomeController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            // Keep the field and the button under it above the keyboard.
            scrollPadding: const EdgeInsets.only(bottom: 120),
            onChanged: (_) => _incomeSaved = false,
            style: const TextStyle(color: Colors.white, fontSize: 18),
            decoration: InputDecoration(
              labelText: t.onboardIncomeLabel,
              labelStyle: const TextStyle(color: Color(0xFF9CA3AF)),
              prefixText: '${currency.symbol} ',
              prefixStyle: const TextStyle(color: _accent, fontSize: 18),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: _accent),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: _accent, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _budgetPage() {
    final t = AppLocalizations.of(context);
    return _scaffoldPage(
      icon: Icons.pie_chart_outline,
      title: t.onboardBudgetTitle,
      subtitle: t.onboardBudgetBody,
      child: OutlinedButton.icon(
        onPressed: _openBudget,
        style: OutlinedButton.styleFrom(
          foregroundColor: _accent,
          side: const BorderSide(color: _accent),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
        icon: const Icon(Icons.tune, size: 18),
        label: Text(t.onboardReviewBudget),
      ),
    );
  }
}

class _TourCard {
  final IconData icon;
  final String title;
  final String body;
  const _TourCard(this.icon, this.title, this.body);
}
