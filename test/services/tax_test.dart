import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fin_wise/services/domain/ledger.dart';
import 'package:fin_wise/services/tax/capital_gains.dart';
import 'package:fin_wise/services/tax/gains_excel.dart';
import 'package:fin_wise/services/tax/ibkr_csv.dart';
import 'package:fin_wise/services/tax/ibkr_import.dart';
import 'package:fin_wise/services/tax/nbs_rates.dart';
import 'package:fin_wise/services/tax/ppdg3r_xml.dart';
import 'package:fin_wise/services/tax/serbian_calendar.dart';
import 'package:fin_wise/services/tax/tax_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _header = 'Trades,Header,DataDiscriminator,Asset Category,Currency,'
    'Symbol,Date/Time,Quantity,T. Price,C. Price,Proceeds,Comm/Fee,Code';

String _trade(String symbol, String date, String quantity, String price,
        {String fee = '-1',
        String kind = 'Order',
        String category = 'Stocks'}) =>
    'Trades,Data,$kind,$category,USD,$symbol,"$date, 10:00:00",'
    '"$quantity",$price,0,0,$fee,O';

/// Rates by "CUR date"; everything else is 404.
NbsRates _rates(Map<String, double> table, [List<String>? requests]) =>
    NbsRates(client: MockClient((request) async {
      final parts = request.url.pathSegments;
      final key = '${parts[3].toUpperCase()} ${parts.last}';
      requests?.add(key);
      final rate = table[key];
      return rate == null
          ? http.Response('{}', 404)
          : http.Response(jsonEncode({'exchange_middle': rate}), 200);
    }));

LedgerTrade _ledger(String date, double units, double price,
        {String holding = 'VOO', String currency = 'USD'}) =>
    LedgerTrade(
      date: DateTime.parse(date),
      holding: holding,
      amount: units * price,
      units: units,
      currency: currency,
      originalPrice: currency.isEmpty ? 0 : price,
    );

void main() {
  group('calendar', () {
    test('Orthodox Easter', () {
      expect(orthodoxEaster(2025), DateTime(2025, 4, 20));
      expect(orthodoxEaster(2026), DateTime(2026, 4, 12));
      expect(orthodoxEaster(2024), DateTime(2024, 5, 5));
    });

    test('holidays', () {
      for (final day in [
        DateTime(2025, 1, 1),
        DateTime(2025, 1, 7),
        DateTime(2025, 2, 15),
        DateTime(2025, 2, 17), // 16 February 2025 was a Sunday
        DateTime(2025, 4, 18),
        DateTime(2025, 4, 21),
        DateTime(2025, 11, 11),
      ]) {
        expect(isSerbianHoliday(day), isTrue, reason: '$day');
      }
      expect(isSerbianHoliday(DateTime(2025, 3, 12)), isFalse);
      expect(isSerbianHoliday(DateTime(2025, 2, 18)), isFalse);
    });

    test('due date moves past weekends', () {
      // 30 July 2026 is a Thursday; 30 January 2027 a Saturday.
      expect(const HalfYear(2026, 1).dueDate, DateTime(2026, 7, 30));
      expect(const HalfYear(2026, 2).dueDate, DateTime(2027, 2, 1));
    });

    test('last finished half-year', () {
      expect(HalfYear.lastFinished(DateTime(2026, 12, 1)),
          const HalfYear(2026, 1));
      expect(
          HalfYear.lastFinished(DateTime(2026, 1, 5)), const HalfYear(2025, 2));
    });
  });

  group('rates', () {
    test('weekend uses Friday, results are cached', () async {
      final requests = <String>[];
      final rates = _rates({'USD 2026-03-06': 100}, requests);
      expect(await rates.rate('USD', DateTime(2026, 3, 8)), 100);
      expect(await rates.rate('usd', DateTime(2026, 3, 8)), 100);
      expect(requests, ['USD 2026-03-06']);
    });

    test('a missing rate throws, RSD is 1', () async {
      final rates = _rates({});
      expect(() => rates.rate('USD', DateTime(2026, 3, 4)),
          throwsA(isA<RateUnavailableException>()));
      expect(await rates.rate('RSD', DateTime(2026, 3, 4)), 1);
    });
  });

  group('csv', () {
    test('orders are read; totals, lots and forex are not', () {
      final result = parseIbkrCsv([
        '﻿Statement,Header,Field Name,Field Value',
        _header,
        _trade('VOO', '2026-01-05', '1,200', '100.5'),
        _trade('VOO', '2026-01-05', '1,200', '100.5', kind: 'Trade'),
        _trade('VOO', '2025-01-05', '5', '90', kind: 'ClosedLot'),
        _trade('EUR.USD', '2026-01-05', '5', '1', category: 'Forex'),
        _trade('SPY 20C', '2026-01-06', '1', '2',
            category: 'Equity and Index Options'),
        'Trades,SubTotal,,Stocks,USD,VOO,,1200,,,,-1,',
        'Trades,Total,,Stocks,USD,,,,,,,-1,',
      ].join('\r\n'));
      expect(result.recognized, isTrue);
      final trade = result.trades.single;
      expect(trade.quantity, 1200);
      expect(trade.price, 100.5);
      expect(trade.commission, 1);
      expect(trade.date, DateTime(2026, 1, 5));
      expect(result.skipped.single.row, contains('SPY 20C'));
      expect(result.skipped.single.reason, SkipReason.unsupported);
    });

    test('identical fills stay apart with stable ids', () {
      final text = [
        _header,
        _trade('VOO', '2026-01-05', '1', '100'),
        _trade('VOO', '2026-01-05', '1', '100'),
      ].join('\n');
      final first = parseIbkrCsv(text).trades.map((t) => t.id).toList();
      expect(first.toSet().length, 2);
      expect(parseIbkrCsv(text).trades.map((t) => t.id), first);
    });

    test('several statements merge by date without duplicates', () {
      final y2025 = parseIbkrCsv([
        _header,
        _trade('VOO', '2025-12-01', '1', '90'),
        _trade('VOO', '2026-01-05', '1', '100'),
      ].join('\n'));
      final y2026 = parseIbkrCsv([
        _header,
        _trade('VOO', '2026-01-05', '1', '100'),
        _trade('VOO', '2026-02-01', '-2', '110'),
      ].join('\n'));
      final merged = mergeIbkrStatements([y2026, y2025], names: ['a', 'b']);
      expect(merged.recognized, isTrue);
      expect(merged.trades.map((t) => t.date), [
        DateTime(2025, 12, 1),
        DateTime(2026, 1, 5),
        DateTime(2026, 2, 1),
      ]);
      expect(mergeIbkrStatements([y2025, const IbkrStatement()]).recognized,
          isFalse);
    });

    test('unreadable rows are reported and other files refused', () {
      final result = parseIbkrCsv(
          '$_header\n${_trade('VOO', '2026-01-05', 'abc', '100')}');
      expect(result.trades, isEmpty);
      expect(result.skipped, hasLength(1));
      expect(parseIbkrCsv('a,b\n1,2').recognized, isFalse);
      expect(
          parseIbkrCsv('Corporate Actions,Data,Stocks,USD').hasCorporateActions,
          isTrue);
    });

    test('quotes and line breaks', () {
      expect(parseCsv('"a ""b""","c\nd"\r\ne,\n'), [
        ['a "b"', 'c\nd'],
        ['e', ''],
      ]);
    });
  });

  group('import', () {
    final statement = parseIbkrCsv([
      _header,
      _trade('VOO', '2026-01-05', '2', '100'),
      _trade('VOO', '2026-01-08', '-1', '120'),
    ].join('\n'));

    test('a second import of the same file adds nothing', () async {
      final rates = _rates({
        'USD 2026-01-05': 100, 'EUR 2026-01-05': 117, //
        'USD 2026-01-08': 100, 'EUR 2026-01-08': 117,
      });
      final plan = planImport(
          statement: statement, ledger: const [], tickers: {'S&P': 'NYSE:VOO'});
      expect(plan.single.holding, 'S&P');
      final trades = await convertTrades(plan, rates);
      expect(trades.first.amount, closeTo(201 * 100 / 117, 1e-9));
      expect(trades.last.amount, closeTo(-119 * 100 / 117, 1e-9));
      expect(trades.last.originalPrice, 120);

      final again = planImport(
          statement: statement, ledger: trades, tickers: {'S&P': 'NYSE:VOO'});
      expect(again.single.trades, isEmpty);
      expect(again.single.duplicates, 2);
      expect(manualRows(trades, 'S&P'), 0);
    });

    test('a missing rate stops the conversion', () {
      final plan =
          planImport(statement: statement, ledger: const [], tickers: {});
      expect(plan.single.holding, 'VOO');
      expect(() => convertTrades(plan, _rates({})),
          throwsA(isA<RateUnavailableException>()));
    });
  });

  group('gains', () {
    const period = HalfYear(2026, 1);

    test('partial lots, rounding and tax', () async {
      final report = await buildGainsReport(
        ledger: [
          _ledger('2025-03-03', 10, 100),
          _ledger('2025-03-04', 10, 200),
          _ledger('2026-03-03', -15, 150),
        ],
        period: period,
        rates: _rates({
          'USD 2025-03-03': 110,
          'USD 2025-03-04': 111,
          'USD 2026-03-03': 100,
        }),
        symbols: {'voo': 'VOO1'},
      );
      expect(report.entries.map((e) => e.units), [10, 5]);
      expect(report.entries.map((e) => e.gain), [40000, -36000]);
      expect(report.entries.first.symbol, 'VOO1');
      expect(report.totalGain, 40000);
      expect(report.totalLoss, 36000);
      expect(report.base, 4000);
      expect(report.tax, 600);
      expect(report.canFile, isTrue);
    });

    test('ten years exempt', () async {
      expect(isHoldingExempt(DateTime(2016, 2, 29), DateTime(2026, 2, 28)),
          isTrue);
      expect(
          isHoldingExempt(DateTime(2016, 5, 2), DateTime(2026, 5, 1)), isFalse);
      final report = await buildGainsReport(
        ledger: [_ledger('2015-03-03', 1, 10), _ledger('2026-03-03', -1, 50)],
        period: period,
        rates: _rates({'USD 2015-03-03': 100, 'USD 2026-03-03': 100}),
      );
      expect(report.entries.single.exempt, isTrue);
      expect(report.tax, 0);
    });

    test('estimated or missing purchases block the documents', () async {
      final report = await buildGainsReport(
        ledger: [
          _ledger('2025-03-03', 1, 10, currency: ''),
          _ledger('2026-03-03', -1, 50),
          _ledger('2026-03-03', -1, 50, holding: 'BMW'),
        ],
        period: period,
        rates: _rates({}),
      );
      expect(report.problems, hasLength(2));
      expect(report.canFile, isFalse);
    });

    test('sales outside the half-year only consume lots', () async {
      final report = await buildGainsReport(
        ledger: [
          _ledger('2025-03-03', 1, 10),
          _ledger('2025-03-04', 1, 20),
          _ledger('2025-12-31', -1, 50),
          _ledger('2026-06-30', -1, 50),
        ],
        period: period,
        rates: _rates({'USD 2025-03-04': 100, 'USD 2026-06-30': 100}),
      );
      expect(report.entries.single.gain, 3000);
    });

    test('rounding', () {
      expect(roundMoney(1.005), 1.01);
      expect(roundMoney(-1.005), -1.01);
      expect(roundMoney(2.344), 2.34);
    });
  });

  test('xml and excel', () {
    final report = GainsReport(period: const HalfYear(2026, 1), entries: [
      GainEntry(
        symbol: 'VOO',
        saleDate: DateTime(2026, 3, 3),
        purchaseDate: DateTime(2025, 3, 3),
        units: 1.5,
        saleValueRsd: 1500,
        purchaseValueRsd: 1000,
        exempt: false,
      ),
    ]);
    final xml = buildPpdg3rXml(
      report: report,
      profile: const TaxProfile(
        jmbg: '0000000000000',
        name: 'Test Osoba',
        address: 'Ulica 1',
        municipalityCode: '013',
        phone: '0',
        email: 'test@example.com',
        ibkrAccount: 'U1234567',
      ),
      today: DateTime(2026, 7, 10),
    );
    expect(xml, '''
<?xml version="1.0"?>
<ns1:PodaciPoreskeDeklaracije xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:ns1="http://pid.purs.gov.rs">
  <ns1:PodaciOPrijavi>
    <ns1:VrstaPrijave>1</ns1:VrstaPrijave>
    <ns1:OsnovZaPrijavu>4</ns1:OsnovZaPrijavu>
    <ns1:DatumOstvarenjaPrihodaDelaPrihoda>2026-06-30</ns1:DatumOstvarenjaPrihodaDelaPrihoda>
    <ns1:IsplataUDelovima>0</ns1:IsplataUDelovima>
    <ns1:DatumDospelostiZaPodnosenjePoreskePrijave>2026-07-30</ns1:DatumDospelostiZaPodnosenjePoreskePrijave>
    <ns1:DatumINacinPodnosenjaPrijave>
      <ns1:DatumPodnosenjaPrijave>2026-07-10</ns1:DatumPodnosenjaPrijave>
      <ns1:NacinPodnosenjaPrijave>E</ns1:NacinPodnosenjaPrijave>
    </ns1:DatumINacinPodnosenjaPrijave>
  </ns1:PodaciOPrijavi>
  <ns1:PodaciOPoreskomObvezniku>
    <ns1:TipPoreskogObveznika>1</ns1:TipPoreskogObveznika>
    <ns1:PoreskiIdentifikacioniBroj>0000000000000</ns1:PoreskiIdentifikacioniBroj>
    <ns1:ImeIPrezimePoreskogObveznika><![CDATA[TEST OSOBA]]></ns1:ImeIPrezimePoreskogObveznika>
    <ns1:PrebivalisteBoravistePoreskogObveznika>013</ns1:PrebivalisteBoravistePoreskogObveznika>
    <ns1:AdresaPoreskogObveznika><![CDATA[ULICA 1]]></ns1:AdresaPoreskogObveznika>
    <ns1:TelefonKontaktOsobe>0</ns1:TelefonKontaktOsobe>
    <ns1:ElektronskaPosta><![CDATA[test@example.com]]></ns1:ElektronskaPosta>
    <ns1:JMBGPodnosiocaPrijave>0000000000000</ns1:JMBGPodnosiocaPrijave>
  </ns1:PodaciOPoreskomObvezniku>
  <ns1:DeklarisanoPrenosHOVInvesticionihJed>
    <ns1:PodaciOPrenosuHOVInvesticionihJed id="1">
      <ns1:RedniBroj>1</ns1:RedniBroj>
      <ns1:NazivEmitenta><![CDATA[VOO]]></ns1:NazivEmitenta>
      <ns1:DatumPrenosaHOV>2026-03-03</ns1:DatumPrenosaHOV>
      <ns1:BrojDokumentaOPrenosu>U1234567_2026_IBKR_H1</ns1:BrojDokumentaOPrenosu>
      <ns1:BrojPrenetihHOVInvesticionihJed>1.50</ns1:BrojPrenetihHOVInvesticionihJed>
      <ns1:ProdajnaCena>1500.00</ns1:ProdajnaCena>
      <ns1:Sticanje>
        <ns1:DatumSticanja>2025-03-03</ns1:DatumSticanja>
        <ns1:NabavnaCena>1000.00</ns1:NabavnaCena>
        <ns1:BrojDokumentaOSticanju>U1234567_2025_IBKR_H1</ns1:BrojDokumentaOSticanju>
        <ns1:BrojStecenihHOVInvesticionihJed>1.50</ns1:BrojStecenihHOVInvesticionihJed>
      </ns1:Sticanje>
      <ns1:KapitalniDobitak>500.00</ns1:KapitalniDobitak>
      <ns1:KapitalniGubitak>0.00</ns1:KapitalniGubitak>
    </ns1:PodaciOPrenosuHOVInvesticionihJed>
  </ns1:DeklarisanoPrenosHOVInvesticionihJed>
  <ns1:PodaciOUtvrđivanju>
    <ns1:UkupanKapitalniDobitak>500.00</ns1:UkupanKapitalniDobitak>
    <ns1:UkupanKapitalniGubitak>0.00</ns1:UkupanKapitalniGubitak>
    <ns1:Osnovica>500.00</ns1:Osnovica>
    <ns1:PorezZaUplatu>75.00</ns1:PorezZaUplatu>
  </ns1:PodaciOUtvrđivanju>
  <ns1:DeklarisanoPriloziUzPrijavu>
    <ns1:PriloziUzPrijavu>
      <ns1:RedniBroj>1</ns1:RedniBroj>
      <ns1:fileName>U1234567_2025_IBKR_H1.pdf</ns1:fileName>
      <ns1:fileUrl>http://localhost/placeholder.pdf</ns1:fileUrl>
    </ns1:PriloziUzPrijavu>
    <ns1:PriloziUzPrijavu>
      <ns1:RedniBroj>2</ns1:RedniBroj>
      <ns1:fileName>U1234567_2026_IBKR_H1.pdf</ns1:fileName>
      <ns1:fileUrl>http://localhost/placeholder.pdf</ns1:fileUrl>
    </ns1:PriloziUzPrijavu>
  </ns1:DeklarisanoPriloziUzPrijavu>
</ns1:PodaciPoreskeDeklaracije>
''');
    String filingType(DateTime today) => RegExp(r'VrstaPrijave>([0-9])<')
        .firstMatch(buildPpdg3rXml(
            report: report, profile: const TaxProfile(), today: today))!
        .group(1)!;
    // The whole last day is still in time.
    expect(filingType(DateTime(2026, 7, 30, 23, 59)), '1');
    expect(filingType(DateTime(2026, 7, 31)), '3');

    expect(ppdg3rFileName(report.period), 'ppdg3r-2026-H1.xml');
    expect(
        evidenceName(const TaxProfile(), DateTime(2023, 7, 1)), '2023_IBKR_H2');

    final sheet = Excel.decodeBytes(buildGainsExcel(report))['PPDG-3R'];
    expect(sheet.rows[1].first?.value.toString(), 'VOO');
  });
}
