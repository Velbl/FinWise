import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/analytics_data.dart';
import '../providers/finance_data_provider.dart';
import '../services/app_settings_service.dart';
import '../widgets/settings_button.dart';
import 'budget_config_page.dart';
import 'goals_page.dart';
import 'life_expenses_page.dart';
import 'loans_page.dart';
import 'monthly_update_page.dart';
import 'net_worth_breakdown_page.dart';
import 'portfolio_page.dart';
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

    // --- Savings rate ---
    final savingsPct = (plan?['savingsPercent'] as double?) ?? 0.0;
    final investPct = (plan?['investmentsPercent'] as double?) ?? 0.0;
    final savingsRate = savingsPct + investPct;
    final savingsColor =
        savingsRate >= 20 ? _green : (savingsRate >= 10 ? _amber : _red);
    // Absolute saved this month = planned savings + investments amounts.
    final savedAmount = ((plan?['savings'] as double?) ?? 0) +
        ((plan?['investments'] as double?) ?? 0);

    // --- Month-over-month deltas for the strip ---
    final prevPlan = provider.previousMonthPlan;
    final lastSpent = provider.lastMonthLifeExpenses;
    final lastBudget = (prevPlan?['life'] as double?) ?? 0.0;
    final lastBurn =
        (lastBudget > 0 && lastSpent != null) ? lastSpent / lastBudget : null;
    // Change in budget-used share, in percentage points (negative = spending
    // a smaller share than last month).
    final budgetDeltaPp = (variableBudget > 0 && lastBurn != null)
        ? (burn - lastBurn) * 100
        : null;
    final lastRate = prevPlan == null
        ? null
        : ((prevPlan['savingsPercent'] as double?) ?? 0) +
            ((prevPlan['investmentsPercent'] as double?) ?? 0);
    final savingsDeltaPp = lastRate != null ? savingsRate - lastRate : null;

    // --- Portfolio / goals / loans ---
    final portfolio = provider.portfolioData;
    final goals = provider.goals ?? const [];
    final loans = provider.loans ?? const [];

    return RefreshIndicator(
      color: _mint,
      backgroundColor: _card,
      onRefresh: () => provider.loadAnalyticsData(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _statusStrip(
            t: AppLocalizations.of(context),
            burnColor: burnColor,
            burnOver: burn > 1,
            hasBudget: variableBudget > 0,
            savingsColor: savingsColor,
            savingsRate: savingsRate,
            portfolio: portfolio,
          ),
          const SizedBox(height: 16),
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
            budgetDeltaPp: budgetDeltaPp,
            savingsRate: savingsRate,
            savingsColor: savingsColor,
            savedAmount: savedAmount,
            savingsDeltaPp: savingsDeltaPp,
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
          Row(
            children: [
              Expanded(child: _goalsTile(context, goals)),
              const SizedBox(width: 12),
              Expanded(child: _loansTile(context, settings, loans)),
            ],
          ),
          const SizedBox(height: 16),
          _monthlyUpdateButton(context),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------
  // Status strip
  // -------------------------------------------------------------------
  Widget _statusStrip({
    required AppLocalizations t,
    required Color burnColor,
    required bool burnOver,
    required bool hasBudget,
    required Color savingsColor,
    required double savingsRate,
    required portfolio,
  }) {
    final chips = <Widget>[];
    if (hasBudget) {
      chips.add(_chip(
        burnOver ? t.dashOverBudget : t.dashOnBudget,
        burnColor,
        burnOver ? Icons.warning_amber_rounded : Icons.check_circle,
      ));
    }
    chips.add(_chip(
      savingsRate >= 20
          ? 'Saving ${savingsRate.round()}%'
          : 'Low ${savingsRate.round()}%',
      savingsColor,
      savingsRate >= 20 ? Icons.trending_up : Icons.trending_down,
    ));
    if (portfolio != null && portfolio.summary.totalInvested > 0) {
      final pos = portfolio.summary.isPositive;
      chips.add(_chip(
        'Portfolio',
        pos ? _green : _red,
        pos ? Icons.arrow_upward : Icons.arrow_downward,
      ));
    }
    // Single line; scrolls horizontally rather than wrapping to a 2nd row.
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => chips[i],
      ),
    );
  }

  Widget _chip(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w600)),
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
          // Title + value on the left; month-over-month change top-right.
          // The left column keeps the value directly under the title even
          // though the MoM block is taller.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppLocalizations.of(context).dashNetWorth,
                        style: const TextStyle(
                            color: _muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text(
                      settings.formatCurrency(netWorth),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (mom != 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(AppLocalizations.of(context).dashVsLastMonth,
                        style: const TextStyle(color: _muted, fontSize: 11)),
                    const SizedBox(height: 3),
                    Text(
                      '${up ? '+' : '−'}${settings.formatCurrency(mom.abs())}',
                      style: TextStyle(
                          color: changeColor,
                          fontSize: 17,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${up ? '+' : '−'}${momPct.abs().toStringAsFixed(1)}%',
                      style: TextStyle(
                          color: changeColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
            ],
          ),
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
    required double? budgetDeltaPp,
    required double savingsRate,
    required Color savingsColor,
    required double savedAmount,
    required double? savingsDeltaPp,
    required List nw,
  }) {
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
                onTap: () => _push(context, const LifeExpensesPage()),
                title: AppLocalizations.of(context).dashBudgetUsed,
                bigValue: hasBudget ? '${(burn * 100).round()}%' : '—',
                barColor: burnColor,
                barValue: burn,
                captions: hasBudget
                    ? [
                        '${settings.formatCurrency(spent)} of '
                            '${settings.formatCurrency(variableBudget)}',
                        '$daysLeft days left',
                      ]
                    : const ['No budget set'],
                // Budget: spending a smaller share than last month is good.
                delta: _momDelta(
                    value: budgetDeltaPp, unit: '%', goodWhenUp: false),
              ),
            ),
            const VerticalDivider(width: 1, color: Color(0xFF2A2F3D)),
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
                title: AppLocalizations.of(context).dashSavingsRate,
                bigValue: '${savingsRate.round()}%',
                barColor: savingsColor,
                barValue: savingsRate / 100,
                captions: ['${settings.formatCurrency(savedAmount)} saved'],
                // Savings: a higher rate than last month is good.
                delta: _momDelta(
                    value: savingsDeltaPp, unit: '%', goodWhenUp: true),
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
    required Widget delta,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title,
                style: const TextStyle(
                    color: _muted, fontSize: 12, fontWeight: FontWeight.w600)),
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
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: barValue.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: _bg,
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
            const SizedBox(height: 8),
            delta,
          ],
        ),
      ),
    );
  }

  /// A "vs last mo: ±N{unit}" line; coloured green/red by whether the change
  /// is good (direction depends on the metric), grey when ~flat.
  Widget _momDelta({
    required double? value,
    required String unit,
    required bool goodWhenUp,
  }) {
    if (value == null) return const SizedBox.shrink();
    final up = value >= 0;
    final flat = value.abs() < 0.5;
    final good = goodWhenUp ? up : !up;
    final color = flat ? _muted : (good ? _green : _red);
    final sign = up ? '+' : '−';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('vs last mo: ',
            style: TextStyle(color: _muted, fontSize: 11)),
        Text('$sign${value.abs().round()}$unit',
            style: TextStyle(
                color: color, fontSize: 11, fontWeight: FontWeight.w600)),
        if (!flat) ...[
          const SizedBox(width: 2),
          Icon(up ? Icons.arrow_upward : Icons.arrow_downward,
              color: color, size: 12),
        ],
      ],
    );
  }

  Widget _portfolioTile(
      BuildContext context, AppSettingsService settings, portfolio) {
    final balance = portfolio?.summary.totalBalance ?? 0.0;
    final profit = portfolio?.summary.absoluteProfit ?? 0.0;
    final pos = profit >= 0;
    return _tile(
      onTap: () => _push(context, const PortfolioPage()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tileHeader(Icons.pie_chart, 'PORTFOLIO', const Color(0xFFB084CC)),
          const SizedBox(height: 12),
          Text(settings.formatCurrency(balance),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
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
                  selectedPeriod: TimePeriod.all,
                ),
              ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tileHeader(Icons.donut_small, 'NET WORTH MIX', _mint),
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
            _legend('Savings', const Color(0xFF4A9FFF), sav / total),
            _legend('Portfolio', const Color(0xFFB084CC), pf / total),
            _legend('Assets', const Color(0xFFFF8C42), assets / total),
          ],
        ],
      ),
    );
  }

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
          _tileHeader(Icons.flag, 'GOALS', _mint),
          const SizedBox(height: 12),
          Text('$active active',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _progressBar(avg, _mint),
          const SizedBox(height: 4),
          Text('${(avg * 100).round()}% avg progress',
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
      onTap: () => _push(context, const LoansPage()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tileHeader(Icons.account_balance, 'LOANS', const Color(0xFF9B59B6)),
          const SizedBox(height: 12),
          Text(settings.formatCurrency(outstanding),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _progressBar(avg, const Color(0xFF9B59B6)),
          const SizedBox(height: 4),
          Text(
              loans.isEmpty
                  ? AppLocalizations.of(context).dashNoLoans
                  : '${(avg * 100).round()}% paid off',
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
