import 'dart:convert';

import 'package:fin_wise/services/tax/ibkr_dividends.dart';
import 'package:fin_wise/services/tax/nbs_rates.dart';
import 'package:fin_wise/services/tax/ppopo_xml.dart';
import 'package:fin_wise/services/tax/tax_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

String _file(List<String> dividends, [List<String> taxes = const []]) => [
      'Statement,Data,Title,Activity Statement',
      'Dividends,Header,Currency,Date,Description,Amount',
      for (final row in dividends) 'Dividends,Data,$row',
      if (taxes.isNotEmpty)
        'Withholding Tax,Header,Currency,Date,Description,Amount,Code',
      for (final row in taxes) 'Withholding Tax,Data,$row,',
    ].join('\n');

const _voo = 'VOO(US1) Cash Dividend USD 1.5 per Share';

NbsRates _rates(Map<String, double> table, {int missing = 404}) =>
    NbsRates(client: MockClient((request) async {
      final parts = request.url.pathSegments;
      final rate = table['${parts[3].toUpperCase()} ${parts.last}'];
      return rate == null
          ? http.Response('{}', missing)
          : http.Response(jsonEncode({'exchange_middle': rate}), 200);
    }));

void main() {
  test('totals are not payments and tax reversals net', () {
    final result = parseIbkrDividends([
      _file([
        'USD,2025-04-02,$_voo (Ordinary Dividend),15',
        'Total,,,15',
        'Total in EUR,,,14',
        'Total Dividends in EUR,,,14',
      ], [
        'USD,2025-04-02,$_voo - US Tax,-4.5',
        'USD,2025-09-01,$_voo - US Tax,4.5',
        'USD,2025-09-01,$_voo - US Tax,-2.25',
        'USD,2025-04-03,USD Credit Interest for Mar-2025,-1',
        'Total,,,-2.25',
      ]),
    ]);
    final payment = result.payments.single;
    expect(payment.symbol, 'VOO');
    expect(payment.gross, 15);
    expect(payment.withheld, 2.25);
    expect(payment.dueDate, DateTime(2025, 5, 5)); // 2 May is a holiday
    expect(result.uncredited, isEmpty);
  });

  test('overlapping files count a row once, equal rows of a file twice', () {
    const row = 'USD,2025-04-02,$_voo (Ordinary Dividend),15';
    expect(
        parseIbkrDividends([
          _file([row]),
          _file([row]),
        ]).payments.single.gross,
        15);
    expect(
        parseIbkrDividends([
          _file([row, row]),
        ]).payments.single.gross,
        30);
  });

  test('a reversed dividend is no income', () {
    expect(
        parseIbkrDividends([
          _file([
            'USD,2025-04-02,$_voo (Ordinary Dividend),15',
            'USD,2025-04-02,$_voo - Reversal,-15',
          ]),
        ]).payments,
        isEmpty);
  });

  test('tax that fits two payments is credited to neither', () {
    final result = parseIbkrDividends([
      _file([
        'USD,2025-04-02,$_voo (Ordinary Dividend),15',
        'USD,2025-07-02,$_voo (Ordinary Dividend),15',
      ], [
        'USD,2025-04-02,$_voo - US Tax,-4.5',
      ]),
    ]);
    expect(result.payments.map((p) => p.withheld), [0, 0]);
    expect(result.uncredited, hasLength(1));
  });

  test('unreadable rows are reported and other files refused', () {
    final result = parseIbkrDividends([
      _file(['USD,2025-04-02,$_voo,abc']),
    ]);
    expect(result.payments, isEmpty);
    expect(result.unreadable, hasLength(1));
    expect(parseIbkrDividends(['a,b,c']).recognized, isFalse);
  });

  group('conversion', () {
    final payment = parseIbkrDividends([
      _file([
        'HKD,2024-07-29,BY6(CN1) Cash Dividend HKD 3 per Share (Ordinary),20',
        'Total,,,20',
        'Total in EUR,,,2',
      ], [
        'HKD,2024-07-29,BY6(CN1) Cash Dividend HKD 3 per Share - CN Tax,-2',
      ]),
    ]).payments.single;

    test('a currency without NBS rate uses the statement', () async {
      final tax =
          await convertDividend(payment, _rates({'EUR 2024-07-29': 117}));
      expect(tax.estimated, isTrue);
      expect(tax.gross, 234);
      expect(tax.tax, 35.1);
      expect(tax.foreign, 23.4);
      expect(tax.due, 11.7);
    });

    test('a failing service is not a missing rate', () {
      expect(
        convertDividend(payment, _rates({'EUR 2024-07-29': 117}, missing: 500)),
        throwsA(isNot(isA<RateUnavailableException>())),
      );
    });

    test('foreign tax above 15% leaves nothing due', () {
      final tax = DividendTax(payment: payment, gross: 100, foreign: 30);
      expect(tax.due, 0);
    });

    test('xml', () async {
      final tax =
          await convertDividend(payment, _rates({'EUR 2024-07-29': 117}));
      String build(DateTime today) => buildPpopoXml(
            dividend: tax,
            profile: const TaxProfile(
              jmbg: '0000000000000',
              name: 'Test Osoba',
              address: 'Ulica 1',
              municipalityCode: '013',
              phone: '0',
              email: 'test@example.com',
            ),
            today: today,
          );
      expect(ppopoFileName(payment), 'ppopo-2024-07-29-by6.xml');
      // 30 days later is Wednesday, 28 August 2024.
      expect(build(DateTime(2024, 8, 28)),
          contains('<ns1:VrstaPrijave>1</ns1:VrstaPrijave>'));
      expect(build(DateTime(2024, 8, 29)), '''
<?xml version="1.0"?>
<ns1:PodaciPoreskeDeklaracije xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:ns1="http://pid.purs.gov.rs">
  <ns1:PodaciOPrijavi>
    <ns1:VrstaPrijave>3</ns1:VrstaPrijave>
    <ns1:ObracunskiPeriod>2024-07</ns1:ObracunskiPeriod>
    <ns1:DatumOstvarivanjaPrihoda>2024-07-29</ns1:DatumOstvarivanjaPrihoda>
    <ns1:Rok>1</ns1:Rok>
    <ns1:DatumDospelostiObaveze>2024-08-28</ns1:DatumDospelostiObaveze>
  </ns1:PodaciOPrijavi>
  <ns1:PodaciOPoreskomObvezniku>
    <ns1:PoreskiIdentifikacioniBroj>0000000000000</ns1:PoreskiIdentifikacioniBroj>
    <ns1:ImePrezimeObveznika><![CDATA[Test Osoba]]></ns1:ImePrezimeObveznika>
    <ns1:UlicaBrojPoreskogObveznika><![CDATA[Ulica 1]]></ns1:UlicaBrojPoreskogObveznika>
    <ns1:PrebivalisteOpstina>013</ns1:PrebivalisteOpstina>
    <ns1:JMBGPodnosiocaPrijave>0000000000000</ns1:JMBGPodnosiocaPrijave>
    <ns1:TelefonKontaktOsobe>0</ns1:TelefonKontaktOsobe>
    <ns1:ElektronskaPosta><![CDATA[test@example.com]]></ns1:ElektronskaPosta>
  </ns1:PodaciOPoreskomObvezniku>
  <ns1:PodaciONacinuOstvarivanjaPrihoda>
    <ns1:NacinIsplate>3</ns1:NacinIsplate>
    <ns1:Ostalo>Isplata na brokerski racun</ns1:Ostalo>
  </ns1:PodaciONacinuOstvarivanjaPrihoda>
  <ns1:DeklarisaniPodaciOVrstamaPrihoda>
    <ns1:PodaciOVrstamaPrihoda>
      <ns1:RedniBroj>1</ns1:RedniBroj>
      <ns1:SifraVrstePrihoda>111402000</ns1:SifraVrstePrihoda>
      <ns1:BrutoPrihod>234.00</ns1:BrutoPrihod>
      <ns1:OsnovicaZaPorez>234.00</ns1:OsnovicaZaPorez>
      <ns1:ObracunatiPorez>35.10</ns1:ObracunatiPorez>
      <ns1:PorezPlacenDrugojDrzavi>23.40</ns1:PorezPlacenDrugojDrzavi>
      <ns1:PorezZaUplatu>11.70</ns1:PorezZaUplatu>
    </ns1:PodaciOVrstamaPrihoda>
  </ns1:DeklarisaniPodaciOVrstamaPrihoda>
  <ns1:Ukupno>
    <ns1:FondSati>0.00</ns1:FondSati>
    <ns1:BrutoPrihod>234.00</ns1:BrutoPrihod>
    <ns1:OsnovicaZaPorez>234.00</ns1:OsnovicaZaPorez>
    <ns1:ObracunatiPorez>35.10</ns1:ObracunatiPorez>
    <ns1:PorezPlacenDrugojDrzavi>23.40</ns1:PorezPlacenDrugojDrzavi>
    <ns1:PorezZaUplatu>11.70</ns1:PorezZaUplatu>
    <ns1:OsnovicaZaDoprinose>0.00</ns1:OsnovicaZaDoprinose>
    <ns1:PIO>0.00</ns1:PIO>
    <ns1:ZDRAVSTVO>0.00</ns1:ZDRAVSTVO>
    <ns1:NEZAPOSLENOST>0.00</ns1:NEZAPOSLENOST>
  </ns1:Ukupno>
  <ns1:Kamata>
    <ns1:PorezZaUplatu>0</ns1:PorezZaUplatu>
    <ns1:OsnovicaZaDoprinose>0</ns1:OsnovicaZaDoprinose>
    <ns1:PIO>0</ns1:PIO>
    <ns1:ZDRAVSTVO>0</ns1:ZDRAVSTVO>
    <ns1:NEZAPOSLENOST>0</ns1:NEZAPOSLENOST>
  </ns1:Kamata>
  <ns1:PodaciODodatnojKamati>
  </ns1:PodaciODodatnojKamati>
</ns1:PodaciPoreskeDeklaracije>
''');
    });
  });
}
