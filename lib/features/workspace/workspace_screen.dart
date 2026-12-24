import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../data/models.dart';
import '../../data/repo.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/format.dart';
import '../shared/quick_add.dart';

class WorkspaceScreen extends ConsumerStatefulWidget {
  const WorkspaceScreen({super.key});

  @override
  ConsumerState<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends ConsumerState<WorkspaceScreen> {
  final _ctrl = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final home = ref.watch(homeDataProvider).value;
    if (home == null) {
      return Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: p.accent),
        ),
      );
    }
    final c = home.counts;
    final query = _q.trim().toLowerCase();

    final left = <_Mod>[
      _Mod(
        'Planlama',
        '${c['tasks'] ?? 0} açık görev',
        Icons.calendar_month_rounded,
        158,
        () => context.go('/plan'),
      ),
      _Mod(
        'Sağlık',
        'Yakında · Faz 3',
        Icons.favorite_rounded,
        116,
        () => _soon(context, 'Sağlık'),
        available: false,
      ),
      _Mod(
        'Notlar',
        '${c['notes'] ?? 0} not',
        Icons.sticky_note_2_rounded,
        124,
        () => _showNotes(context),
      ),
      _Mod(
        'Raporlar',
        'Haftalık · aylık',
        Icons.query_stats_rounded,
        116,
        () => context.go('/insights'),
      ),
    ];
    final right = <_Mod>[
      _Mod(
        'Finans',
        '${c['accounts'] ?? 0} hesap',
        Icons.savings_rounded,
        124,
        () => context.go('/finance'),
      ),
      _Mod(
        'Kişiler',
        '${c['contacts'] ?? 0} kişi · Faz 2',
        Icons.people_alt_rounded,
        158,
        () => _soon(context, 'Kişiler'),
        available: false,
      ),
      _Mod(
        'Projeler',
        '${c['projects'] ?? 0} aktif',
        Icons.folder_copy_rounded,
        116,
        () => context.go('/projects'),
      ),
      _Mod(
        'Eğitim',
        'Yakında · Faz 3',
        Icons.school_rounded,
        124,
        () => _soon(context, 'Eğitim'),
        available: false,
      ),
      _Mod(
        'Hedefler',
        '${c['goals'] ?? 0} hedef',
        Icons.flag_rounded,
        122,
        () => _showGoals(context),
      ),
    ];

    final filteredLeft = query.isEmpty
        ? left
        : left.where((m) => m.title.toLowerCase().contains(query)).toList();
    final filteredRight = query.isEmpty
        ? right
        : right.where((m) => m.title.toLowerCase().contains(query)).toList();
    final hits = query.isEmpty ? const <_Hit>[] : _search(home, query);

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
            Row(
              children: [
                Expanded(child: Text('Modüller', style: AppText.pageTitle(p))),
                if (home.isDemo) Pill('Demo'),
              ],
            ),
            const SizedBox(height: 14),
            GlassField(
              controller: _ctrl,
              hint: 'Ara: görev, kişi, not, hesap…',
              prefixIcon: Icons.search_rounded,
              onChanged: (v) => setState(() => _q = v),
              suffix: _q.isEmpty
                  ? null
                  : Pressable(
                      onTap: () {
                        _ctrl.clear();
                        setState(() => _q = '');
                      },
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: p.textDim,
                      ),
                    ),
            ),
            const SizedBox(height: 16),
            if (hits.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'KAYITLAR',
                  style: AppText.caption(
                    p,
                  ).copyWith(letterSpacing: 0.6, fontWeight: FontWeight.w700),
                ),
              ),
              GlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    for (final h in hits.take(8))
                      Pressable(
                        onTap: () => context.go(h.route),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Row(
                            children: [
                              Icon(h.icon, size: 18, color: p.accent),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      h.title,
                                      style: AppText.cardTitle(p),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      h.subtitle,
                                      style: AppText.caption(p),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.north_east_rounded,
                                size: 15,
                                color: p.textDim,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (hits.isEmpty && filteredLeft.isEmpty && filteredRight.isEmpty)
              GlassCard(
                child: EmptyHint(
                  '“${_q.trim()}” için modül veya kayıt bulunamadı.',
                  icon: Icons.search_off_rounded,
                ),
              )
            else
              // Maketteki gibi satırlar hizalı iki sütun: aynı satırdaki iki
              // kart en uzun olanın yüksekliğini paylaşır.
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (
                    var i = 0;
                    i <
                        (filteredLeft.length > filteredRight.length
                            ? filteredLeft.length
                            : filteredRight.length);
                    i++
                  ) ...[
                    if (i > 0) const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: i < filteredLeft.length
                              ? _ModuleSlot(
                                  child: _ModuleCard(
                                    m: filteredLeft[i],
                                    height: _rowHeight(
                                      filteredLeft,
                                      filteredRight,
                                      i,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: i < filteredRight.length
                              ? _ModuleSlot(
                                  child: _ModuleCard(
                                    m: filteredRight[i],
                                    height: _rowHeight(
                                      filteredLeft,
                                      filteredRight,
                                      i,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// Aynı satırdaki iki modül kartı için ortak yükseklik.
  double _rowHeight(List<_Mod> l, List<_Mod> r, int i) {
    final a = i < l.length ? l[i].height : 0.0;
    final b = i < r.length ? r[i].height : 0.0;
    return a > b ? a : b;
  }

  List<_Hit> _search(HomeData home, String q) {
    bool hit(String? s) => s != null && s.toLowerCase().contains(q);
    final hits = <_Hit>[];
    for (final t in home.tasks) {
      if (hit(t.title)) {
        hits.add(
          _Hit(
            t.title,
            'Görev${t.done ? ' · tamamlandı' : ''}',
            Icons.task_alt_rounded,
            '/plan',
          ),
        );
      }
    }
    for (final n in home.notes) {
      if (hit(n.title) || hit(n.folder)) {
        hits.add(
          _Hit(
            n.title,
            'Not · ${n.folder}',
            Icons.sticky_note_2_outlined,
            '/workspace',
          ),
        );
      }
    }
    for (final e in home.events) {
      if (hit(e.title)) {
        hits.add(
          _Hit(
            e.title,
            'Etkinlik · ${Fmt.shortDate(e.startAt)}',
            Icons.event_outlined,
            '/plan',
          ),
        );
      }
    }
    for (final pr in home.projects) {
      if (hit(pr.name)) {
        hits.add(
          _Hit(pr.name, 'Proje', Icons.folder_copy_outlined, '/projects'),
        );
      }
    }
    for (final g in home.goals) {
      if (hit(g.title)) {
        hits.add(
          _Hit(
            g.title,
            'Hedef · ${Fmt.percent(g.progress / 100)}',
            Icons.flag_outlined,
            '/insights',
          ),
        );
      }
    }
    for (final a in home.finance.accounts) {
      if (hit(a.name)) {
        hits.add(
          _Hit(
            a.name,
            'Hesap · ${Fmt.money(a.balanceMinor)}',
            Icons.account_balance_wallet_outlined,
            '/finance',
          ),
        );
      }
    }
    for (final h in home.habits) {
      if (hit(h.name)) {
        hits.add(
          _Hit(h.name, 'Alışkanlık', Icons.autorenew_rounded, '/insights'),
        );
      }
    }
    return hits;
  }

  void _soon(BuildContext context, String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name modülü sonraki fazlarda geliyor.')),
    );
  }
}

class _Mod {
  const _Mod(
    this.title,
    this.subtitle,
    this.icon,
    this.height,
    this.onTap, {
    this.available = true,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final double height;
  final VoidCallback onTap;
  final bool available;
}

class _Hit {
  const _Hit(this.title, this.subtitle, this.icon, this.route);
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
}

/// Modül kartını kolonun soluna yaslar ve maketlerdeki gibi sabit genişlikte
/// tutar (dar ekranda kolon genişliğine küçülür).
class _ModuleSlot extends StatelessWidget {
  const _ModuleSlot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 164),
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.m, this.height});

  final _Mod m;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SizedBox(
      height: height ?? m.height,
      child: Opacity(
        opacity: m.available ? 1 : 0.62,
        child: GlassCard(
          radius: 24,
          padding: const EdgeInsets.all(16),
          onTap: m.onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(m.icon, size: 19, color: p.accent),
              ),
              const Spacer(),
              Text(
                m.title,
                style: AppText.section(p)
                    .copyWith(fontSize: 17.5, letterSpacing: -0.4),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                m.subtitle,
                style: AppText.caption(p),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showNotes(BuildContext context) {
  showGlassSheet<void>(
    context: context,
    title: 'Notlar',
    subtitle: 'Düzenlemek veya silmek için bir nota dokun.',
    builder: (_) => const _NotesSheet(),
  );
}

class _NotesSheet extends ConsumerWidget {
  const _NotesSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final home = ref.watch(homeDataProvider).value;
    final notes = home?.notes ?? const <NoteItem>[];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  notes.isEmpty
                      ? 'Henüz not yok'
                      : '${notes.length} not · sabitlenenler üstte',
                  style: AppText.caption(p),
                ),
              ),
              Pill(
                'Yeni not',
                icon: Icons.add_rounded,
                onTap: () => showNoteForm(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (notes.isEmpty)
            const EmptyHint(
              'Henüz not yok. “Yeni not” ile ilk notunu oluştur.',
              icon: Icons.sticky_note_2_outlined,
            )
          else
            for (final n in notes)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  radius: 20,
                  padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                  onTap: () => showNoteForm(context, existing: n),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: p.accentSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          n.pinned
                              ? Icons.push_pin_rounded
                              : Icons.sticky_note_2_outlined,
                          size: 18,
                          color: p.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              n.title,
                              style: AppText.cardTitle(p),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${n.folder.isEmpty ? 'Notlar' : n.folder} · ${Fmt.shortDate(n.updatedAt)}',
                              style: AppText.caption(p),
                            ),
                            if (n.body.trim().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                n.body.trim().replaceAll('\n', ' '),
                                style: AppText.caption(p)
                                    .copyWith(color: p.textDim),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: p.textDim,
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

void _showGoals(BuildContext context) {
  showGlassSheet<void>(
    context: context,
    title: 'Hedefler',
    subtitle: 'İlerlemeyi güncellemek için bir hedefe dokun.',
    builder: (_) => const _GoalsSheet(),
  );
}

String _horizonLabel(String horizon) => switch (horizon) {
  'daily' => 'Günlük',
  'weekly' => 'Haftalık',
  'monthly' => 'Bu ay',
  'three_year' => '3 yıllık',
  'five_year' => '5 yıllık',
  _ => 'Bu yıl',
};

String _categoryLabel(String category) => switch (category) {
  'career' => 'Kariyer',
  'learning' => 'Öğrenme',
  'finance' => 'Finans',
  'health' => 'Sağlık',
  'relations' => 'İlişkiler',
  _ => 'Kişisel',
};

class _GoalsSheet extends ConsumerWidget {
  const _GoalsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final home = ref.watch(homeDataProvider).value;
    final goals = home?.goals ?? const <GoalItem>[];
    final avg = goals.isEmpty
        ? 0.0
        : goals.fold<int>(0, (s, g) => s + g.progress) / goals.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goals.isEmpty
                      ? 'Henüz hedef yok'
                      : '${goals.length} hedef · ortalama ${Fmt.percent(avg / 100)}',
                  style: AppText.caption(p),
                ),
              ),
              Pill(
                'Yeni hedef',
                icon: Icons.add_rounded,
                onTap: () => showGoalForm(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (goals.isEmpty)
            const EmptyHint(
              'Henüz hedef yok. “Yeni hedef” ile uzun vadeli bir hedef belirle.',
              icon: Icons.flag_outlined,
            )
          else
            for (final g in goals)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  radius: 20,
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                  onTap: () => showGoalForm(context, existing: g),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(g.title, style: AppText.cardTitle(p)),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            Fmt.percent(g.progress / 100),
                            style: AppText.value(p, size: 16, color: p.accent),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: p.textDim,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ProgressLine(value: g.progress / 100, height: 6),
                      const SizedBox(height: 8),
                      Text(
                        [
                          _horizonLabel(g.horizon),
                          _categoryLabel(g.category),
                          if (g.targetDate != null)
                            'Hedef ${Fmt.shortDate(g.targetDate!)}',
                        ].join(' · '),
                        style: AppText.caption(p),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
