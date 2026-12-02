import 'capital_gains.dart';
import 'serbian_calendar.dart';
import 'tax_profile.dart';
import 'tax_xml.dart';

String ppdg3rFileName(HalfYear period) =>
    'ppdg3r-${period.year}-H${period.half}.xml';

/// Name of the IBKR statement that proves a trade on [date], e.g.
/// `U1234567_2023_IBKR_H1`; the return cites it as the document number.
String evidenceName(TaxProfile profile, DateTime date) {
  final period = HalfYear.of(date);
  final name = '${period.year}_IBKR_H${period.half}';
  return profile.ibkrAccount.isEmpty ? name : '${profile.ibkrAccount}_$name';
}

/// PPDG-3R return as ePorezi imports it.
String buildPpdg3rXml({
  required GainsReport report,
  required TaxProfile profile,
  required DateTime today,
}) {
  final xml = TaxXml();
  final open = xml.open;
  final close = xml.close;
  final text = xml.text;
  final cdata = xml.cdata;
  final date = xml.date;
  final number = xml.number;

  open('PodaciOPrijavi');
  text('VrstaPrijave', filingType(today, report.period.dueDate));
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
    text('BrojDokumentaOPrenosu', evidenceName(profile, entry.saleDate));
    number('BrojPrenetihHOVInvesticionihJed', entry.units);
    number('ProdajnaCena', entry.saleValueRsd);
    open('Sticanje');
    date('DatumSticanja', entry.purchaseDate);
    number('NabavnaCena', entry.purchaseValueRsd);
    text('BrojDokumentaOSticanju', evidenceName(profile, entry.purchaseDate));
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

  // One placeholder per cited statement; ePorezi needs the real PDFs uploaded
  // in part 8 by hand.
  final evidence = {
    for (final entry in report.entries) ...[
      evidenceName(profile, entry.saleDate),
      evidenceName(profile, entry.purchaseDate),
    ],
  }.toList()
    ..sort();
  open('DeklarisanoPriloziUzPrijavu');
  for (var i = 0; i < evidence.length; i++) {
    open('PriloziUzPrijavu');
    text('RedniBroj', '${i + 1}');
    text('fileName', '${evidence[i]}.pdf');
    text('fileUrl', 'http://localhost/placeholder.pdf');
    close('PriloziUzPrijavu');
  }
  close('DeklarisanoPriloziUzPrijavu');

  return xml.finish();
}
