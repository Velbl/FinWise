import '../domain/sheet_values.dart';
import 'ibkr_dividends.dart';
import 'serbian_calendar.dart';
import 'tax_profile.dart';
import 'tax_xml.dart';

/// Dividends from abroad.
const String _incomeCode = '111402000';

String ppopoFileName(DividendPayment payment) {
  final symbol =
      payment.symbol.toLowerCase().replaceAll(RegExp('[^a-z0-9.]+'), '-');
  return 'ppopo-${dateOut(payment.date)}-$symbol.xml';
}

/// PP OPO return for one dividend, as ePorezi imports it. Interest of a late
/// return is left at 0.
String buildPpopoXml({
  required DividendTax dividend,
  required TaxProfile profile,
  required DateTime today,
}) {
  final payment = dividend.payment;
  final xml = TaxXml();

  void amounts() {
    xml.number('BrutoPrihod', dividend.gross);
    xml.number('OsnovicaZaPorez', dividend.gross);
    xml.number('ObracunatiPorez', dividend.tax);
    xml.number('PorezPlacenDrugojDrzavi', dividend.foreign);
    xml.number('PorezZaUplatu', dividend.due);
  }

  const contributions = [
    'OsnovicaZaDoprinose',
    'PIO',
    'ZDRAVSTVO',
    'NEZAPOSLENOST',
  ];

  xml.open('PodaciOPrijavi');
  xml.text('VrstaPrijave', filingType(today, payment.dueDate));
  xml.text('ObracunskiPeriod', dateOut(payment.date).substring(0, 7));
  xml.date('DatumOstvarivanjaPrihoda', payment.date);
  xml.text('Rok', '1');
  xml.date('DatumDospelostiObaveze', payment.dueDate);
  xml.close('PodaciOPrijavi');

  xml.open('PodaciOPoreskomObvezniku');
  xml.text('PoreskiIdentifikacioniBroj', profile.jmbg);
  xml.cdata('ImePrezimeObveznika', profile.name);
  xml.cdata('UlicaBrojPoreskogObveznika', profile.address);
  xml.text('PrebivalisteOpstina', profile.municipalityCode);
  xml.text('JMBGPodnosiocaPrijave', profile.jmbg);
  xml.text('TelefonKontaktOsobe', profile.phone);
  xml.cdata('ElektronskaPosta', profile.email);
  xml.close('PodaciOPoreskomObvezniku');

  xml.open('PodaciONacinuOstvarivanjaPrihoda');
  xml.text('NacinIsplate', '3');
  xml.text('Ostalo', 'Isplata na brokerski racun');
  xml.close('PodaciONacinuOstvarivanjaPrihoda');

  xml.open('DeklarisaniPodaciOVrstamaPrihoda');
  xml.open('PodaciOVrstamaPrihoda');
  xml.text('RedniBroj', '1');
  xml.text('SifraVrstePrihoda', _incomeCode);
  amounts();
  xml.close('PodaciOVrstamaPrihoda');
  xml.close('DeklarisaniPodaciOVrstamaPrihoda');

  xml.open('Ukupno');
  xml.text('FondSati', '0.00');
  amounts();
  for (final name in contributions) {
    xml.text(name, '0.00');
  }
  xml.close('Ukupno');

  xml.open('Kamata');
  xml.text('PorezZaUplatu', '0');
  for (final name in contributions) {
    xml.text(name, '0');
  }
  xml.close('Kamata');

  xml.open('PodaciODodatnojKamati');
  xml.close('PodaciODodatnojKamati');
  return xml.finish();
}
