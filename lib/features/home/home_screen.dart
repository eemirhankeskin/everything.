import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../data/db.dart';
import '../../data/repo.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/format.dart';
import '../../domain/insights.dart';
import '../dashboard/widget_registry.dart';
import '../shared/search_sheet.dart';
import 'home_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final async = ref.watch(homeDataProvider);
    if (async.hasError && !async.hasValue) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, size: 36, color: p.danger),
              const SizedBox(height: 10),
              Text('Veriler yüklenemedi', style: AppText.section(p)),
              const SizedBox(height: 6),
              Text(
                '${async.error}',
                textAlign: TextAlign.center,
                style: AppText.caption(p),
              ),
              const SizedBox(height: 14),
              Pill(
                'Tekrar dene',
                onTap: () => ref.invalidate(homeDataProvider),
              ),
            ],
          ),
        ),
      );
    }
    return async.when(
      loading: () => const _HomeLoading(),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Veriler yüklenemedi.\n$e', style: AppText.body(p)),
        ),
      ),
      data: (home) => _HomeBody(home: home),
    );
  }
}

class _HomeLoading extends StatelessWidget {
  const _HomeLoading();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: context.pal.accent,
            ),
          ),
          const SizedBox(height: 14),
          Text('everything. hazırlanıyor…', style: AppText.label(context.pal)),
        ],
      ),
    );
  }
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody({required this.home});

  final HomeData home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final engine = InsightsEngine(home);
    // Dar telefonlarda (ör. iPhone 13, 390 pt) tarih satırı aksiyon düğmeleriyle aynı satıra
    // sığmıyor; başlık üç satıra açılır: marka + aksiyonlar / tarih / selamlama.
    // Aynı nedenle yarım genişlikli ("Uzun") bileşenler de tek sütuna iner.
    final compact = MediaQuery.sizeOf(context).width < 470;
    final widgetRows = _buildRows(
      home.widgets.where((w) => w.visible).toList(),
      compact: compact,
    );
    final demoPill = Pill(
      'Demo',
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      fontSize: 11,
      onTap: () => _showDemoInfo(context, ref),
    );
    final actions = <Widget>[
      _HeaderAction(
        icon: Icons.search_rounded,
        label: 'Ara',
        onTap: () => showSearchSheet(context, ref),
      ),
      const SizedBox(width: 8),
      _HeaderAction(
        icon: Icons.notifications_none_rounded,
        label: _notificationCount(home) > 0
            ? 'Bildirimler · ${_notificationCount(home)} yaklaşan'
            : 'Bildirimler',
        badge: _notificationCount(home),
        onTap: () => _showNotifications(context, home),
      ),
      const SizedBox(width: 8),
      LetterAvatar(
        home.userName.isEmpty
            ? 'B'
            : home.userName.characters.first.toUpperCase(),
        size: 42,
        semanticLabel: 'Profil',
        onTap: () => context.go('/profile'),
      ),
    ];

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          118 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Üst alan: tarih, selamlama, aksiyonlar ──────
            if (compact) ...[
              Row(
                children: [
                  Flexible(
                    child: Text(
                      'everything.',
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: p.text,
                      ),
                    ),
                  ),
                  if (home.isDemo) ...[const SizedBox(width: 8), demoPill],
                  const Spacer(),
                  ...actions,
                ],
              ),
              const SizedBox(height: 12),
              Text(Fmt.weekdayDate(home.now), style: AppText.eyebrow(p)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${Fmt.greeting(home.now)}, ${home.userName}',
                  style: AppText.greeting(p),
                ),
              ),
              const SizedBox(height: 6),
              Text('Bugün kendin için neler yaptın?', style: AppText.label(p)),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'everything.',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                                color: p.text,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                ' · ${Fmt.weekdayDate(home.now)}',
                                style: AppText.eyebrow(p),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (home.isDemo) ...[
                              const SizedBox(width: 8),
                              demoPill,
                            ],
                          ],
                        ),
                        const SizedBox(height: 14),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${Fmt.greeting(home.now)}, ${home.userName}',
                            style: AppText.greeting(p),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Bugün kendin için neler yaptın?',
                          style: AppText.label(p),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ...actions,
                ],
              ),
            const SizedBox(height: 18),

            // ── Dashboard profilleri ────────────────────────
            if (home.profiles.isNotEmpty) ...[
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: home.profiles.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    if (i == home.profiles.length) {
                      return _ProfileChip(
                        label: 'Düzenle',
                        icon: Icons.tune_rounded,
                        active: false,
                        onTap: () => _showEditSheet(context, ref),
                      );
                    }
                    final profile = home.profiles[i];
                    return _ProfileChip(
                      label: profile.name,
                      icon: _profileIcon(profile.icon),
                      active: profile.id == home.activeProfileId,
                      onTap: () async {
                        final repo = await ref.read(repoProvider.future);
                        await repo.setActiveProfile(profile.id);
                        ref.refreshAll();
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Dashboard bileşenleri ───────────────────────
            if (widgetRows.isEmpty)
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Dashboard boş', style: AppText.section(p)),
                    const SizedBox(height: 6),
                    Text(
                      'Düzenle ile bileşen ekleyip sıralayabilirsin.',
                      style: AppText.label(p),
                    ),
                    const SizedBox(height: 10),
                    Pill('Düzenle', onTap: () => _showEditSheet(context, ref)),
                  ],
                ),
              )
            else
              for (var r = 0; r < widgetRows.length; r++) ...[
                if (r > 0) const SizedBox(height: 12),
                _WidgetRow(
                  row: widgetRows[r],
                  home: home,
                  engine: engine,
                  compact: compact,
                ),
              ],
          ],
        ),
      ),
    );
  }

  static int _notificationCount(HomeData home) {
    final today = Fmt.dateOnly(home.now);
    final limit = today.add(const Duration(days: 3));
    return home.upcoming
        .where((u) => !u.at.isBefore(today) && !u.at.isAfter(limit))
        .length;
  }

  static IconData _profileIcon(String name) => switch (name) {
    'work' => Icons.work_rounded,
    'savings' => Icons.savings_rounded,
    'person' => Icons.person_rounded,
    'home' => Icons.home_rounded,
    _ => Icons.auto_awesome_rounded,
  };

  static List<List<DashboardWidget>> _buildRows(
    List<DashboardWidget> raw, {
    bool compact = false,
  }) {
    // Kayıtlı boyut o bileşen için tanımlı değilse (ör. eski bir kayıt) varsayılana dön.
    final widgets = raw.map((w) {
      final meta = kWidgetRegistry[w.widgetId];
      if (meta == null || meta.sizes.contains(w.size)) return w;
      return w.copyWith(size: meta.defaultSize);
    }).toList();
    final rows = <List<DashboardWidget>>[];
    final pending = <DashboardWidget>[];
    for (final w in widgets) {
      if (isHalfWidth(w.size) && !compact) {
        pending.add(w);
        if (pending.length == 2) {
          rows.add(List.of(pending));
          pending.clear();
        }
      } else {
        if (pending.isNotEmpty) {
          rows.add(List.of(pending));
          pending.clear();
        }
        rows.add([w]);
      }
    }
    if (pending.isNotEmpty) rows.add(List.of(pending));
    return rows;
  }
}

class _WidgetRow extends ConsumerWidget {
  const _WidgetRow({
    required this.row,
    required this.home,
    required this.engine,
    this.compact = false,
  });

  final List<DashboardWidget> row;
  final HomeData home;
  final InsightsEngine engine;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (row.length == 1) {
      final w = row.first;
      final child = _build(context, ref, w);
      if (isHalfWidth(w.size) && !compact) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: child),
            const SizedBox(width: 12),
            const Expanded(child: SizedBox.shrink()),
          ],
        );
      }
      return child;
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _build(context, ref, row[0])),
          const SizedBox(width: 12),
          Expanded(child: _build(context, ref, row[1])),
        ],
      ),
    );
  }

  Widget _build(BuildContext context, WidgetRef ref, DashboardWidget w) =>
      buildDashboardWidget(
        context: context,
        ref: ref,
        home: home,
        engine: engine,
        w: w,
      );
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      label: label,
      button: true,
      child: Pressable(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: p.card,
                shape: BoxShape.circle,
                border: Border.all(color: p.cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: p.shadow,
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                    spreadRadius: -6,
                  ),
                ],
              ),
              child: Icon(icon, size: 20, color: p.text),
            ),
            if (badge > 0)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1.5,
                  ),
                  constraints: const BoxConstraints(minWidth: 18),
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.bgTop, width: 1.5),
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      '$badge',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProfileChip extends StatelessWidget {
  const _ProfileChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: active ? p.accent : p.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.accent : p.cardBorder),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: p.accent.withValues(alpha: 0.28),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                    spreadRadius: -4,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: active ? p.onAccent : p.accent),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: active ? p.onAccent : p.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Sayfalar / diyaloglar ─────────────────────────

void _showDemoInfo(BuildContext context, WidgetRef ref) {
  final p = context.pal;
  showGlassSheet<void>(
    context: context,
    title: 'Demo çalışma alanı',
    subtitle: 'Tüm ekranlar gerçek veriyle çalışır; bu veri örnek amaçlıdır.',
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bu çalışma alanındaki görevler, etkinlikler, finans kayıtları, notlar ve hedefler '
            'uygulamanın ilk açılışında oluşturuldu. Kendi verilerini eklemeye başlayabilirsin; '
            'demo verisini Ayarlar bölümünden temizleyebilirsin.',
            style: AppText.body(p),
          ),
          const SizedBox(height: 16),
          Pill(
            'Ayarları aç',
            onTap: () {
              Navigator.of(ctx).pop();
              context.go('/profile');
            },
          ),
        ],
      ),
    ),
  );
}

void _showNotifications(BuildContext context, HomeData home) {
  final p = context.pal;
  final limit = Fmt.dateOnly(home.now).add(const Duration(days: 7));
  final items = home.upcoming.where((u) => !u.at.isAfter(limit)).toList();
  showGlassSheet<void>(
    context: context,
    title: 'Bildirim merkezi',
    subtitle: 'Önümüzdeki 7 gün',
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (items.isEmpty)
            const EmptyHint('Önümüzdeki 7 gün için hatırlatma yok.')
          else
            for (final u in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: p.accentSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        u.kind == 'payment'
                            ? Icons.payments_outlined
                            : u.kind == 'birthday'
                            ? Icons.cake_outlined
                            : Icons.event_outlined,
                        size: 18,
                        color: p.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u.title, style: AppText.cardTitle(p)),
                          Text(
                            Fmt.daysFromNow(u.at, home.now),
                            style: AppText.caption(p),
                          ),
                        ],
                      ),
                    ),
                    if (u.amountMinor != null) Pill(Fmt.money(u.amountMinor!)),
                  ],
                ),
              ),
        ],
      ),
    ),
  );
}

Future<void> _showEditSheet(BuildContext context, WidgetRef ref) {
  return showGlassSheet<void>(
    context: context,
    title: 'Dashboard’u düzenle',
    subtitle: 'Sürükleyerek sırala · göz ile gizle · boyut seç',
    builder: (_) => const DashboardEditSheet(),
  );
}

/// Dashboard bileşenlerini sıralama, gizleme ve boyutlandırma.
class DashboardEditSheet extends ConsumerWidget {
  const DashboardEditSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final async = ref.watch(homeDataProvider);
    final home = async.value;
    if (home == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final all = home.widgets.toList()
      ..sort((a, b) => a.position.compareTo(b.position));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        itemCount: all.length,
        onReorderItem: (oldIndex, newIndex) async {
          final list = List<DashboardWidget>.of(all);
          final moved = list.removeAt(oldIndex);
          list.insert(newIndex, moved);
          final repo = await ref.read(repoProvider.future);
          await repo.reorderWidgets(list.map((e) => e.id).toList());
          ref.refreshAll();
        },
        itemBuilder: (context, index) {
          final w = all[index];
          final meta = kWidgetRegistry[w.widgetId];
          if (meta == null) {
            return const SizedBox.shrink(key: ValueKey('unknown'));
          }
          return Container(
            key: ValueKey(w.id),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: BoxDecoration(
              color: w.visible ? p.card : p.card.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.accentSoft,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(meta.icon, size: 17, color: p.accent),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(meta.title, style: AppText.cardTitle(p)),
                          Text(
                            w.visible ? meta.description : 'Gizli',
                            style: AppText.caption(p),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      label: w.visible
                          ? '${meta.title} bileşenini gizle'
                          : '${meta.title} bileşenini göster',
                      button: true,
                      child: Pressable(
                        onTap: () async {
                          final repo = await ref.read(repoProvider.future);
                          await repo.setWidgetVisible(w.id, !w.visible);
                          ref.refreshAll();
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            w.visible
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                            color: w.visible ? p.accent : p.textDim,
                          ),
                        ),
                      ),
                    ),
                    Semantics(
                      label: '${meta.title} sırasını değiştir',
                      child: ReorderableDragStartListener(
                        index: index,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            Icons.drag_handle_rounded,
                            size: 22,
                            color: p.textDim,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (w.visible) ...[
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final s in meta.sizes)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Pressable(
                              onTap: () async {
                                final repo = await ref.read(
                                  repoProvider.future,
                                );
                                await repo.setWidgetSize(w.id, s);
                                ref.refreshAll();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: w.size == s ? p.accent : p.accentSoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  kSizeLabels[s]!,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: w.size == s ? p.onAccent : p.accent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
