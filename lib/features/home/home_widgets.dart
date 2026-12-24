import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../data/db.dart';
import '../../data/models.dart';
import '../../data/repo.dart';
import '../../design/components.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/format.dart';
import '../../domain/insights.dart';
import '../shared/quick_add.dart';

String kindLabel(String kind) => switch (kind) {
  'work' => 'İş',
  'person' => 'Kişi',
  'health' => 'Sağlık',
  'finance' => 'Finans',
  'project' => 'Proje',
  'education' => 'Eğitim',
  _ => 'Diğer',
};

String priorityLabel(int p) => switch (p) {
  2 => 'Yüksek',
  1 => 'Orta',
  _ => 'Düşük',
};

String ago(DateTime d, DateTime now) {
  final diff = now.difference(d);
  if (diff.inMinutes < 1) return 'az önce';
  if (diff.inMinutes < 60) return '${diff.inMinutes} dk önce';
  if (diff.inHours < 24) return '${diff.inHours} sa önce';
  if (diff.inDays == 1) return 'Dün';
  if (diff.inDays < 7) return '${diff.inDays} gün önce';
  return Fmt.shortDate(d);
}

Future<void> toggleTaskById(WidgetRef ref, String id, bool done) async {
  tapHaptic();
  final repo = await ref.read(repoProvider.future);
  await repo.toggleTask(id, done);
  ref.refreshAll();
}

Future<void> toggleHabitById(WidgetRef ref, String id, DateTime day) async {
  tapHaptic();
  final repo = await ref.read(repoProvider.future);
  await repo.toggleHabit(id, day);
  ref.refreshAll();
}

/// Kayıtlı widget kimliğine göre uygun bileşeni üretir.
Widget buildDashboardWidget({
  required BuildContext context,
  required WidgetRef ref,
  required HomeData home,
  required InsightsEngine engine,
  required DashboardWidget w,
}) {
  final variant = w.variant;
  return switch (w.widgetId) {
    'overview' => _OverviewWidget(home: home, engine: engine, size: w.size),
    'my_day' => _MyDayWidget(home: home, engine: engine, size: w.size),
    'priority_tasks' => _PriorityTasksWidget(
      home: home,
      engine: engine,
      size: w.size,
    ),
    'life_glance' => _LifeGlanceWidget(
      home: home,
      engine: engine,
      variant: variant,
    ),
    'habits' => _HabitsWidget(
      home: home,
      engine: engine,
      size: w.size,
      variant: variant,
    ),
    'projects' => _ProjectsWidget(home: home, engine: engine),
    'upcoming' => _UpcomingWidget(home: home, engine: engine),
    'briefing' => _BriefingWidget(home: home, engine: engine),
    'recent_notes' => _RecentNotesWidget(home: home),
    _ => const SizedBox.shrink(),
  };
}

// ───────────────────────── Günün özeti ─────────────────────────

class _OverviewWidget extends StatelessWidget {
  const _OverviewWidget({
    required this.home,
    required this.engine,
    required this.size,
  });

  final HomeData home;
  final InsightsEngine engine;
  final String size;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final o = engine.overview();
    final statusColor = switch (o.status) {
      DayStatus.ahead => p.success,
      DayStatus.onTrack => p.accent,
      DayStatus.behind => p.danger,
      DayStatus.empty => p.textDim,
    };
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionRow(
            'Günün özeti',
            trailing: Pill(
              o.statusLabel,
              bg: statusColor.withValues(alpha: 0.14),
              fg: statusColor,
            ),
          ),
          const SizedBox(height: 18),
          // İlk etiket ("Tamamlanan") diğerlerinden uzun; dar ekranda sığması
          // için sütunlar içeriğe göre ağırlıklandırılır.
          Row(
            children: [
              Expanded(
                flex: 5,
                child: _MiniStat(
                  label: 'Tamamlanan',
                  value: '${o.completed}',
                  color: p.success,
                ),
              ),
              Expanded(
                flex: 3,
                child: _MiniStat(
                  label: 'Kalan',
                  value: '${o.remaining}',
                  color: p.text,
                ),
              ),
              Expanded(
                flex: 3,
                child: _MiniStat(
                  label: 'Etkinlik',
                  value: '${o.events}',
                  color: p.text,
                ),
              ),
              Expanded(
                flex: 4,
                child: _MiniStat(
                  label: 'Günlük',
                  value: Fmt.percent(o.progress),
                  color: p.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ProgressLine(value: o.progress),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Text(
            label,
            style: AppText.caption(p),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 4),
        Text(value, style: AppText.value(p, color: color, size: 23)),
      ],
    );
  }
}

// ───────────────────────── Günüm ─────────────────────────

class _MyDayWidget extends StatelessWidget {
  const _MyDayWidget({
    required this.home,
    required this.engine,
    required this.size,
  });

  final HomeData home;
  final InsightsEngine engine;
  final String size;

  @override
  Widget build(BuildContext context) {
    final events = engine.todayEvents();
    final shown = events
        .take(
          size == 'large'
              ? 8
              : size == 'tall'
              ? 6
              : 4,
        )
        .toList();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionRow(
            'Günüm',
            subtitle: events.isEmpty
                ? null
                : '${events.length} etkinlik · bugün',
            trailing: Pill('Takvime git', onTap: () => context.go('/plan')),
          ),
          const SizedBox(height: 10),
          if (shown.isEmpty)
            const EmptyHint(
              'Bugün için etkinlik yok. Takvimden ekleyebilirsin.',
            )
          else
            for (var i = 0; i < shown.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  top: i == 0 ? 0 : 8,
                  bottom: i == shown.length - 1 ? 0 : 2,
                ),
                child: _EventRow(event: shown[i]),
              ),
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});

  final EventItem event;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final label = event.kind == 'other'
        ? Fmt.duration(event.duration)
        : kindLabel(event.kind);
    return Pressable(
      scale: 0.99,
      onTap: () => showEventForm(context, existing: event),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            child: Text(Fmt.time(event.startAt), style: AppText.time(p)),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              event.title,
              style: AppText.cardTitle(p),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Pill(label),
        ],
      ),
    );
  }
}

// ───────────────────────── Öncelikli görevler ─────────────────────────

class _PriorityTasksWidget extends ConsumerWidget {
  const _PriorityTasksWidget({
    required this.home,
    required this.engine,
    required this.size,
  });

  final HomeData home;
  final InsightsEngine engine;
  final String size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final o = engine.overview();
    final total = o.completed + o.remaining;
    final tasks = engine.priorityTasks(
      limit: size == 'large'
          ? 10
          : size == 'tall'
          ? 8
          : 6,
    );
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionRow(
            'Öncelikli görevler',
            trailing: Pill(total == 0 ? 'Sakin gün' : '${o.completed}/$total'),
          ),
          const SizedBox(height: 8),
          if (tasks.isEmpty)
            const EmptyHint(
              'Açık görev yok. Hızlı ekle ile yeni bir tane oluştur.',
            )
          else
            for (final t in tasks)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Pressable(
                  scale: 0.99,
                  onTap: () => toggleTaskById(ref, t.id, !t.done),
                  onLongPress: () => showTaskForm(context, existing: t),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CheckSquare(done: t.done, size: 23, radius: 8),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: AppText.cardTitle(p).copyWith(
                                color: t.done ? p.textDim : p.text,
                                decoration: t.done
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: p.textDim,
                              ),
                              child: Text(
                                t.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                '${priorityLabel(t.priority)} öncelik',
                                if (t.projectName != null) t.projectName!,
                                if (t.estimateMin != null)
                                  '${t.estimateMin} dk',
                              ].join(' · '),
                              style: AppText.caption(p),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (t.dueAt != null)
                        Text(
                          t.done
                              ? 'Tamam'
                              : Fmt.relativeDay(t.dueAt!, home.now),
                          style: AppText.caption(p).copyWith(
                            color: !t.done && t.dueAt!.isBefore(home.now)
                                ? p.danger
                                : p.textDim,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 6),
          Pressable(
            onTap: () => showTaskForm(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.add_rounded, size: 18, color: p.accent),
                  const SizedBox(width: 6),
                  Text(
                    'Görev ekle',
                    style: AppText.label(p)
                        .copyWith(color: p.accent, fontWeight: FontWeight.w600),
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

// ───────────────────────── Yaşam özeti ─────────────────────────

class _LifeGlanceWidget extends StatelessWidget {
  const _LifeGlanceWidget({
    required this.home,
    required this.engine,
    required this.variant,
  });

  final HomeData home;
  final InsightsEngine engine;
  final String variant;

  @override
  Widget build(BuildContext context) {
    final doneHabits = home.habits.where((h) => h.doneToday).length;
    final tiles = <_GlanceData>[
      _GlanceData(
        label: 'Birikim',
        value: Fmt.money(home.finance.savingsMinor),
        sub: 'bu ay',
        icon: Icons.savings_outlined,
        route: '/finance',
      ),
      _GlanceData(
        label: 'Hedefler',
        value: Fmt.percent(engine.goalsAverage()),
        sub: 'ortalama ilerleme',
        icon: Icons.flag_outlined,
        route: '/insights',
      ),
      _GlanceData(
        label: 'Projeler',
        value: '${home.projects.length}',
        sub: 'aktif proje',
        icon: Icons.folder_copy_outlined,
        route: '/projects',
      ),
      _GlanceData(
        label: 'Alışkanlıklar',
        value: '$doneHabits/${home.habits.length}',
        sub: 'bugün',
        icon: Icons.autorenew_rounded,
        route: '/insights',
      ),
    ];

    if (variant == 'compact') {
      return GlassCard(
        child: Column(children: [for (final t in tiles) _GlanceRow(data: t)]),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _GlanceTile(data: tiles[0])),
            const SizedBox(width: 10),
            Expanded(child: _GlanceTile(data: tiles[1])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _GlanceTile(data: tiles[2])),
            const SizedBox(width: 10),
            Expanded(child: _GlanceTile(data: tiles[3])),
          ],
        ),
      ],
    );
  }
}

class _GlanceData {
  const _GlanceData({
    required this.label,
    required this.value,
    required this.sub,
    required this.icon,
    required this.route,
  });
  final String label;
  final String value;
  final String sub;
  final IconData icon;
  final String route;
}

class _GlanceTile extends StatelessWidget {
  const _GlanceTile({required this.data});
  final _GlanceData data;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return GlassCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      onTap: () => context.go(data.route),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(data.icon, size: 16, color: p.accent),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  data.label,
                  style: AppText.caption(p),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(data.value, style: AppText.value(p, size: 23)),
          ),
          const SizedBox(height: 2),
          Text(
            data.sub,
            style: AppText.caption(p),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _GlanceRow extends StatelessWidget {
  const _GlanceRow({required this.data});
  final _GlanceData data;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: () => context.go(data.route),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: p.accentSoft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(data.icon, size: 17, color: p.accent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(data.label, style: AppText.caption(p))],
              ),
            ),
            Text(data.value, style: AppText.value(p, size: 18, color: p.text)),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Alışkanlıklar ─────────────────────────

class _HabitsWidget extends ConsumerWidget {
  const _HabitsWidget({
    required this.home,
    required this.engine,
    required this.size,
    required this.variant,
  });

  final HomeData home;
  final InsightsEngine engine;
  final String size;
  final String variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final habits = home.habits;
    final doneCount = habits.where((h) => h.doneToday).length;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionRow(
            'Alışkanlıklar',
            subtitle: habits.isEmpty ? null : 'Haftalık hedefe göre devamlılık',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Pill('$doneCount/${habits.length}'),
                const SizedBox(width: 6),
                Pill(
                  'Düzenle',
                  onTap: () => showGlassSheet<void>(
                    context: context,
                    title: 'Alışkanlıklar',
                    subtitle: 'Düzenlemek için bir alışkanlığa dokun.',
                    builder: (_) => const _HabitManagerSheet(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (habits.isEmpty)
            const EmptyHint('Henüz alışkanlık yok. “Düzenle” ile başla.')
          else
            for (final h in habits)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Pressable(
                  scale: 0.99,
                  onTap: () => toggleHabitById(ref, h.id, home.now),
                  onLongPress: () => showHabitForm(context, existing: h),
                  child: Row(
                    children: [
                      CheckSquare(done: h.doneToday, size: 23, radius: 8),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          h.name,
                          style: AppText.cardTitle(p)
                              .copyWith(color: h.doneToday ? p.text : p.text),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (h.streak > 1) ...[
                        const SizedBox(width: 6),
                        Text(
                          '${h.streak} gün',
                          style: AppText.caption(p).copyWith(fontSize: 12),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final on in h.last7)
                            Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.only(left: 2.5),
                              decoration: BoxDecoration(
                                color: on ? p.accent : p.track,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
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

// ───────────────────────── Projeler ─────────────────────────

class _ProjectsWidget extends StatelessWidget {
  const _ProjectsWidget({required this.home, required this.engine});

  final HomeData home;
  final InsightsEngine engine;

  @override
  Widget build(BuildContext context) {
    final projects = engine.topProjects(limit: 3);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionRow(
            'Projeler',
            trailing: Pill('Tümü', onTap: () => context.go('/projects')),
          ),
          const SizedBox(height: 12),
          if (projects.isEmpty)
            const EmptyHint('Aktif proje yok.')
          else
            for (var i = 0; i < projects.length; i++) ...[
              if (i > 0) const SizedBox(height: 14),
              _ProjectLine(project: projects[i], now: home.now),
            ],
        ],
      ),
    );
  }
}

class _ProjectLine extends StatelessWidget {
  const _ProjectLine({required this.project, required this.now});

  final ProjectItem project;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                project.name,
                style: AppText.cardTitle(p),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              Fmt.percent(project.progress / 100),
              style: AppText.value(p, size: 17),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ProgressLine(value: project.progress / 100, height: 6),
        const SizedBox(height: 7),
        Row(
          children: [
            Icon(Icons.flag_outlined, size: 14, color: p.textDim),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                project.nextMilestone == null
                    ? 'Sonraki adım tanımlı değil'
                    : '${project.nextMilestone} · ${Fmt.daysFromNow(project.nextMilestoneAt!, now)}',
                style: AppText.caption(p),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (project.dueAt != null) ...[
              const SizedBox(width: 8),
              Text(
                'Teslim ${Fmt.shortDate(project.dueAt!)}',
                style: AppText.caption(p),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

// ───────────────────────── Yaklaşanlar ─────────────────────────

class _UpcomingWidget extends StatelessWidget {
  const _UpcomingWidget({required this.home, required this.engine});

  final HomeData home;
  final InsightsEngine engine;

  @override
  Widget build(BuildContext context) {
    final items = home.upcoming.take(5).toList();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionRow('Yaklaşanlar'),
          const SizedBox(height: 10),
          if (items.isEmpty)
            const EmptyHint('Yaklaşan bir ödeme, doğum günü veya teslim yok.')
          else
            for (final u in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: _UpcomingRow(item: u, now: home.now),
              ),
        ],
      ),
    );
  }
}

class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({required this.item, required this.now});

  final UpcomingItem item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final isPayment = item.kind == 'payment';
    return Pressable(
      onTap: () => context.go(isPayment ? '/finance' : '/plan'),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 46,
            decoration: BoxDecoration(
              color: p.accentSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${item.at.day}',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: p.accent,
                    height: 1.1,
                  ),
                ),
                Text(
                  Fmt.monthShort(item.at),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: p.accent,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: AppText.cardTitle(p),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(_kindText(item.kind), style: AppText.caption(p)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isPayment && item.amountMinor != null)
            Pill(Fmt.money(item.amountMinor!))
          else
            Text(Fmt.daysFromNow(item.at, now), style: AppText.caption(p)),
        ],
      ),
    );
  }

  String _kindText(String kind) => switch (kind) {
    'payment' => 'Ödeme',
    'birthday' => 'Doğum günü',
    'event' => 'Etkinlik',
    'milestone' => 'Kilometre taşı',
    'deadline' => 'Son tarih',
    _ => 'Diğer',
  };
}

// ───────────────────────── Günlük brifing ─────────────────────────

class _BriefingWidget extends StatelessWidget {
  const _BriefingWidget({required this.home, required this.engine});

  final HomeData home;
  final InsightsEngine engine;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final b = engine.briefing();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 17,
                  color: p.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Günlük brifing', style: AppText.section(p)),
                    Text(
                      'Verinden üretildi · ${Fmt.time(b.generatedAt)}',
                      style: AppText.caption(p),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final line in b.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: p.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      line,
                      style: AppText.body(p)
                          .copyWith(fontSize: 14.5, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Pressable(
                  onTap: () => context.go('/insights'),
                  child: Container(
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'Analizi aç',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: p.onAccent,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Pressable(
                  onTap: () => context.go('/plan'),
                  child: Container(
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'Günümü planla',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: p.accent,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Son notlar ─────────────────────────

class _RecentNotesWidget extends StatelessWidget {
  const _RecentNotesWidget({required this.home});

  final HomeData home;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final notes = home.notes.take(4).toList();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionRow(
            'Son notlar',
            trailing: Pill('Tümü', onTap: () => context.go('/workspace')),
          ),
          const SizedBox(height: 10),
          if (notes.isEmpty)
            const EmptyHint('Henüz not yok.')
          else
            for (final n in notes)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Pressable(
                  scale: 0.99,
                  onTap: () => showNoteForm(context, existing: n),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: p.accentSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            n.pinned
                                ? Icons.push_pin_rounded
                                : Icons.sticky_note_2_outlined,
                            size: 17,
                            color: p.accent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                n.title,
                                style: AppText.cardTitle(p),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 1),
                              Text(
                                '${n.folder.isEmpty ? 'Notlar' : n.folder} · ${ago(n.updatedAt, home.now)}',
                                style: AppText.caption(p),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: p.textDim,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

// ───────────────────────── Alışkanlık yöneticisi ─────────────────────────

class _HabitManagerSheet extends ConsumerWidget {
  const _HabitManagerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final home = ref.watch(homeDataProvider).value;
    final habits = home?.habits ?? const <HabitItem>[];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (habits.isEmpty)
            const EmptyHint(
              'Henüz alışkanlık yok. Aşağıdan yeni bir tane ekleyebilirsin.',
              icon: Icons.autorenew_rounded,
            )
          else
            for (final h in habits)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassCard(
                  radius: 18,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  onTap: () => showHabitForm(context, existing: h),
                  child: Row(
                    children: [
                      CheckSquare(done: h.doneToday, size: 22, radius: 7),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              h.name,
                              style: AppText.cardTitle(p),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Haftada ${h.targetPerWeek} gün${h.streak > 1 ? ' · ${h.streak} günlük seri' : ''}',
                              style: AppText.caption(p),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.edit_outlined, size: 18, color: p.textDim),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 8),
          Pressable(
            onTap: () => showHabitForm(context),
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.accent,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Yeni alışkanlık',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
