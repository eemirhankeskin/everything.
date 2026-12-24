import 'package:material_ui/material_ui.dart';

/// everything. tasarım token'ları.
/// Değerler mockup'tan piksel örneklemesiyle ölçüldü.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.bgTop,
    required this.bgMid,
    required this.bgBottom,
    required this.card,
    required this.cardBorder,
    required this.accent,
    required this.accentSoft,
    required this.badge,
    required this.track,
    required this.text,
    required this.textDim,
    required this.chart,
    required this.navBg,
    required this.navActive,
    required this.sheet,
    required this.shadow,
    required this.onAccent,
    required this.danger,
    required this.success,
  });

  final Color bgTop;
  final Color bgMid;
  final Color bgBottom;
  final Color card;
  final Color cardBorder;
  final Color accent;
  final Color accentSoft;
  final Color badge;
  final Color track;
  final Color text;
  final Color textDim;
  final Color chart;
  final Color navBg;
  final Color navActive;
  final Color sheet;
  final Color shadow;
  final Color onAccent;
  final Color danger;
  final Color success;

  static const light = AppPalette(
    bgTop: Color(0xFFEEF1F8),
    bgMid: Color(0xFFF3F6FB),
    bgBottom: Color(0xFFDEE6F3),
    card: Color(0xFFF6F7FB),
    cardBorder: Color(0x99FFFFFF),
    accent: Color(0xFF0B6CE1),
    accentSoft: Color(0xFFD9E6F7),
    badge: Color(0xFFDAE7F8),
    track: Color(0xFFDEE1E6),
    text: Color(0xFF14191F),
    textDim: Color(0xFF7C8799),
    chart: Color(0xFF9AA7BA),
    navBg: Color(0xFFE1E7F3),
    navActive: Color(0xFFDCE7F8),
    sheet: Color(0xFFF4F7FC),
    shadow: Color(0x1F2B6CB0),
    onAccent: Color(0xFFFFFFFF),
    danger: Color(0xFFD64545),
    success: Color(0xFF1E9E6A),
  );

  static const dark = AppPalette(
    bgTop: Color(0xFF0B0D12),
    bgMid: Color(0xFF0E1118),
    bgBottom: Color(0xFF090B10),
    card: Color(0xFF171B23),
    cardBorder: Color(0x14FFFFFF),
    accent: Color(0xFF3B8CFF),
    accentSoft: Color(0xFF172C4A),
    badge: Color(0xFF16304F),
    track: Color(0xFF262C37),
    text: Color(0xFFF2F4F8),
    textDim: Color(0xFF8B95A7),
    chart: Color(0xFF4A5568),
    navBg: Color(0xFF141922),
    navActive: Color(0xFF1B2B45),
    sheet: Color(0xFF161A22),
    shadow: Color(0x66000000),
    onAccent: Color(0xFFFFFFFF),
    danger: Color(0xFFFF6B6B),
    success: Color(0xFF3DDC97),
  );

  LinearGradient get background => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [bgTop, bgMid, bgBottom],
    stops: const [0.0, 0.55, 1.0],
  );

  @override
  AppPalette copyWith({
    Color? bgTop,
    Color? bgMid,
    Color? bgBottom,
    Color? card,
    Color? cardBorder,
    Color? accent,
    Color? accentSoft,
    Color? badge,
    Color? track,
    Color? text,
    Color? textDim,
    Color? chart,
    Color? navBg,
    Color? navActive,
    Color? sheet,
    Color? shadow,
    Color? onAccent,
    Color? danger,
    Color? success,
  }) {
    return AppPalette(
      bgTop: bgTop ?? this.bgTop,
      bgMid: bgMid ?? this.bgMid,
      bgBottom: bgBottom ?? this.bgBottom,
      card: card ?? this.card,
      cardBorder: cardBorder ?? this.cardBorder,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      badge: badge ?? this.badge,
      track: track ?? this.track,
      text: text ?? this.text,
      textDim: textDim ?? this.textDim,
      chart: chart ?? this.chart,
      navBg: navBg ?? this.navBg,
      navActive: navActive ?? this.navActive,
      sheet: sheet ?? this.sheet,
      shadow: shadow ?? this.shadow,
      onAccent: onAccent ?? this.onAccent,
      danger: danger ?? this.danger,
      success: success ?? this.success,
    );
  }

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      bgTop: Color.lerp(bgTop, other.bgTop, t)!,
      bgMid: Color.lerp(bgMid, other.bgMid, t)!,
      bgBottom: Color.lerp(bgBottom, other.bgBottom, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      badge: Color.lerp(badge, other.badge, t)!,
      track: Color.lerp(track, other.track, t)!,
      text: Color.lerp(text, other.text, t)!,
      textDim: Color.lerp(textDim, other.textDim, t)!,
      chart: Color.lerp(chart, other.chart, t)!,
      navBg: Color.lerp(navBg, other.navBg, t)!,
      navActive: Color.lerp(navActive, other.navActive, t)!,
      sheet: Color.lerp(sheet, other.sheet, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      success: Color.lerp(success, other.success, t)!,
    );
  }
}

class AppRadius {
  static const double card = 26;
  static const double tile = 24;
  static const double chip = 999;
  static const double nav = 40;
  static const double day = 16;
  static const double sheet = 30;
  static const double field = 22;
}

class AppGap {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 22;
  static const double page = 20;
}

extension PaletteContext on BuildContext {
  AppPalette get pal => Theme.of(this).extension<AppPalette>()!;
}
