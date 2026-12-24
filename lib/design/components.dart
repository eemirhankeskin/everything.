import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// Buzlu mavi gradyan zemin + yumuşak ışık lekeleri.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: p.background),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -140,
            right: -100,
            child: _Glow(
              color: dark
                  ? p.accent.withValues(alpha: 0.14)
                  : const Color(0x66FFFFFF),
              size: 420,
            ),
          ),
          Positioned(
            bottom: -180,
            left: -120,
            child: _Glow(
              color: dark
                  ? p.accent.withValues(alpha: 0.10)
                  : p.accent.withValues(alpha: 0.10),
              size: 480,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
            stops: const [0.0, 1.0],
          ),
        ),
      ),
    );
  }
}

/// Dokunma geri bildirimi: hafif küçülme.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.975,
    this.borderRadius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final BorderRadius? borderRadius;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Mockup'taki yarı saydam, yumuşak gölgeli kart.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = AppRadius.card,
    this.onTap,
    this.onLongPress,
    this.color,
    this.blur = false,
    this.margin,
    this.width,
    this.height,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final bool blur;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final r = BorderRadius.circular(radius);
    Widget box = Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? p.card) : null,
        gradient: gradient,
        borderRadius: r,
        border: Border.all(color: p.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 30,
            offset: const Offset(0, 12),
            spreadRadius: -10,
          ),
        ],
      ),
      child: child,
    );
    if (blur) {
      box = ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: box,
        ),
      );
    }
    if (onTap != null || onLongPress != null) {
      return Pressable(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: r,
        child: box,
      );
    }
    return box;
  }
}

/// Mockup'taki mavi çipler: "Proje", "Kişi", "30 dk"...
class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    this.bg,
    this.fg,
    this.icon,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.fontSize = 12.5,
    this.onTap,
  });

  final String text;
  final Color? bg;
  final Color? fg;
  final IconData? icon;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final chip = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg ?? p.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: fg ?? p.accent),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: fg ?? p.accent,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return chip;
    return Pressable(onTap: onTap, child: chip);
  }
}

/// İnce, tam yuvarlak ilerleme çubuğu.
class ProgressLine extends StatelessWidget {
  const ProgressLine({
    super.key,
    required this.value,
    this.height = 6,
    this.color,
    this.track,
    this.animate = true,
  });

  final double value;
  final double height;
  final Color? color;
  final Color? track;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final v = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, c) {
            Widget bar(double t) => Stack(
              children: [
                Container(color: track ?? p.track),
                Container(
                  width: c.maxWidth * t,
                  decoration: BoxDecoration(
                    color: color ?? p.accent,
                    borderRadius: BorderRadius.circular(height),
                  ),
                ),
              ],
            );
            if (!animate) return bar(v);
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: v),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (_, t, _) => bar(t),
            );
          },
        ),
      ),
    );
  }
}

/// Görev/alışkanlık için yuvarlatılmış onay kutusu.
class CheckSquare extends StatelessWidget {
  const CheckSquare({
    super.key,
    required this.done,
    this.size = 24,
    this.radius = 8,
  });

  final bool done;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: done ? p.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: done ? p.accent : p.textDim.withValues(alpha: 0.55),
          width: 1.6,
        ),
      ),
      child: AnimatedScale(
        scale: done ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: Icon(Icons.check_rounded, size: size * 0.68, color: p.onAccent),
      ),
    );
  }
}

/// Başlık satırı: sol başlık, sağ aksiyon/etiket.
class SectionRow extends StatelessWidget {
  const SectionRow(this.title, {super.key, this.trailing, this.subtitle});

  final String title;
  final Widget? trailing;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.section(p)),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: AppText.caption(p)),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class LetterAvatar extends StatelessWidget {
  const LetterAvatar(
    this.letter, {
    super.key,
    this.size = 44,
    this.onTap,
    this.semanticLabel,
  });

  final String letter;
  final double size;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final avatar = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? p.accentSoft
            : const Color(0xFFF7F9FD),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
            spreadRadius: -6,
          ),
        ],
      ),
      child: semanticLabel == null
          ? Text(
              letter,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: size * 0.36,
                fontWeight: FontWeight.w800,
                color: p.accent,
              ),
            )
          : ExcludeSemantics(
              child: Text(
                letter,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: size * 0.36,
                  fontWeight: FontWeight.w800,
                  color: p.accent,
                ),
              ),
            ),
    );
    final tappable = onTap == null
        ? avatar
        : Pressable(onTap: onTap, child: avatar);
    if (semanticLabel == null) return tappable;
    return Semantics(
      label: semanticLabel,
      button: onTap != null,
      child: tappable,
    );
  }
}

class EmptyHint extends StatelessWidget {
  const EmptyHint(
    this.text, {
    super.key,
    this.icon = Icons.check_circle_outline_rounded,
  });

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 18, color: p.textDim.withValues(alpha: 0.7)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: AppText.label(p))),
        ],
      ),
    );
  }
}

/// Cam yüzeyli, sürüklenebilir alt sayfa.
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    // Kök navigatör: sayfalar sekme kabuğunun içinde açıldığı için aksi halde
    // alt sayfa yüzen alt navigasyon çubuğunun arkasında kalıyordu.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x33101828),
    builder: (ctx) =>
        _GlassSheet(title: title, subtitle: subtitle, child: builder(ctx)),
  );
}

class _GlassSheet extends StatelessWidget {
  const _GlassSheet({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: BoxDecoration(
          color: p.sheet,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          border: Border.all(color: p.cardBorder),
          boxShadow: [
            BoxShadow(
              color: p.shadow,
              blurRadius: 40,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4.5,
                decoration: BoxDecoration(
                  color: p.textDim.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppText.pageTitle(p).copyWith(fontSize: 24),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(subtitle!, style: AppText.label(p)),
                          ],
                        ],
                      ),
                    ),
                    Pressable(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: p.accentSoft,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: p.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(child: SingleChildScrollView(child: child)),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

/// Form alanları için ortak cam input.
class GlassField extends StatelessWidget {
  const GlassField({
    super.key,
    required this.controller,
    required this.hint,
    this.prefixIcon,
    this.maxLines = 1,
    this.autofocus = false,
    this.onSubmitted,
    this.textInputAction,
    this.keyboardType,
    this.suffix,
    this.onChanged,
  });

  final ValueChanged<String>? onChanged;

  final TextEditingController controller;
  final String hint;
  final IconData? prefixIcon;
  final int maxLines;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final TextInputType? keyboardType;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: p.cardBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (prefixIcon != null) ...[
            Icon(prefixIcon, size: 20, color: p.textDim),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              maxLines: maxLines,
              onSubmitted: onSubmitted,
              onChanged: onChanged,
              textInputAction: textInputAction,
              keyboardType: keyboardType,
              style: AppText.body(p),
              cursorColor: p.accent,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: AppText.body(p).copyWith(color: p.textDim),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          ?suffix,
        ],
      ),
    );
  }
}
