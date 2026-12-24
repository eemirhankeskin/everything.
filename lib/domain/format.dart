import 'package:intl/intl.dart';

/// Türkçe biçimlendirme yardımcıları.
class Fmt {
  static const _weekdayShort = ['P', 'S', 'Ç', 'P', 'C', 'C', 'P']; // Pzt..Paz

  static final _money = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 0,
  );
  static final _moneyWithKurus = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 2,
  );
  static final _decimal = NumberFormat.decimalPattern('tr_TR');

  /// Kuruş cinsinden tutarı "₺48.200" biçiminde gösterir.
  static String money(int minor, {bool hideKurus = true}) {
    final lira = minor / 100;
    if (!hideKurus && minor % 100 != 0) {
      return _moneyWithKurus.format(lira);
    }
    return _money.format(lira);
  }

  static String moneyCompact(int minor) {
    final lira = minor / 100;
    if (lira.abs() >= 1000000) {
      return '₺${(lira / 1000000).toStringAsFixed(2).replaceAll('.', ',')}M';
    }
    return _money.format(lira);
  }

  static String number(num value) => _decimal.format(value);

  /// Kullanıcının yazdığı tutarı kuruşa çevirir: "1.250" → 125000, "12,5" → 1250,
  /// "12.50" → 1250, "₺48.200" → 4820000. Geçersiz veya negatifse null.
  static int? parseMinor(String input) {
    final s = input
        .trim()
        .replaceAll(' ', '')
        .replaceAll('\u00A0', '')
        .replaceAll('₺', '');
    if (s.isEmpty) return null;
    final String raw;
    if (s.contains(',')) {
      // "1.250,50" → binlik nokta, ondalık virgül
      raw = s.replaceAll('.', '').replaceAll(',', '.');
    } else {
      final parts = s.split('.');
      // "12.5" / "12.50" ondalık; "1.250" / "1.250.000" binlik ayırıcı
      raw = (parts.length == 2 && parts[1].length != 3)
          ? s
          : s.replaceAll('.', '');
    }
    final value = double.tryParse(raw);
    if (value == null || !value.isFinite || value < 0) return null;
    return (value * 100).round();
  }

  /// Düzenleme alanını doldurmak için kuruşu kısa tutara çevirir:
  /// 125000 → "1.250", 125050 → "1.250,50".
  static String moneyInput(int minor) {
    if (minor % 100 == 0) return number(minor ~/ 100);
    return _moneyWithKurus
        .format(minor / 100)
        .replaceAll('₺', '')
        .replaceAll('\u00A0', '')
        .trim();
  }

  static String weekdayLetter(DateTime d) => _weekdayShort[d.weekday - 1];

  /// "20 Aralık Pazar"
  static String longDate(DateTime d) =>
      DateFormat('d MMMM EEEE', 'tr_TR').format(d);

  /// "Cumartesi, 19 Aralık"
  static String weekdayDate(DateTime d) =>
      DateFormat('EEEE, d MMMM', 'tr_TR').format(d);

  /// "22 Ara"
  static String shortDate(DateTime d) => DateFormat('d MMM', 'tr_TR').format(d);

  /// "Aralık 2026"
  static String monthYear(DateTime d) =>
      DateFormat('MMMM yyyy', 'tr_TR').format(d);

  /// "Aralık"
  static String month(DateTime d) => DateFormat('MMMM', 'tr_TR').format(d);

  /// "Ara"
  static String monthShort(DateTime d) => DateFormat('MMM', 'tr_TR').format(d);

  /// "09:00"
  static String time(DateTime d) => DateFormat('HH:mm').format(d);

  /// "30 dk", "1 sa", "1 sa 30 dk"
  static String duration(Duration d) {
    final m = d.inMinutes;
    if (m < 60) return '$m dk';
    final h = m ~/ 60;
    final r = m % 60;
    return r == 0 ? '$h sa' : '$h sa $r dk';
  }

  /// Gün anahtarı: 2026-12-20
  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime startOfWeek(DateTime d) {
    final x = dateOnly(d);
    return x.subtract(Duration(days: x.weekday - 1));
  }

  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month);

  static DateTime addMonths(DateTime d, int months) =>
      DateTime(d.year, d.month + months, 1);

  /// Saat dilimine göre selamlama.
  static String greeting(DateTime now) {
    final h = now.hour;
    if (h >= 5 && h < 12) return 'Günaydın';
    if (h >= 12 && h < 18) return 'İyi günler';
    if (h >= 18 && h < 23) return 'İyi akşamlar';
    return 'İyi geceler';
  }

  /// "Bugün", "Yarın", "Dün" veya "22 Ara"
  static String relativeDay(DateTime target, DateTime now) {
    final a = dateOnly(now);
    final b = dateOnly(target);
    final diff = b.difference(a).inDays;
    if (diff == 0) return 'Bugün';
    if (diff == 1) return 'Yarın';
    if (diff == -1) return 'Dün';
    return shortDate(target);
  }

  /// "3 gün sonra" / "2 gün gecikti"
  static String daysFromNow(DateTime target, DateTime now) {
    final diff = dateOnly(target).difference(dateOnly(now)).inDays;
    if (diff == 0) return 'Bugün';
    if (diff == 1) return 'Yarın';
    if (diff > 1) return '$diff gün sonra';
    if (diff == -1) return 'Dün';
    return '${-diff} gün gecikti';
  }

  static String percent(num ratio) => '%${(ratio * 100).round()}';

  /// Türkçe kurallarına uygun büyük harf (i → İ, ı → I).
  static String upperTr(String s) =>
      s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
}

/// Tanda gösterilecek ay adı kısaltması olmadan sayı → "3,2"
String trDecimal(double v, {int digits = 1}) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');
