/// Trades of an Interactive Brokers Activity Statement (CSV, English).
library ibkr_csv;

class IbkrTrade {
  final String symbol;
  final DateTime date;

  /// Negative for sales.
  final double quantity;
  final double price;
  final double commission; // positive
  final String currency;
  final String id;

  const IbkrTrade({
    required this.symbol,
    required this.date,
    required this.quantity,
    required this.price,
    required this.commission,
    required this.currency,
    required this.id,
  });
}

enum SkipReason { unsupported, unreadable, cancelled }

class SkippedRow {
  final String row;
  final SkipReason reason;
  const SkippedRow(this.row, this.reason);
}

class IbkrStatement {
  final List<IbkrTrade> trades;

  /// Rows that can't be imported.
  final List<SkippedRow> skipped;

  /// Corporate actions (splits, mergers) change units without a trade.
  final bool hasCorporateActions;

  /// False when the file has no Trades section at all.
  final bool recognized;

  const IbkrStatement({
    this.trades = const [],
    this.skipped = const [],
    this.hasCorporateActions = false,
    this.recognized = false,
  });
}

/// Several statements as one, e.g. one file per year. A trade in more than one
/// file (overlapping periods) is kept once; trades are ordered by date. Skipped
/// rows are prefixed with the file name when [names] is given.
IbkrStatement mergeIbkrStatements(
  List<IbkrStatement> statements, {
  List<String>? names,
}) {
  if (statements.length == 1) return statements.single;
  final trades = <String, IbkrTrade>{};
  final skipped = <SkippedRow>[];
  for (var i = 0; i < statements.length; i++) {
    final statement = statements[i];
    for (final trade in statement.trades) {
      trades.putIfAbsent(trade.id, () => trade);
    }
    final prefix = names == null ? '' : '${names[i]}: ';
    skipped.addAll(statement.skipped
        .map((row) => SkippedRow('$prefix${row.row}', row.reason)));
  }
  // Index as tie-breaker keeps trades of one day in statement order.
  final ordered = trades.values.toList();
  final position = {for (var i = 0; i < ordered.length; i++) ordered[i]: i};
  ordered.sort((a, b) {
    final byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : position[a]!.compareTo(position[b]!);
  });
  return IbkrStatement(
    trades: ordered,
    skipped: skipped,
    hasCorporateActions: statements.any((s) => s.hasCorporateActions),
    recognized: statements.every((s) => s.recognized),
  );
}

IbkrStatement parseIbkrCsv(String content) {
  final rows = parseCsv(content);
  final trades = <_Row>[];
  final skipped = <SkippedRow>[];
  var corporateActions = false;
  var recognized = false;
  var header = <String, int>{};

  for (var line = 0; line < rows.length; line++) {
    final row = rows[line];
    if (row.length < 2) continue;
    final section = row[0].trim();
    final kind = row[1].trim();
    if (section == 'Corporate Actions' && kind == 'Data') {
      corporateActions = true;
    }
    if (section != 'Trades') continue;
    if (kind == 'Header') {
      recognized = true;
      header = {for (var i = 2; i < row.length; i++) row[i].trim(): i};
      continue;
    }
    if (kind != 'Data') continue; // SubTotal, Total

    String cell(String name) {
      final index = header[name];
      return index == null || index >= row.length ? '' : row[index].trim();
    }

    final category = cell('Asset Category');
    final discriminator = cell('DataDiscriminator');
    // Closed lots repeat the trade that closed them.
    if (discriminator == 'ClosedLot' || category == 'Forex') continue;
    final label = '${line + 1}: $category ${cell('Symbol')} '
        '${cell('Date/Time')}';
    if (category != 'Stocks' && category != 'Equity') {
      skipped.add(SkippedRow(label, SkipReason.unsupported));
      continue;
    }
    final quantity = _number(cell('Quantity'));
    final price = _number(cell('T. Price'));
    final feeText =
        header.containsKey('Comm/Fee') ? cell('Comm/Fee') : cell('Comm in EUR');
    final fee = feeText.isEmpty ? 0.0 : _number(feeText);
    final date = _date(cell('Date/Time'));
    final symbol = cell('Symbol');
    final currency = cell('Currency').toUpperCase();
    if (quantity == null ||
        quantity == 0 ||
        price == null ||
        price < 0 ||
        fee == null ||
        date == null ||
        symbol.isEmpty ||
        currency.isEmpty) {
      skipped.add(SkippedRow(label, SkipReason.unreadable));
      continue;
    }
    if (cell('Code').split(';').map((c) => c.trim()).contains('Ca')) {
      skipped.add(SkippedRow(label, SkipReason.cancelled));
      continue;
    }
    final reference = cell('Transaction ID');
    trades.add(_Row(
      discriminator,
      IbkrTrade(
        symbol: symbol,
        date: date,
        quantity: quantity,
        price: price,
        commission: fee < 0 ? -fee : 0,
        currency: currency,
        id: reference.isNotEmpty
            ? 'ib-$reference'
            : 'csv-$symbol-${cell('Date/Time')}-${cell('Quantity')}-'
                '${cell('T. Price')}',
      ),
    ));
  }

  // "Order" rows summarise the "Trade" rows below them.
  final hasOrders = trades.any((row) => row.discriminator == 'Order');
  final seen = <String, int>{};
  return IbkrStatement(
    recognized: recognized,
    skipped: skipped,
    hasCorporateActions: corporateActions,
    trades: [
      for (final row in trades)
        if (!hasOrders || row.discriminator == 'Order')
          _numbered(row.trade, seen),
    ],
  );
}

/// Two fills can be identical; numbering them keeps both, and gives the same
/// ids when the file is imported again.
IbkrTrade _numbered(IbkrTrade trade, Map<String, int> seen) {
  final count = seen[trade.id] = (seen[trade.id] ?? 0) + 1;
  if (count == 1) return trade;
  return IbkrTrade(
    symbol: trade.symbol,
    date: trade.date,
    quantity: trade.quantity,
    price: trade.price,
    commission: trade.commission,
    currency: trade.currency,
    id: '${trade.id}#$count',
  );
}

class _Row {
  final String discriminator;
  final IbkrTrade trade;
  const _Row(this.discriminator, this.trade);
}

double? _number(String text) => double.tryParse(text.replaceAll(',', ''));

DateTime? _date(String text) {
  final match = RegExp(r'^(\d{4})-?(\d{2})-?(\d{2})').firstMatch(text);
  if (match == null) return null;
  return DateTime(int.parse(match.group(1)!), int.parse(match.group(2)!),
      int.parse(match.group(3)!));
}

/// RFC 4180 rows: quoted cells, doubled quotes, line breaks inside quotes.
List<List<String>> parseCsv(String content) {
  final text = content.startsWith('﻿') ? content.substring(1) : content;
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void endCell() {
    row.add(cell.toString());
    cell.clear();
  }

  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < text.length && text[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      endCell();
    } else if (c == '\n') {
      endCell();
      rows.add(row);
      row = [];
    } else if (c != '\r') {
      cell.write(c);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) {
    endCell();
    rows.add(row);
  }
  return rows;
}
