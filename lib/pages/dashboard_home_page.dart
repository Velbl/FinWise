import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/analytics_data.dart';
import '../models/goal.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../utils/app_nav.dart';
import '../widgets/add_spending_sheet.dart';
import '../widgets/settings_button.dart';
import 'budget_config_page.dart';
import 'goals_page.dart';
import 'monthly_update_page.dart';
import 'net_worth_breakdown_page.dart';
import 'statistics_page.dart';

/// The "control room" Home — a dense grid of instrument tiles (status strip,
/// gauges, sparklines) that reads at a glance. Pure presentation over
/// [FinanceDataProvider]; tiles tap through to their domain pages.
class DashboardHomePage extends StatelessWidget {
  const DashboardHomePage({super.key});

  // SCADA status palette.
  static const _bg = Color(0xFF14161F);
  static const _card = Color(0xFF1E2432);
  static const _mint = Color(0xFF4ECDC4);
  static const _green = Color(0xFF2ECC71);
  static const _amber = Color(0xFFFFB84D);
  static const _red = Color(0xFFFF6B6B);
  static const _grey = Color(0xFF6B7280);
  static const _muted = Color(0xFF9CA3AF);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _card,
        elevation: 0,
        title: const Text(
          'FinWise',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: const [SettingsButton()],
      ),
      body: Consumer<FinanceDataProvider>(
        builder: (context, provider, _) {
          return ListenableBuilder(
            listenable: AppSettingsService(),
            builder: (context, __) => _buildBody(context, provider),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'home-add-spending',
        onPressed: () => showAddSpendingSheet(context),
        icon: const Icon(Icons.add),
        label: Text(AppLocalizations.of(context).fabSpending),
      ),
    );
  }

  Widget _buildBody(BuildContext context, FinanceDataProvider provider) {
    final settings = AppSettingsService();
    final nw = provider.networthData ?? const [];
    final hasNw = nw.isNotEmpty;

    // --- Net worth ---
    final netWorth =
        provider.currentNetWorth ?? (hasNw ? nw.last.networth : 0.0);
    final prevNw = nw.length >= 2 ? nw[nw.length - 2].networth : null;
    final mom = prevNw != null ? netWorth - prevNw : 0.0;
    final momPct = (prevNw != null && prevNw != 0) ? (mom / prevNw * 100) : 0.0;
    final trend = nw.map((d) => d.networth).toList();

    // --- Budget burn (this month) ---
    final plan = provider.budgetPlanData;
    final variableBudget =
        provider.planLife ?? (plan?['life'] as double?) ?? 0.0;
    final spent = provider.actualLifeExpenses ?? 0.0;
    final burn = variableBudget > 0 ? spent / variableBudget : 0.0;
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysLeft = daysInMonth - now.day;
    final elapsed = now.day / daysInMonth;
    final burnColor = variableBudget <= 0
        ? _grey
        : (burn > 1 ? _red : (burn > elapsed + 0.1 ? _amber : _green));
    // --- Savings plan (Budget Savings %) ---
    final savingsPct = (plan?['savingsPercent'] as double?) ?? 0.0;

    // --- Open month: income left vs. spent ---
    // What the open month adds to Savings in Net Worth: Income − (Fixed −
    // goal contributions) − Variable − net Contributions. Taken as the change
    // in Savings from the previous row, so it matches the sheet exactly.
    final open = hasNw ? nw.last : null;
    final monthIncome = open?.incomes ?? 0.0;
    final monthLeft = open == null
        ? 0.0
        : (nw.length >= 2
            ? open.savings - nw[nw.length - 2].savings
            : open.incomes - open.expenses - open.life);
    final monthSpent = monthIncome - monthLeft;
    final leftPct = monthIncome > 0 ? monthLeft / monthIncome * 100 : 0.0;
    final spentPct = monthIncome > 0 ? monthSpent / monthIncome * 100 : 0.0;
    final leftColor =
        monthLeft < 0 ? _red : (leftPct >= savingsPct ? _green : _amber);

    // --- Portfolio / goals / loans ---
    final portfolio = provider.portfolioData;
    final goals = (provider.goals ?? const <Goal>[])
        .where((g) => !g.isEmergencyFund)
        .toList();
    final loans = provider.loans ?? const [];

    return RefreshIndicator(
      color: _mint,
      backgroundColor: _card,
      onRefresh: () => provider.loadAnalyticsData(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          _netWorthHero(context, settings, netWorth, mom, momPct, trend, nw),
          const SizedBox(height: 12),
          // Priority instruments: budget burn + savings rate (flat strip).
          _budgetSavingsStrip(
            context: context,
            settings: settings,
            burn: burn,
            burnColor: burnColor,
            spent: spent,
            variableBudget: variableBudget,
            daysLeft: daysLeft,
            savingsPct: savingsPct,
            monthSpent: monthSpent,
            spentPct: spentPct,
            monthLeft: monthLeft,
            leftPct: leftPct,
            leftColor: leftColor,
            hasIncome: monthIncome > 0,
            nw: nw,
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _portfolioTile(context, settings, portfolio)),
                const SizedBox(width: 12),
                Expanded(
                    child: _mixTile(
                        context, settings, hasNw ? nw.last : null, nw)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _goalsTile(context, goals)),
                const SizedBox(width: 12),
                Expanded(child: _loansTile(context, settings, loans)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _tile(
            onTap: () => _push(context, BudgetConfigPage(actualLife: spent)),
            child: _tileHeader(Icons.tune,
                AppLocalizations.of(context).navBudget.toUpperCase(), _mint),
          ),
          const SizedBox(height: 16),
          _monthlyUpdateButton(context),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------
  // Net worth hero
  // -------------------------------------------------------------------
  Widget _netWorthHero(
    BuildContext context,
    AppSettingsService settings,
    double netWorth,
    double mom,
    double momPct,
    List<double> trend,
    List nw,
  ) {
    final up = mom >= 0;
    final changeColor = up ? _green : _red;
    return _tile(
      onTap: nw.isEmpty
          ? null
          : () => _push(
                context,
                StatisticsPage(
                  analyticsData: AnalyticsData.fromNetworthData(List.from(nw)),
                ),
              ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppLocalizations.of(context).dashNetWorth,
              style: const TextStyle(
                  color: _muted, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          _amount(settings.formatCurrency(netWorth), 34),
          if (mom != 0) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${up ? '+' : '−'}${settings.formatCurrency(mom.abs())} '
                  '(${up ? '+' : '−'}${momPct.abs().toStringAsFixed(1)}%)',
                  style: TextStyle(
                      color: changeColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600),
                ),
                Text(AppLocalizations.of(context).dashVsLastMonth,
                    style: const TextStyle(color: _muted, fontSize: 11)),
              ],
            ),
          ],
          if (trend.length >= 2) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 44,
              width: double.infinity,
              child: CustomPaint(painter: _SparklinePainter(trend, _mint)),
            ),
          ],
        ],
      ),
    );
  }

  // -------------------------------------------------------------------
  // Tiles
  // -------------------------------------------------------------------
  // -------------------------------------------------------------------
  // Budget-used / savings-rate strip (replaces the two semicircle gauges)
  // -------------------------------------------------------------------
  Widget _budgetSavingsStrip({
    required BuildContext context,
    required AppSettingsService settings,
    required double burn,
    required Color burnColor,
    required double spent,
    required double variableBudget,
    required int daysLeft,
    required double savingsPct,
    required double monthSpent,
    required double spentPct,
    required double monthLeft,
    required double leftPct,
    required Color leftColor,
    required bool hasIncome,
    required List nw,
  }) {
    final t = AppLocalizations.of(context);
    final hasBudget = variableBudget > 0;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _stripCell(
                onTap: () => AppNav.goTo(AppNav.outcomes, 0),
                title: t.dashSpentThisMonth,
                bigValue: settings.formatCurrency(monthSpent),
                barColor: burnColor,
                barValue: burn,
                captions: [
                  if (hasIncome) t.dashOfIncome(spentPct.round()),
                ],
                // The bar measures variable spending against its plan, so
                // its label sits right above it.
                barLabel: hasBudget
                    ? t.dashVariableOfPlan(settings.formatCurrency(spent),
                        settings.formatCurrency(variableBudget))
                    : t.dashNoVariablePlan,
                barFooter: hasBudget ? t.dashDaysLeft(daysLeft) : null,
              ),
            ),
            const VerticalDivider(width: 1, color: Color(0xFF2A3142)),
            Expanded(
              child: _stripCell(
                onTap: nw.isEmpty
                    ? () => _push(context, BudgetConfigPage(actualLife: spent))
                    : () => _push(
                          context,
                          StatisticsPage(
                            analyticsData:
                                AnalyticsData.fromNetworthData(List.from(nw)),
                            initialMetric: 'savings',
                          ),
                        ),
                title: t.dashLeftThisMonth,
                titleColor: hasIncome ? leftColor : _muted,
                bigValue: settings.formatCurrency(monthLeft),
                barColor: leftColor,
                barValue: leftPct / 100,
                // Tick on the bar = the savings plan; the bar is the share
                // of income left.
                barTarget: savingsPct > 0 ? savingsPct / 100 : null,
                captions: const [],
                barLabel: hasIncome
                    ? t.dashSavedOfIncome(leftPct.round(), savingsPct.round())
                    : t.dashSavingsTarget(savingsPct.round()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stripCell({
    required VoidCallback onTap,
    required String title,
    required String bigValue,
    required Color barColor,
    required double barValue,
    required List<String> captions,
    String? barLabel,
    String? barFooter,
    double? barTarget,
    Color titleColor = _muted,
  }) {
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: barValue.clamp(0.0, 1.0),
        minHeight: 6,
        backgroundColor: _bg,
        valueColor: AlwaysStoppedAnimation<Color>(barColor),
      ),
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title,
                style: TextStyle(
                    color: titleColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(bigValue,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (final c in captions)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(c,
                    style: const TextStyle(color: _muted, fontSize: 11)),
              ),
            const Spacer(),
            if (barLabel != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(barLabel,
                    style: const TextStyle(color: Colors.white, fontSize: 11)),
              ),
            if (barTarget == null)
              bar
            else
              SizedBox(
                height: 12,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    bar,
                    Align(
                      alignment:
                          Alignment(barTarget.clamp(0.0, 1.0) * 2 - 1, 0),
                      child:
                          Container(width: 2, height: 12, color: Colors.white),
                    ),
                  ],
                ),
              ),
            if (barFooter != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(barFooter,
                    style: const TextStyle(color: _muted, fontSize: 11)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _portfolioTile(
      BuildContext context, AppSettingsService settings, portfolio) {
    final balance = portfolio?.summary.totalBalance ?? 0.0;
    final profit = portfolio?.summary.absoluteProfit ?? 0.0;
    final pos = profit >= 0;
    return _tile(
      onTap: () => AppNav.goTo(AppNav.portfolio, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tileHeader(
              Icons.pie_chart,
              AppLocalizations.of(context).dashPortfolio,
              const Color(0xFFB084CC)),
          const SizedBox(height: 12),
          _amount(settings.formatCurrency(balance), 20),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(pos ? Icons.arrow_upward : Icons.arrow_downward,
                  color: pos ? _green : _red, size: 13),
              Text(settings.formatCurrency(profit.abs()),
                  style: TextStyle(
                      color: pos ? _green : _red,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mixTile(
      BuildContext context, AppSettingsService settings, last, List nw) {
    final sav = (last?.savings ?? 0.0) as double;
    final pf = (last?.portfolio ?? 0.0) as double;
    final assets = (last?.assets ?? 0.0) as double;
    final total = sav + pf + assets;
    return _tile(
      onTap: (last == null || total <= 0)
          ? null
          : () => _push(
                context,
                NetWorthBreakdownPage(
                  savings: sav,
                  portfolio: pf,
                  assets: assets,
                  analyticsData: AnalyticsData.fromNetworthData(List.from(nw)),
                  selectedPeriod: TimePeriod.sixMonths,
                ),
              ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tileHeader(
              Icons.donut_small, AppLocalizations.of(context).dashMix, _mint),
          const SizedBox(height: 14),
          if (total <= 0)
            Text(AppLocalizations.of(context).dashNoData,
                style: const TextStyle(color: _muted, fontSize: 13))
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Row(
                children: [
                  _seg(sav / total, const Color(0xFF4A9FFF)),
                  _seg(pf / total, const Color(0xFFB084CC)),
                  _seg(assets / total, const Color(0xFFFF8C42)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _legend(AppLocalizations.of(context).mixSavings,
                const Color(0xFF4A9FFF), sav / total),
            _legend(AppLocalizations.of(context).mixPortfolio,
                const Color(0xFFB084CC), pf / total),
            _legend(AppLocalizations.of(context).mixAssets,
                const Color(0xFFFF8C42), assets / total),
          ],
        ],
      ),
    );
  }

  /// An amount that shrinks to its tile instead of breaking mid-number.
  Widget _amount(String text, double fontSize) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(text,
            style: TextStyle(
                color: Colors.white,
                fontSize: fontSize,
                fontWeight: FontWeight.bold)),
      );

  Widget _seg(double frac, Color color) => Expanded(
        flex: (frac * 1000).round().clamp(1, 1000),
        child: Container(height: 14, color: color),
      );

  Widget _legend(String label, Color color, double frac) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
            const Spacer(),
            Text('${(frac * 100).round()}%',
                style: const TextStyle(color: Colors.white, fontSize: 11)),
          ],
        ),
      );

  Widget _goalsTile(BuildContext context, List goals) {
    final active = goals.length;
    final avg = goals.isEmpty
        ? 0.0
        : goals.map((g) => g.progress as double).reduce((a, b) => a + b) /
            goals.length;
    return _tile(
      onTap: () => _push(context, const GoalsPage()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tileHeader(
              Icons.flag, AppLocalizations.of(context).dashGoals, _mint),
          const SizedBox(height: 12),
          Text(AppLocalizations.of(context).dashGoalsActive(active),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _progressBar(avg, _mint),
          const SizedBox(height: 4),
          Text(AppLocalizations.of(context).dashGoalsAvg((avg * 100).round()),
              style: const TextStyle(color: _muted, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _loansTile(
      BuildContext context, AppSettingsService settings, List loans) {
    final outstanding =
        loans.fold<double>(0.0, (s, l) => s + (l.remainingAmount as double));
    final avg = loans.isEmpty
        ? 0.0
        : loans
                .map((l) => (l.completionPercentage as int) / 100.0)
                .reduce((a, b) => a + b) /
            loans.length;
    return _tile(
      onTap: () => AppNav.goTo(AppNav.outcomes, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tileHeader(Icons.account_balance,
              AppLocalizations.of(context).dashLoans, _red),
          const SizedBox(height: 12),
          _amount(settings.formatCurrency(outstanding), 18),
          const SizedBox(height: 8),
          _progressBar(avg, _green),
          const SizedBox(height: 4),
          Text(
              loans.isEmpty
                  ? AppLocalizations.of(context).dashNoLoans
                  : AppLocalizations.of(context)
                      .dashLoansPaid((avg * 100).round()),
              style: const TextStyle(color: _muted, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _progressBar(double frac, Color color) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: frac.clamp(0, 1).toDouble(),
          minHeight: 6,
          backgroundColor: const Color(0xFF2A3142),
          valueColor: AlwaysStoppedAnimation(color),
        ),
      );

  Widget _monthlyUpdateButton(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: _mint,
            foregroundColor: const Color(0xFF14161F),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () => _push(context, const MonthlyUpdatePage()),
          icon: const Icon(Icons.calendar_month),
          label: Text(AppLocalizations.of(context).dashMonthlyUpdate,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      );

  // -------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------
  Widget _tile({
    required Widget child,
    VoidCallback? onTap,
    EdgeInsets padding = const EdgeInsets.all(16),
  }) {
    return Material(
      color: _card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }

  Widget _tileHeader(IconData icon, String label, Color color) => Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  color: _muted, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      );

  void _push(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;
  _SparklinePainter(this.values, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minV = values.reduce((a, b) => a < b ? a : b);
    final maxV = values.reduce((a, b) => a > b ? a : b);
    final range = (maxV - minV).abs() < 1e-9 ? 1.0 : (maxV - minV);
    final dx = size.width / (values.length - 1);

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = dx * i;
      final y = size.height - ((values[i] - minV) / range) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()..color = color.withValues(alpha: 0.12),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter old) => old.values != values;
}
