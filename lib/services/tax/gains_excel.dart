import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../domain/sheet_values.dart';
import 'capital_gains.dart';

/// Overview of a gains report. Holds no personal data.
Uint8List buildGainsExcel(GainsReport report) {
  final excel = Excel.createExcel();
  const name = 'PPDG-3R';
  final sheet = excel[name];
  if (excel.tables.containsKey('Sheet1')) excel.delete('Sheet1');

  sheet.appendRow([
    for (final header in const [
      'Hartija',
      'Datum prodaje',
      'Datum sticanja',
      'Količina',
      'Prodajna vrednost (RSD)',
      'Nabavna vrednost (RSD)',
      'Dobitak / gubitak (RSD)',
      'Oslobođeno',
    ])
      TextCellValue(header),
  ]);
  for (final entry in report.entries) {
    sheet.appendRow([
      TextCellValue(entry.symbol),
      TextCellValue(dateOut(entry.saleDate)),
      TextCellValue(dateOut(entry.purchaseDate)),
      DoubleCellValue(entry.units),
      DoubleCellValue(entry.saleValueRsd),
      DoubleCellValue(entry.purchaseValueRsd),
      DoubleCellValue(entry.gain),
      TextCellValue(entry.exempt ? 'DA' : ''),
    ]);
  }
  sheet.appendRow([TextCellValue('')]);
  void total(String label, double value) =>
      sheet.appendRow([TextCellValue(label), DoubleCellValue(value)]);
  total('Ukupan dobitak', report.totalGain);
  total('Ukupan gubitak', report.totalLoss);
  total('Osnovica', report.base);
  total('Porez (15%)', report.tax);
  sheet.appendRow([
    TextCellValue('Rok za podnošenje'),
    TextCellValue(dateOut(report.period.dueDate)),
  ]);
  return Uint8List.fromList(excel.encode()!);
}
