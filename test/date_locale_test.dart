import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:fin_wise/utils/month_date.dart';

void main() {
  test('Serbian dates use the Latin script', () async {
    await initializeDateFormatting();
    final s = DateFormat.yMMMd(dateLocale('sr')).format(DateTime(2026, 12, 18));
    expect(RegExp(r'[Ѐ-ӿ]').hasMatch(s), isFalse, reason: s);
  });
}
