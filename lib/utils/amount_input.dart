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
