/// Capital gains for the Serbian PPDG-3R return: FIFO by holding, trade date,
/// NBS middle rates, commissions excluded. Calculation and XML structure
/// follow ibkr-porez (see THIRD_PARTY_NOTICES.md).
library capital_gains;

import '../domain/ledger.dart';
import '../domain/sheet_values.dart';
import 'nbs_rates.dart';
import 'serbian_calendar.dart';

const double kTaxRate = 0.15;

class HalfYear {
  final int year;
  final int half; // 1 or 2
  const HalfYear(this.year, this.half);

  /// The half-year that ended most recently.
  factory HalfYear.lastFinished(DateTime now) =>
      now.month > 6 ? HalfYear(now.year, 1) : HalfYear(now.year - 1, 2);

  DateTime get start => DateTime(year, half == 1 ? 1 : 7);
  DateTime get end => half == 1 ? DateTime(year, 6, 30) : DateTime(year, 12, 31);

  bool contains(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  /// 30 days after the period, moved past weekends and holidays.
  DateTime get dueDate {
    var date = DateTime(end.year, end.month, end.day + 30);
    while (!isWorkingDay(date)) {
      date = DateTime(date.year, date.month, date.day + 1);
    }
    return date;
  }

  @override
  bool operator ==(Object other) =>
      other is HalfYear && other.year == year && other.half == half;

  @override
  int get hashCode => Object.hash(year, half);
}

/// One sold slice of one purchase.
class GainEntry {
  final String symbol;
  final DateTime saleDate;
  final DateTime purchaseDate;
  final double units;
  final double saleValueRsd;
  final double purchaseValueRsd;
  final bool exempt;

  const GainEntry({
    required this.symbol,
    required this.saleDate,
    required this.purchaseDate,
    required this.units,
    required this.saleValueRsd,
    required this.purchaseValueRsd,
    required this.exempt,
  });

  double get gain => roundMoney(saleValueRsd - purchaseValueRsd);
}

/// Why a sale can't be declared.
class GainProblem {
  final String sale;

  /// Units without a purchase; 0 when original prices are missing instead.
  final double missingUnits;

  /// Trades without an original price.
  final List<String> dates;

  const GainProblem(this.sale, {this.missingUnits = 0, this.dates = const []});
}

class GainsReport {
  final HalfYear period;
  final List<GainEntry> entries;

  /// Problems that make the return wrong; no document may be produced.
  final List<GainProblem> problems;

  /// Sales that are outside the report (manual holdings without units).
  final List<String> excluded;

  const GainsReport({
    required this.period,
    this.entries = const [],
    this.problems = const [],
    this.excluded = const [],
  });

  // Exempt entries are listed in the return but not taxed.
  Iterable<GainEntry> get _taxed => entries.where((e) => !e.exempt);

  double get totalGain => roundMoney(
      _taxed.fold(0, (sum, e) => sum + (e.gain > 0 ? e.gain : 0)));
  double get totalLoss => roundMoney(
      _taxed.fold(0, (sum, e) => sum + (e.gain < 0 ? -e.gain : 0)));
  double get base =>
      totalGain > totalLoss ? roundMoney(totalGain - totalLoss) : 0;
  double get tax => roundMoney(base * kTaxRate);

  bool get canFile => entries.isNotEmpty && problems.isEmpty;
}

double roundMoney(double value) {
  // The nudge undoes binary noise, so 1.005 rounds up like on paper.
  final scaled = value * 100;
  final nudge = scaled >= 0 ? 1e-7 : -1e-7;
  return (scaled + nudge).roundToDouble() / 100;
}

/// Held for at least ten years (29 February counts as 28).
bool isHoldingExempt(DateTime bought, DateTime sold) {
  final year = bought.year + 10;
  final leap = bought.month == 2 && bought.day == 29;
  final limit = leap && DateTime(year, 2, 29).month != 2
      ? DateTime(year, 2, 28)
      : DateTime(year, bought.month, bought.day);
  return !DateTime(sold.year, sold.month, sold.day).isBefore(limit);
}

/// [symbols] maps a holding (lower case) to the issuer shown in the return.
Future<GainsReport> buildGainsReport({
  required List<LedgerTrade> ledger,
  required HalfYear period,
  required NbsRates rates,
  Map<String, String> symbols = const {},
}) async {
  final problems = <GainProblem>[];
  final excluded = <String>[];
  final entries = <GainEntry>[];

  String symbolOf(LedgerTrade trade) =>
      symbols[trade.holding.toLowerCase()] ?? trade.holding;

  for (final match in matchSales(ledger)) {
    final sale = match.sale;
    if (!period.contains(sale.date)) continue;
    final label = '${sale.holding}, ${dateOut(sale.date)}';
    if (sale.units.abs() <= kUnitEpsilon) {
      excluded.add(label);
      continue;
    }
    if (!match.complete) {
      problems.add(GainProblem(label, missingUnits: match.unmatchedUnits));
      continue;
    }
    final unusable = [sale, for (final lot in match.lots) lot.buy]
        .where((trade) => !trade.hasOriginal);
    if (unusable.isNotEmpty) {
      problems.add(GainProblem(label,
          dates: unusable.map((t) => dateOut(t.date)).toSet().toList()));
      continue;
    }
    final saleRate = await rates.rate(sale.currency, sale.date);
    for (final lot in match.lots) {
      final buyRate = await rates.rate(lot.buy.currency, lot.buy.date);
      entries.add(GainEntry(
        symbol: symbolOf(sale),
        saleDate: sale.date,
        purchaseDate: lot.buy.date,
        units: lot.units,
        saleValueRsd: roundMoney(lot.units * sale.originalPrice * saleRate),
        purchaseValueRsd:
            roundMoney(lot.units * lot.buy.originalPrice * buyRate),
        exempt: isHoldingExempt(lot.buy.date, sale.date),
      ));
    }
  }
  return GainsReport(
    period: period,
    entries: entries,
    problems: problems,
    excluded: excluded,
  );
}
