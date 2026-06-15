import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import '../models/loan_data.dart';

/// Service for exporting loan amortization data to Excel format
class LoanExportService {
  final NumberFormat _currencyFormat;
  final String currencySymbol;

  LoanExportService({
    required this.currencySymbol,
    String? locale,
  }) : _currencyFormat = NumberFormat.currency(
          locale: locale ?? 'de_DE',
          symbol: currencySymbol,
          decimalDigits: 2,
        );

  /// Generate Excel file with loan comparison data
  Future<Uint8List> generateExcel({
    required LoanComparison comparison,
    required double loanAmount,
    required double apartmentPrice,
    required double downPayment,
    required double annualInterestRate,
    required int termYears,
  }) async {
    final excel = Excel.createExcel();
    final sheet = excel['Loan Analysis'];

    // Remove default sheet if exists
    if (excel.tables.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    int row = 0;

    // Title
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row),
      CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row),
    );
    var titleCell =
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    titleCell.value = TextCellValue('Loan Amortization Analysis');
    titleCell.cellStyle = CellStyle(
      bold: true,
      fontSize: 16,
      horizontalAlign: HorizontalAlign.Center,
    );
    row += 2;

    // Loan Parameters
    _addHeaderRow(sheet, row, 'Loan Parameters');
    row++;
    _addDataRow(sheet, row++, 'Apartment Price',
        _currencyFormat.format(apartmentPrice));
    _addDataRow(
        sheet, row++, 'Down Payment', _currencyFormat.format(downPayment));
    _addDataRow(
        sheet, row++, 'Loan Amount', _currencyFormat.format(loanAmount));
    _addDataRow(sheet, row++, 'Annual Interest Rate', '$annualInterestRate%');
    _addDataRow(sheet, row++, 'Loan Term', '$termYears years');
    row++;

    // Summary Comparison
    _addHeaderRow(sheet, row, 'Payment Strategy Comparison');
    row++;

    final standard = comparison.standardScenario;
    final reduceTerm = comparison.reduceTermScenario;
    final reducePayment = comparison.reducePaymentScenario;
    final hasExtra = reduceTerm.monthlyExtraPayment > 0 ||
        reduceTerm.earlyPayments.isNotEmpty;

    // Table headers
    final headers = ['Metric', 'Standard', 'Reduce Term', 'Reduce Payment'];
    for (int i = 0; i < headers.length; i++) {
      var cell =
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(bold: true);
    }
    row++;

    // Comparison data
    _addComparisonRow(
        sheet,
        row++,
        'Monthly Payment',
        _currencyFormat.format(standard.payments.first.payment),
        _currencyFormat.format(reduceTerm.payments.first.payment),
        _currencyFormat.format(reducePayment.payments.first.payment));

    if (hasExtra) {
      _addComparisonRow(
          sheet,
          row++,
          'Extra Monthly Payment',
          '-',
          _currencyFormat.format(reduceTerm.monthlyExtraPayment),
          _currencyFormat.format(reducePayment.monthlyExtraPayment));
    }

    _addComparisonRow(
        sheet,
        row++,
        'Total Payments',
        '${standard.actualTermMonths} months',
        '${reduceTerm.actualTermMonths} months',
        '${reducePayment.actualTermMonths} months');

    _addComparisonRow(
        sheet,
        row++,
        'Total Interest',
        _currencyFormat.format(standard.totalInterestPaid),
        _currencyFormat.format(reduceTerm.totalInterestPaid),
        _currencyFormat.format(reducePayment.totalInterestPaid));

    _addComparisonRow(
        sheet,
        row++,
        'Total Amount Paid',
        _currencyFormat.format(standard.totalPaid),
        _currencyFormat.format(reduceTerm.totalPaid),
        _currencyFormat.format(reducePayment.totalPaid));

    if (hasExtra) {
      _addComparisonRow(
          sheet,
          row++,
          'Time Saved',
          '-',
          '${comparison.reduceTermTimeSaved} months',
          '${comparison.reducePaymentTimeSaved} months');

      _addComparisonRow(
          sheet,
          row++,
          'Interest Saved',
          '-',
          _currencyFormat.format(comparison.reduceTermInterestSavings),
          _currencyFormat.format(comparison.reducePaymentInterestSavings));
    }

    row += 2;

    // Add chart data tables
    row = _addBalanceOverTimeChartData(sheet, row, comparison);
    row += 2;
    row = _addSavingsChartData(sheet, row, comparison, hasExtra);
    row += 2;
    row = _addPaymentComparisonChartData(sheet, row, comparison);

    // Standard Amortization Table
    _addAmortizationTable(excel, 'Standard Plan', standard);

    // Reduce Term Amortization Table
    if (hasExtra) {
      _addAmortizationTable(excel, 'Reduce Term Plan', reduceTerm);
      _addAmortizationTable(excel, 'Reduce Payment Plan', reducePayment);
    }

    return Uint8List.fromList(excel.encode()!);
  }

  void _addHeaderRow(Sheet sheet, int row, String title) {
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row),
      CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row),
    );
    var cell =
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    cell.value = TextCellValue(title);
    cell.cellStyle = CellStyle(
      bold: true,
      fontSize: 14,
      backgroundColorHex: ExcelColor.blue,
      fontColorHex: ExcelColor.white,
    );
  }

  void _addDataRow(Sheet sheet, int row, String label, String value) {
    var labelCell =
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    labelCell.value = TextCellValue(label);
    labelCell.cellStyle = CellStyle(bold: true);

    var valueCell =
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row));
    valueCell.value = TextCellValue(value);
  }

  void _addComparisonRow(Sheet sheet, int row, String metric, String standard,
      String reduceTerm, String reducePayment) {
    final values = [metric, standard, reduceTerm, reducePayment];
    for (int i = 0; i < values.length; i++) {
      var cell =
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row));
      cell.value = TextCellValue(values[i]);
      if (i == 0) {
        cell.cellStyle = CellStyle(bold: true);
      }
    }
  }

  /// Add Balance Over Time chart data (3 lines: Standard, Reduce Term, Reduce Payment)
  int _addBalanceOverTimeChartData(
      Sheet sheet, int startRow, LoanComparison comparison) {
    int row = startRow;

    // Title with instructions
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row),
      CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row),
    );
    var titleCell =
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    titleCell.value = TextCellValue(
        '📊 CHART DATA: Balance Over Time (Select data below → Insert → Line Chart)');
    titleCell.cellStyle = CellStyle(
      bold: true,
      fontSize: 12,
      backgroundColorHex: ExcelColor.green,
      fontColorHex: ExcelColor.white,
    );
    row += 2;

    // Headers
    final headers = ['Month', 'Standard', 'Reduce Term', 'Reduce Payment'];
    for (int i = 0; i < headers.length; i++) {
      var cell =
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(bold: true);
    }
    row++;

    // Find max length for iteration
    final maxMonths = [
      comparison.standardScenario.payments.length,
      comparison.reduceTermScenario.payments.length,
      comparison.reducePaymentScenario.payments.length,
    ].reduce((a, b) => a > b ? a : b);

    // Data rows
    for (int month = 0; month < maxMonths; month++) {
      // Month number
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          .value = IntCellValue(month + 1);

      // Standard balance
      if (month < comparison.standardScenario.payments.length) {
        sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
                .value =
            DoubleCellValue(
                comparison.standardScenario.payments[month].remainingBalance);
      }

      // Reduce Term balance
      if (month < comparison.reduceTermScenario.payments.length) {
        sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
                .value =
            DoubleCellValue(
                comparison.reduceTermScenario.payments[month].remainingBalance);
      } else {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
            .value = IntCellValue(0);
      }

      // Reduce Payment balance
      if (month < comparison.reducePaymentScenario.payments.length) {
        sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
                .value =
            DoubleCellValue(comparison
                .reducePaymentScenario.payments[month].remainingBalance);
      } else {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
            .value = IntCellValue(0);
      }

      row++;
    }

    return row;
  }

  /// Add Savings comparison chart data (horizontal bar chart)
  int _addSavingsChartData(
      Sheet sheet, int startRow, LoanComparison comparison, bool hasExtra) {
    if (!hasExtra) return startRow; // No savings if no extra payments

    int row = startRow;

    // Title with instructions
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row),
      CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row),
    );
    var titleCell =
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    titleCell.value = TextCellValue(
        '📊 CHART DATA: Savings Comparison (Select data below → Insert → Bar Chart)');
    titleCell.cellStyle = CellStyle(
      bold: true,
      fontSize: 12,
      backgroundColorHex: ExcelColor.green,
      fontColorHex: ExcelColor.white,
    );
    row += 2;

    // Headers
    final headers = ['Strategy', 'Time Saved (months)', 'Interest Saved'];
    for (int i = 0; i < headers.length; i++) {
      var cell =
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(bold: true);
    }
    row++;

    // Reduce Term savings
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        .value = TextCellValue('Reduce Term');
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
        .value = IntCellValue(comparison.reduceTermTimeSaved);
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
        .value = DoubleCellValue(comparison.reduceTermInterestSavings);
    row++;

    // Reduce Payment savings
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        .value = TextCellValue('Reduce Payment');
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
        .value = IntCellValue(comparison.reducePaymentTimeSaved);
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
        .value = DoubleCellValue(comparison.reducePaymentInterestSavings);
    row++;

    return row;
  }

  /// Add Payment comparison chart data (clustered column chart)
  int _addPaymentComparisonChartData(
      Sheet sheet, int startRow, LoanComparison comparison) {
    int row = startRow;

    // Title with instructions
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row),
      CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row),
    );
    var titleCell =
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    titleCell.value = TextCellValue(
        '📊 CHART DATA: Payment Comparison (Select data below → Insert → Clustered Column Chart)');
    titleCell.cellStyle = CellStyle(
      bold: true,
      fontSize: 12,
      backgroundColorHex: ExcelColor.green,
      fontColorHex: ExcelColor.white,
    );
    row += 2;

    // Headers
    final headers = [
      'Strategy',
      'Monthly Payment',
      'Extra Payment',
      'Total Payment'
    ];
    for (int i = 0; i < headers.length; i++) {
      var cell =
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(bold: true);
    }
    row++;

    // Standard
    final standardPayment = comparison.standardScenario.payments.first.payment;
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        .value = TextCellValue('Standard');
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
        .value = DoubleCellValue(standardPayment);
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
        .value = IntCellValue(0);
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
        .value = DoubleCellValue(standardPayment);
    row++;

    // Reduce Term
    final reduceTermPayment =
        comparison.reduceTermScenario.payments.first.payment;
    final reduceTermExtra = comparison.reduceTermScenario.monthlyExtraPayment;
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        .value = TextCellValue('Reduce Term');
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
        .value = DoubleCellValue(reduceTermPayment);
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
        .value = DoubleCellValue(reduceTermExtra);
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
        .value = DoubleCellValue(reduceTermPayment + reduceTermExtra);
    row++;

    // Reduce Payment
    final reducePaymentFirst =
        comparison.reducePaymentScenario.payments.first.payment;
    final reducePaymentExtra =
        comparison.reducePaymentScenario.monthlyExtraPayment;
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
        .value = TextCellValue('Reduce Payment');
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
        .value = DoubleCellValue(reducePaymentFirst);
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
        .value = DoubleCellValue(reducePaymentExtra);
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
        .value = DoubleCellValue(reducePaymentFirst + reducePaymentExtra);
    row++;

    return row;
  }

  void _addAmortizationTable(
      Excel excel, String sheetName, LoanScenario scenario) {
    final sheet = excel[sheetName];
    int row = 0;

    // Title
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row),
      CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: row),
    );
    var titleCell =
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    titleCell.value = TextCellValue(sheetName);
    titleCell.cellStyle = CellStyle(
        bold: true, fontSize: 14, horizontalAlign: HorizontalAlign.Center);
    row += 2;

    // Headers
    final headers = [
      'Month',
      'Payment',
      'Principal',
      'Interest',
      'Extra',
      'One-Time',
      'Total',
      'Balance'
    ];
    for (int i = 0; i < headers.length; i++) {
      var cell =
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(bold: true);
    }
    row++;

    // Payment data
    for (final payment in scenario.payments) {
      final totalPayment =
          payment.payment + payment.extraPayment + payment.oneTimePayment;

      var monthCell =
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
      monthCell.value = IntCellValue(payment.month);

      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          .value = TextCellValue(_currencyFormat.format(payment.payment));
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
          .value = TextCellValue(_currencyFormat.format(payment.principal));
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
          .value = TextCellValue(_currencyFormat.format(payment.interest));
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
          .value = TextCellValue(_currencyFormat.format(payment.extraPayment));
      sheet
              .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row))
              .value =
          TextCellValue(_currencyFormat.format(payment.oneTimePayment));

      var totalCell =
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: row));
      totalCell.value = TextCellValue(_currencyFormat.format(totalPayment));
      totalCell.cellStyle = CellStyle(bold: true);

      sheet
              .cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: row))
              .value =
          TextCellValue(_currencyFormat.format(payment.remainingBalance));

      row++;
    }

    // Auto-fit columns
    for (int i = 0; i < headers.length; i++) {
      sheet.setColumnWidth(i, 15);
    }

    // Add payment breakdown chart data
    row += 3;
    _addPaymentBreakdownChartData(sheet, row, scenario);
  }

  /// Add Payment Breakdown chart data for individual amortization sheets
  void _addPaymentBreakdownChartData(
      Sheet sheet, int startRow, LoanScenario scenario) {
    int row = startRow;

    // Title with instructions
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row),
      CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row),
    );
    var titleCell =
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
    titleCell.value = TextCellValue(
        '📊 CHART DATA: Payment Breakdown (Select data below → Insert → Stacked Column Chart)');
    titleCell.cellStyle = CellStyle(
      bold: true,
      fontSize: 12,
      backgroundColorHex: ExcelColor.green,
      fontColorHex: ExcelColor.white,
    );
    row += 2;

    // Headers
    final headers = [
      'Month',
      'Base Payment',
      'Principal',
      'Interest',
      'Extra Payment',
      'One-Time Payment'
    ];
    for (int i = 0; i < headers.length; i++) {
      var cell =
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(bold: true);
    }
    row++;

    // Sample every N months to keep chart readable (max 50 data points)
    final totalMonths = scenario.payments.length;
    final sampleRate = (totalMonths / 50).ceil().clamp(1, 12);

    for (int i = 0; i < scenario.payments.length; i += sampleRate) {
      final payment = scenario.payments[i];

      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          .value = IntCellValue(payment.month);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          .value = DoubleCellValue(payment.payment);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
          .value = DoubleCellValue(payment.principal);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
          .value = DoubleCellValue(payment.interest);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
          .value = DoubleCellValue(payment.extraPayment);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row))
          .value = DoubleCellValue(payment.oneTimePayment);

      row++;
    }
  }
}
