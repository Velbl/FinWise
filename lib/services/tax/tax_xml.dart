import '../domain/sheet_values.dart';

/// Writes a return the way ePorezi imports it.
class TaxXml {
  static const _root = 'PodaciPoreskeDeklaracije';

  final _out = StringBuffer('<?xml version="1.0"?>\n');
  var _depth = 0;

  TaxXml() {
    open(
        _root,
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xmlns:ns1="http://pid.purs.gov.rs"');
  }

  void _line(String text) => _out.writeln('${'  ' * _depth}$text');

  void open(String name, [String attributes = '']) {
    _line('<ns1:$name${attributes.isEmpty ? '' : ' $attributes'}>');
    _depth++;
  }

  void close(String name) {
    _depth--;
    _line('</ns1:$name>');
  }

  void text(String name, String value) =>
      _line('<ns1:$name>${_escape(value)}</ns1:$name>');

  void cdata(String name, String value) =>
      _line('<ns1:$name>${_cdata(value)}</ns1:$name>');

  void date(String name, DateTime value) => text(name, dateOut(value));

  void number(String name, double value) =>
      text(name, value.toStringAsFixed(2));

  /// Closes the root and returns the document.
  String finish() {
    close(_root);
    return _out.toString();
  }

  static String _escape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  static String _cdata(String value) =>
      '<![CDATA[${value.replaceAll(']]>', ']]]]><![CDATA[>')}]]>';
}
