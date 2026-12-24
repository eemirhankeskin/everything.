import 'package:everything/domain/format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR');
  });

  group('Fmt.money', () {
    test('lira tutarını tr_TR biçiminde gösterir', () {
      final s = Fmt.money(4820000);
      expect(s, startsWith('₺'));
      expect(s, contains('48.200'));
    });

    test('kuruş isteğe bağlı gösterilir', () {
      expect(Fmt.money(125050, hideKurus: false), contains('1.250,50'));
      expect(Fmt.money(125000, hideKurus: false), isNot(contains(',')));
    });

    test('sıfır ve negatif tutar', () {
      expect(Fmt.money(0), contains('0'));
      expect(Fmt.money(-250000), contains('2.500'));
    });

    test('moneyCompact milyonları kısaltır', () {
      expect(Fmt.moneyCompact(250000000), '₺2,50M');
      expect(Fmt.moneyCompact(125000), contains('1.250'));
    });
  });

  group('Fmt.parseMinor', () {
    test('binlik nokta ve ondalık virgülü anlar', () {
      expect(Fmt.parseMinor('1.250'), 125000);
      expect(Fmt.parseMinor('1.250,50'), 125050);
      expect(Fmt.parseMinor('₺48.200'), 4820000);
      expect(Fmt.parseMinor('1.250.000'), 125000000);
    });

    test('ondalık noktayı anlar', () {
      expect(Fmt.parseMinor('12.5'), 1250);
      expect(Fmt.parseMinor('12.50'), 1250);
      expect(Fmt.parseMinor('12,5'), 1250);
      expect(Fmt.parseMinor('0,01'), 1);
    });

    test('boşluk ve lira simgesini yok sayar', () {
      expect(Fmt.parseMinor(' 250 ₺ '), 25000);
      expect(Fmt.parseMinor('0'), 0);
    });

    test('geçersiz veya negatif girdide null döner', () {
      expect(Fmt.parseMinor(''), isNull);
      expect(Fmt.parseMinor('   '), isNull);
      expect(Fmt.parseMinor('abc'), isNull);
      expect(Fmt.parseMinor('-50'), isNull);
      expect(Fmt.parseMinor('12,3,4'), isNull);
    });

    test('moneyInput ile gidiş-dönüş tutarlıdır', () {
      expect(Fmt.moneyInput(125000), '1.250');
      expect(Fmt.parseMinor(Fmt.moneyInput(125000)), 125000);
      final withKurus = Fmt.moneyInput(125050);
      expect(withKurus, contains('1.250,50'));
      expect(Fmt.parseMinor(withKurus), 125050);
      expect(Fmt.parseMinor(Fmt.moneyInput(0)), 0);
    });
  });

  group('tarih ve süre biçimleri', () {
    final now = DateTime(2026, 12, 20, 14, 30);

    test('longDate Türkçe gün ve ay adı kullanır', () {
      expect(Fmt.longDate(now), '20 Aralık Pazar');
    });

    test('shortDate, monthYear, time', () {
      expect(Fmt.shortDate(now), '20 Ara');
      expect(Fmt.monthYear(now), 'Aralık 2026');
      expect(Fmt.time(now), '14:30');
    });

    test('relativeDay', () {
      expect(Fmt.relativeDay(now, now), 'Bugün');
      expect(Fmt.relativeDay(DateTime(2026, 12, 21), now), 'Yarın');
      expect(Fmt.relativeDay(DateTime(2026, 12, 19), now), 'Dün');
      expect(Fmt.relativeDay(DateTime(2026, 12, 25), now), '25 Ara');
    });

    test('daysFromNow', () {
      expect(Fmt.daysFromNow(now, now), 'Bugün');
      expect(Fmt.daysFromNow(DateTime(2026, 12, 21), now), 'Yarın');
      expect(Fmt.daysFromNow(DateTime(2026, 12, 23), now), '3 gün sonra');
      expect(Fmt.daysFromNow(DateTime(2026, 12, 19), now), 'Dün');
      expect(Fmt.daysFromNow(DateTime(2026, 12, 17), now), '3 gün gecikti');
    });

    test('duration', () {
      expect(Fmt.duration(const Duration(minutes: 45)), '45 dk');
      expect(Fmt.duration(const Duration(minutes: 60)), '1 sa');
      expect(Fmt.duration(const Duration(minutes: 90)), '1 sa 30 dk');
      expect(Fmt.duration(const Duration(minutes: 125)), '2 sa 5 dk');
    });

    test('dateOnly, isSameDay, startOfWeek, addMonths', () {
      expect(Fmt.dateOnly(now), DateTime(2026, 12, 20));
      expect(Fmt.isSameDay(now, DateTime(2026, 12, 20, 23, 59)), isTrue);
      expect(Fmt.isSameDay(now, DateTime(2026, 12, 21)), isFalse);
      // 20 Aralık 2026 Pazar → hafta başı 14 Aralık Pazartesi
      expect(Fmt.startOfWeek(now), DateTime(2026, 12, 14));
      expect(Fmt.addMonths(now, 1), DateTime(2027, 1, 1));
      expect(Fmt.dayKey(now), '2026-12-20');
    });

    test('greeting günün saatine göre değişir', () {
      expect(Fmt.greeting(DateTime(2026, 12, 20, 8)), 'Günaydın');
      expect(Fmt.greeting(DateTime(2026, 12, 20, 14)), 'İyi günler');
      expect(Fmt.greeting(DateTime(2026, 12, 20, 20)), 'İyi akşamlar');
      expect(Fmt.greeting(DateTime(2026, 12, 20, 2)), 'İyi geceler');
    });
  });

  test('percent ve upperTr', () {
    expect(Fmt.percent(0.644), '%64');
    expect(Fmt.percent(1), '%100');
    expect(Fmt.upperTr('içimdeki ışık'), 'İÇİMDEKİ IŞIK');
  });

  test('trDecimal ondalık virgül kullanır', () {
    expect(trDecimal(3.24), '3,2');
    expect(trDecimal(12.0, digits: 0), '12');
  });
}
