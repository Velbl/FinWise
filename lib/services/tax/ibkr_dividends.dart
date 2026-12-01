/// Dividends of Interactive Brokers Activity Statements (CSV, English) and the
/// Serbian tax on them (PP OPO). Grouping follows ibkr-porez (see
/// THIRD_PARTY_NOTICES.md).
library ibkr_dividends;

import '../domain/sheet_values.dart';
import 'capital_gains.dart' show kTaxRate, roundMoney;
import 'ibkr_csv.dart';
import 'nbs_rates.dart';
import 'serbian_calendar.dart';

/// All dividends of one security paid on one day: one PP OPO return.
class DividendPayment {
  final String symbol;
  final DateTime date;
  final String currency;
  final double gross;

  /// Tax withheld abroad, never negative.
  final double withheld;

  /// The statement's own value of one unit of [currency], for currencies
  /// without an NBS rate.
  final String? baseCurrency;
  final double? baseRate;

  const DividendPayment({
    required this.symbol,
    required this.date,
    required this.currency,
    required this.gross,
    required this.withheld,
    this.baseCurrency,
    this.baseRate,
  });

  DateTime get dueDate => filingDeadline(date);
}

class DividendStatement {
  final List<DividendPayment> payments; // newest first

  /// Rows that can't be read.
  final List<String> unreadable;

  /// Withholding tax that belongs to no single payment, so it isn't credited.
  final List<String> uncredited;

  /// False when a file is not an Activity Statement.
  final bool recognized;

  const DividendStatement({
    this.payments = const [],
    this.unreadable = const [],
    this.uncredited = const [],
    this.recognized = true,
  });
}

class _Row {
  final bool isTax;
  final String symbol;
  final DateTime date;
  final String currency;
  final String description;
  final double amount;
  String? baseCurrency;
  double? baseRate;

  _Row({
    required this.isTax,
    required this.symbol,
    required this.date,
    required this.currency,
    required this.description,
    required this.amount,
  });

  String get id => '$isTax|$currency|$date|$description|$amount';

  String get label => '${dateOut(date)} $description';

  /// A payment and its withholding rows, reversals included, name the same
  /// distribution: "VOO(US..) Cash Dividend USD 1.2 per Share".
  String? get distribution {
    final text = description.toUpperCase();
    final end = text.indexOf('PER SHARE');
    return end < 0 ? null : '$currency|${text.substring(0, end)}';
  }
}

/// Reads one or more statements; a row found in overlapping files counts once.
DividendStatement parseIbkrDividends(List<String> contents) {
  final rows = <String, List<_Row>>{};
  final unreadable = <String>{};
  for (final content in contents) {
    final file = _parse(content, unreadable);
    if (file == null) return const DividendStatement(recognized: false);
    // Identical rows of one file are separate payments.
    final byId = <String, List<_Row>>{};
    for (final row in file) {
      byId.putIfAbsent(row.id, () => []).add(row);
    }
    byId.forEach((id, found) {
      if (found.length > (rows[id]?.length ?? 0)) rows[id] = found;
    });
  }
  return _group(rows.values.expand((r) => r).toList(), unreadable.toList());
}

/// Null when [content] is not an Activity Statement.
List<_Row>? _parse(String content, Set<String> unreadable) {
  final result = <_Row>[];
  final headers = <String, Map<String, int>>{};
  var recognized = false;
  // Rows of the currency being listed, until its "Total" rows.
  var block = <_Row>[];
  double? blockTotal;

  for (final row in parseCsv(content)) {
    if (row.length < 2) continue;
    final section = row[0].trim();
    final kind = row[1].trim();
    if (section == 'Statement') recognized = true;
    if (section != 'Dividends' && section != 'Withholding Tax') continue;
    if (kind == 'Header') {
      headers[section] = {
        for (var i = 2; i < row.length; i++) row[i].trim(): i,
      };
      block = [];
      blockTotal = null;
      continue;
    }
    if (kind != 'Data') continue;

    String cell(String name) {
      final index = headers[section]?[name];
      return index == null || index >= row.length ? '' : row[index].trim();
    }

    final currency = cell('Currency');
    final amount = double.tryParse(cell('Amount').replaceAll(',', ''));
    if (currency == 'Total') {
      blockTotal = amount;
      continue;
    }
    final base = RegExp(r'^Total in ([A-Z]{3})$').firstMatch(currency);
    if (base != null &&
        amount != null &&
        blockTotal != null &&
        blockTotal != 0) {
      for (final item in block) {
        item.baseCurrency = base.group(1);
        item.baseRate = amount / blockTotal;
      }
    }
    if (currency.startsWith('Total')) {
      block = [];
      blockTotal = null;
      continue;
    }

    final description = cell('Description');
    final symbol =
        RegExp(r'^([^(]+)\(').firstMatch(description)?.group(1)?.trim();
    final isTax = section == 'Withholding Tax';
    // Withholding on interest names no security.
    if (isTax && symbol == null) continue;
    final date = DateTime.tryParse(cell('Date'));
    if (symbol == null || date == null || amount == null || currency.isEmpty) {
      unreadable.add('${cell('Date')} $description');
      continue;
    }
    if (blockTotal != null) {
      block = [];
      blockTotal = null;
    }
    final item = _Row(
      isTax: isTax,
      symbol: symbol,
      date: date,
      currency: currency.toUpperCase(),
      description: description,
      amount: amount,
    );
    block.add(item);
    result.add(item);
  }
  return recognized ? result : null;
}

DividendStatement _group(List<_Row> rows, List<String> unreadable) {
  final payments = <String, List<_Row>>{};
  final owners = <String, Set<String>>{};
  for (final row in rows.where((r) => !r.isTax)) {
    final key = '${row.symbol}|${dateOut(row.date)}|${row.currency}';
    payments.putIfAbsent(key, () => []).add(row);
    final distribution = row.distribution;
    if (distribution != null) {
      owners.putIfAbsent(distribution, () => {}).add(key);
    }
  }

  // Dates take no part: a reversal can arrive months later. Tax that fits two
  // payments is credited to neither, so no relief is claimed twice.
  final taxes = <String, double>{};
  final uncredited = <String, double>{};
  for (final row in rows.where((r) => r.isTax)) {
    final owner = owners[row.distribution];
    if (owner != null && owner.length == 1) {
      taxes[owner.first] = (taxes[owner.first] ?? 0) + row.amount;
    } else {
      uncredited[row.label] = (uncredited[row.label] ?? 0) + row.amount;
    }
  }

  final result = <DividendPayment>[];
  payments.forEach((key, items) {
    final gross = roundMoney(items.fold(0, (sum, r) => sum + r.amount));
    if (gross <= 0) return; // fully reversed
    final tax = roundMoney(-(taxes[key] ?? 0));
    final first = items.first;
    result.add(DividendPayment(
      symbol: first.symbol,
      date: first.date,
      currency: first.currency,
      gross: gross,
      withheld: tax > 0 ? tax : 0,
      baseCurrency: first.baseCurrency,
      baseRate: first.baseRate,
    ));
  });
  result.sort((a, b) => b.date.compareTo(a.date));
  return DividendStatement(
    payments: result,
    unreadable: unreadable,
    uncredited: [
      for (final entry in uncredited.entries)
        if (entry.value.abs() >= 0.005) entry.key,
    ],
  );
}

/// A payment in dinars.
class DividendTax {
  final DividendPayment payment;
  final double gross;

  /// Paid abroad, as withheld.
  final double foreign;

  /// The rate comes from the statement because NBS has none.
  final bool estimated;

  const DividendTax({
    required this.payment,
    required this.gross,
    required this.foreign,
    this.estimated = false,
  });

  double get tax => roundMoney(gross * kTaxRate);
  double get due => tax > foreign ? roundMoney(tax - foreign) : 0;
}

/// Converts at the NBS rate of the payment date. A currency NBS doesn't list
/// goes through the statement's base currency.
Future<DividendTax> convertDividend(
  DividendPayment payment,
  NbsRates rates,
) async {
  double rate;
  var estimated = false;
  try {
    rate = await rates.rate(payment.currency, payment.date);
  } on RateUnavailableException {
    final base = payment.baseCurrency;
    final baseRate = payment.baseRate;
    if (base == null || baseRate == null || baseRate <= 0) rethrow;
    rate = baseRate * await rates.rate(base, payment.date);
    estimated = true;
  }
  return DividendTax(
    payment: payment,
    gross: roundMoney(payment.gross * rate),
    foreign: roundMoney(payment.withheld * rate),
    estimated: estimated,
  );
}
