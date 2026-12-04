/// Parses a typed amount; accepts a comma or a dot as the decimal separator
/// and ignores spaces and grouping ("1.234,56", "1,234.56", "1 234").
/// Returns null for anything else.
double? parseAmount(String input) {
  var text = input.replaceAll(RegExp(r'\s'), '');
  if (text.isEmpty) return null;
  final comma = text.lastIndexOf(',');
  final dot = text.lastIndexOf('.');
  if (comma >= 0 && dot >= 0) {
    text = comma > dot
        ? text.replaceAll('.', '').replaceAll(',', '.')
        : text.replaceAll(',', '');
  } else {
    text = text.replaceAll(',', '.');
  }
  final value = double.tryParse(text);
  return value != null && value.isFinite ? value : null;
}

/// Applies one numpad key to an amount buffer (always a dot as the decimal
/// separator, so [parseAmount] reads it). Keys: '0'-'9', '00', '.', 'back'.
/// At most [maxDecimals] decimals and [maxIntDigits] integer digits; keys that
/// would break the limits are ignored.
String applyAmountKey(
  String buffer,
  String key, {
  int maxDecimals = 2,
  int maxIntDigits = 9,
}) {
  if (key == 'back') {
    return buffer.isEmpty ? buffer : buffer.substring(0, buffer.length - 1);
  }
  if (key == '00') {
    return applyAmountKey(
        applyAmountKey(buffer, '0',
            maxDecimals: maxDecimals, maxIntDigits: maxIntDigits),
        '0',
        maxDecimals: maxDecimals,
        maxIntDigits: maxIntDigits);
  }
  if (key == '.' || key == ',') {
    if (buffer.contains('.') || maxDecimals == 0) return buffer;
    return buffer.isEmpty ? '0.' : '$buffer.';
  }
  if (key.length != 1 || !RegExp(r'[0-9]').hasMatch(key)) return buffer;
  final dot = buffer.indexOf('.');
  if (dot >= 0) {
    return buffer.length - dot - 1 >= maxDecimals ? buffer : '$buffer$key';
  }
  if (buffer == '0') return key == '0' ? buffer : key;
  return buffer.length >= maxIntDigits ? buffer : '$buffer$key';
}
