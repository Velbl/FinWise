import 'package:fin_wise/utils/amount_input.dart';
import 'package:flutter_test/flutter_test.dart';

String _press(List<String> keys) =>
    keys.fold('', (b, k) => applyAmountKey(b, k));

void main() {
  test('digits build an amount', () {
    expect(_press(['1', '2', '5']), '125');
  });
  test('leading zero is replaced and not repeated', () {
    expect(_press(['0', '0', '5']), '5');
    expect(_press(['0', '00']), '0');
  });
  test('only one separator; comma and dot are the same key', () {
    expect(_press(['1', '.', '5', '.']), '1.5');
    expect(_press(['1', ',', '5']), '1.5');
    expect(_press(['.', '5']), '0.5');
  });
  test('at most two decimals', () {
    expect(_press(['1', '.', '2', '3', '4']), '1.23');
    expect(_press(['1', '.', '00', '00']), '1.00');
  });
  test('integer digits are capped', () {
    expect(_press(List.filled(12, '9')).length, 9);
  });
  test('backspace removes the last char and tolerates empty', () {
    expect(_press(['1', '.', '5', 'back']), '1.');
    expect(_press(['back']), '');
  });
  test('the result parses', () {
    expect(parseAmount(_press(['1', '2', ',', '5'])), 12.5);
  });
}
