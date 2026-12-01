import '../domain/sheet_values.dart';
import 'capital_gains.dart';
import 'tax_profile.dart';

String ppdg3rFileName(HalfYear period) =>
    'ppdg3r-${period.year}-H${period.half}.xml';

/// PPDG-3R return as ePorezi imports it.
String buildPpdg3rXml({
  required GainsReport report,
  required TaxProfile profile,
  required DateTime today,
}) {
  final out = StringBuffer('<?xml version="1.0"?>\n');
  var depth = 0;

  void line(String text) => out.writeln('${'  ' * depth}$text');
  void open(String name, [String attributes = '']) {
    line('<ns1:$name${attributes.isEmpty ? '' : ' $attributes'}>');
    depth++;
  }

  void close(String name) {
    depth--;
    line('</ns1:$name>');
  }

  void text(String name, String value) =>
      line('<ns1:$name>${_escape(value)}</ns1:$name>');
  void cdata(String name, String value) =>
      line('<ns1:$name>${_cdata(value)}</ns1:$name>');
  void date(String name, DateTime value) => text(name, dateOut(value));
  void number(String name, double value) =>
      text(name, value.toStringAsFixed(2));

  open(
      'PodaciPoreskeDeklaracije',
      'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
          'xmlns:ns1="http://pid.purs.gov.rs"');

  open('PodaciOPrijavi');
  // 1 = filed in time, 3 = after the deadline (art. 182b ZPPPA).
  final day = DateTime(today.year, today.month, today.day);
  text('VrstaPrijave', day.isAfter(report.period.dueDate) ? '3' : '1');
  text('OsnovZaPrijavu', '4');
  date('DatumOstvarenjaPrihodaDelaPrihoda', report.period.end);
  text('IsplataUDelovima', '0');
  date('DatumDospelostiZaPodnosenjePoreskePrijave', report.period.dueDate);
  open('DatumINacinPodnosenjaPrijave');
  date('DatumPodnosenjaPrijave', today);
  text('NacinPodnosenjaPrijave', 'E');
  close('DatumINacinPodnosenjaPrijave');
  close('PodaciOPrijavi');

  open('PodaciOPoreskomObvezniku');
  text('TipPoreskogObveznika', '1');
  text('PoreskiIdentifikacioniBroj', profile.jmbg);
  cdata('ImeIPrezimePoreskogObveznika', profile.name.toUpperCase());
  text('PrebivalisteBoravistePoreskogObveznika', profile.municipalityCode);
  cdata('AdresaPoreskogObveznika', profile.address.toUpperCase());
  text('TelefonKontaktOsobe', profile.phone);
  cdata('ElektronskaPosta', profile.email);
  text('JMBGPodnosiocaPrijave', profile.jmbg);
  close('PodaciOPoreskomObvezniku');

  open('DeklarisanoPrenosHOVInvesticionihJed');
  for (var i = 0; i < report.entries.length; i++) {
    final entry = report.entries[i];
    open('PodaciOPrenosuHOVInvesticionihJed', 'id="${i + 1}"');
    text('RedniBroj', '${i + 1}');
    cdata('NazivEmitenta', entry.symbol);
    date('DatumPrenosaHOV', entry.saleDate);
    text('BrojDokumentaOPrenosu', '1');
    number('BrojPrenetihHOVInvesticionihJed', entry.units);
    number('ProdajnaCena', entry.saleValueRsd);
    open('Sticanje');
    date('DatumSticanja', entry.purchaseDate);
    number('NabavnaCena', entry.purchaseValueRsd);
    text('BrojDokumentaOSticanju', '1');
    number('BrojStecenihHOVInvesticionihJed', entry.units);
    close('Sticanje');
    number('KapitalniDobitak', entry.gain > 0 ? entry.gain : 0);
    number('KapitalniGubitak', entry.gain < 0 ? -entry.gain : 0);
    if (entry.exempt) text('PoreskoOslobodjenje', 'DA');
    close('PodaciOPrenosuHOVInvesticionihJed');
  }
  close('DeklarisanoPrenosHOVInvesticionihJed');

  open('PodaciOUtvrđivanju');
  number('UkupanKapitalniDobitak', report.totalGain);
  number('UkupanKapitalniGubitak', report.totalLoss);
  number('Osnovica', report.base);
  number('PorezZaUplatu', report.tax);
  close('PodaciOUtvrđivanju');

  open('DeklarisanoPriloziUzPrijavu');
  open('PriloziUzPrijavu');
  text('RedniBroj', '1');
  text('fileName', 'IBKR_REPORT_MANUAL_UPLOAD.pdf');
  text('fileUrl', 'http://localhost/placeholder.pdf');
  close('PriloziUzPrijavu');
  close('DeklarisanoPriloziUzPrijavu');

  close('PodaciPoreskeDeklaracije');
  return out.toString();
}

String _escape(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _cdata(String value) =>
    '<![CDATA[${value.replaceAll(']]>', ']]]]><![CDATA[>')}]]>';
