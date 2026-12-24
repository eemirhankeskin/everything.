import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../data/models.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/format.dart';
import '../home/home_widgets.dart';
import '../shared/actions.dart';
import '../shared/quick_add.dart';

enum PlanView { gun, hafta, ay, yil }

class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  PlanView _view = PlanView.gun;
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final async = ref.watch(homeDataProvider);
    final home = async.value;
    if (home == null) {
      return Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: p.accent),
        ),
      );
    }

    final today = Fmt.dateOnly(home.now);
    final selected = _selected ?? today;
    final eventsByDay = <String, List<EventItem>>{};
    for (final e in home.events) {
      eventsByDay.putIfAbsent(Fmt.dayKey(e.startAt), () => []).add(e);
    }
    final tasksByDay = <String, List<TaskItem>>{};
    for (final t in home.tasks) {
      if (t.dueAt == null) continue;
      tasksByDay.putIfAbsent(Fmt.dayKey(t.dueAt!), () => []).add(t);
    }

    final carried = home.tasks
        .where((t) => !t.done && t.dueAt != null && t.dueAt!.isBefore(today))
        .toList();

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              150 + MediaQuery.of(context).padding.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Planlama', style: AppText.pageTitle(p)),
                    ),
                    Pill(Fmt.monthYear(selected)),
                  ],
                ),
                const SizedBox(height: 16),
                _Segmented(
                  options: const ['Gün', 'Hafta', 'Ay', 'Yıl'],
                  index: _view.index,
                  onSelect: (i) => setState(() => _view = PlanView.values[i]),
                ),
                const SizedBox(height: 14),
                if (_view == PlanView.gun || _view == PlanView.hafta) ...[
                  _WeekStrip(
                    selected: selected,
                    today: today,
                    onSelect: (d) => setState(() => _selected = d),
                  ),
                  const SizedBox(height: 14),
                ],
                switch (_view) {
                  PlanView.gun => _DayAgenda(
                    day: selected,
                    events: eventsByDay[Fmt.dayKey(selected)] ?? const [],
                    tasks: tasksByDay[Fmt.dayKey(selected)] ?? const [],
                    now: home.now,
                  ),
                  PlanView.hafta => _WeekAgenda(
                    weekStart: Fmt.startOfWeek(selected),
                    eventsByDay: eventsByDay,
                    tasksByDay: tasksByDay,
                    now: home.now,
                    onPickDay: (d) {
                      setState(() {
                        _selected = d;
                        _view = PlanView.gun;
                      });
                    },
                  ),
                  PlanView.ay => _MonthView(
                    month: DateTime(selected.year, selected.month),
                    selected: selected,
                    today: today,
                    eventsByDay: eventsByDay,
                    onSelect: (d) => setState(() => _selected = d),
                    events: eventsByDay[Fmt.dayKey(selected)] ?? const [],
                    tasks:
                        tasksByDay[Fmt.dayKey(selected)] ?? const <TaskItem>[],
                    now: home.now,
                  ),
                  PlanView.yil => _YearView(
                    year: selected.year,
                    eventsByDay: eventsByDay,
                    onPickMonth: (m) => setState(() {
                      _selected = DateTime(selected.year, m, 1);
                      _view = PlanView.ay;
                    }),
                  ),
                },
                if (carried.isNotEmpty && _view == PlanView.gun) ...[
                  const SizedBox(height: 12),
                  _CarriedCard(
                    count: carried.length,
                    onCarry: () => runRepoAction(
                      context,
                      (repo) => repo.carryOverToToday(home.now),
                      toast: 'Taşınan görevler bugüne alındı',
                      undoLabel: 'Görevler bugüne alındı',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Positioned(
          right: 20,
          bottom: 96 + MediaQuery.of(context).padding.bottom,
          child: Semantics(
            label: 'Hızlı ekle',
            button: true,
            child: Pressable(
              onTap: () => showQuickAdd(context, ref),
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: p.accent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: p.accent.withValues(alpha: 0.38),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ExcludeSemantics(
                  child: Icon(Icons.add_rounded, color: p.onAccent, size: 30),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── Segment ─────────────────────────

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.options,
    required this.index,
    required this.onSelect,
  });

  final List<String> options;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.cardBorder),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: -8,
          ),
        ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == index ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow:
                        i == index &&
                            Theme.of(context).brightness == Brightness.light
                        ? [
                            BoxShadow(
                              color: const Color(0x1F0B6CE1),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    options[i],
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13.5,
                      fontWeight: i == index
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: i == index ? p.accent : p.textDim,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────── Hafta şeridi ─────────────────────────

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.selected,
    required this.today,
    required this.onSelect,
  });

  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final start = Fmt.startOfWeek(selected);
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Builder(
                builder: (context) {
                  final d = DateTime(start.year, start.month, start.day + i);
                  final isSel = Fmt.isSameDay(d, selected);
                  final isToday = Fmt.isSameDay(d, today);
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(d),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 42,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSel ? p.accent : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadius.day),
                        ),
                        child: Column(
                          children: [
                            Text(
                              Fmt.weekdayLetter(d),
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: isSel
                                    ? p.onAccent.withValues(alpha: 0.85)
                                    : p.textDim,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${d.day}',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: isSel
                                    ? p.onAccent
                                    : (isToday ? p.accent : p.text),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────── Gün görünümü ─────────────────────────

class _DayAgenda extends ConsumerWidget {
  const _DayAgenda({
    required this.day,
    required this.events,
    required this.tasks,
    required this.now,
  });

  final DateTime day;
  final List<EventItem> events;
  final List<TaskItem> tasks;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionRow(
                Fmt.isSameDay(day, now) ? 'Bugün' : Fmt.longDate(day),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Pill('${events.length} etkinlik'),
                    const SizedBox(width: 6),
                    Pill(
                      'Ekle',
                      icon: Icons.add_rounded,
                      onTap: () => showEventForm(context, initialDate: day),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (events.isEmpty)
                const EmptyHint('Bu gün için etkinlik yok.')
              else
                for (final e in events)
                  Pressable(
                    scale: 0.99,
                    onTap: () => showEventForm(context, existing: e),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 46,
                            child: Text(
                              Fmt.time(e.startAt),
                              style: AppText.time(p),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.title,
                                  style: AppText.cardTitle(p),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${Fmt.time(e.startAt)}–${Fmt.time(e.endAt)}${(e.location ?? '').trim().isEmpty ? '' : ' · ${e.location}'}',
                                  style: AppText.caption(p),
                                ),
                              ],
                            ),
                          ),
                          Pill(
                            e.kind == 'other'
                                ? Fmt.duration(e.duration)
                                : kindLabel(e.kind),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
        if (tasks.isNotEmpty) ...[
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionRow(
                  'Bu günün görevleri',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Pill(
                        '${tasks.where((t) => t.done).length}/${tasks.length}',
                      ),
                      const SizedBox(width: 6),
                      Pill(
                        'Ekle',
                        icon: Icons.add_rounded,
                        onTap: () => showTaskForm(context, initialDate: day),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                for (final t in tasks)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Pressable(
                          onTap: () => toggleTaskById(ref, t.id, !t.done),
                          child: CheckSquare(done: t.done, size: 22, radius: 7),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Pressable(
                            scale: 0.99,
                            onTap: () => showTaskForm(context, existing: t),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    t.title,
                                    style: AppText.cardTitle(p).copyWith(
                                      color: t.done ? p.textDim : p.text,
                                      decoration: t.done
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (t.estimateMin != null)
                                  Pill('${t.estimateMin} dk'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Bu güne henüz görev eklenmedi.',
                    style: AppText.caption(p),
                  ),
                ),
                Pill(
                  'Görev ekle',
                  icon: Icons.add_rounded,
                  onTap: () => showTaskForm(context, initialDate: day),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ───────────────────────── Hafta görünümü ─────────────────────────

class _WeekAgenda extends StatelessWidget {
  const _WeekAgenda({
    required this.weekStart,
    required this.eventsByDay,
    required this.tasksByDay,
    required this.now,
    required this.onPickDay,
  });

  final DateTime weekStart;
  final Map<String, List<EventItem>> eventsByDay;
  final Map<String, List<TaskItem>> tasksByDay;
  final DateTime now;
  final ValueChanged<DateTime> onPickDay;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      children: [
        for (var i = 0; i < 7; i++)
          Builder(
            builder: (context) {
              final d = DateTime(
                weekStart.year,
                weekStart.month,
                weekStart.day + i,
              );
              final events = eventsByDay[Fmt.dayKey(d)] ?? const <EventItem>[];
              final tasks = (tasksByDay[Fmt.dayKey(d)] ?? const <TaskItem>[])
                  .where((t) => !t.done)
                  .toList();
              final isToday = Fmt.isSameDay(d, now);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  radius: 22,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  onTap: () => onPickDay(d),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            DateFormat('EEEE', 'tr_TR').format(d),
                            style: AppText.cardTitle(p)
                                .copyWith(color: isToday ? p.accent : p.text),
                          ),
                          const SizedBox(width: 8),
                          Text(Fmt.shortDate(d), style: AppText.caption(p)),
                          const Spacer(),
                          if (events.isNotEmpty)
                            Pill('${events.length} etkinlik'),
                        ],
                      ),
                      if (events.isEmpty && tasks.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('Boş gün', style: AppText.caption(p)),
                        ),
                      for (final e in events)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 42,
                                child: Text(
                                  Fmt.time(e.startAt),
                                  style: AppText.time(p),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  e.title,
                                  style: AppText.body(p),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Pill(
                                e.kind == 'other'
                                    ? Fmt.duration(e.duration)
                                    : kindLabel(e.kind),
                              ),
                            ],
                          ),
                        ),
                      for (final t in tasks)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              Icon(
                                Icons.radio_button_unchecked_rounded,
                                size: 15,
                                color: p.textDim,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  t.title,
                                  style: AppText.label(p)
                                      .copyWith(color: p.text),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

// ───────────────────────── Ay görünümü ─────────────────────────

class _MonthView extends StatelessWidget {
  const _MonthView({
    required this.month,
    required this.selected,
    required this.today,
    required this.eventsByDay,
    required this.onSelect,
    required this.events,
    required this.tasks,
    required this.now,
  });

  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final Map<String, List<EventItem>> eventsByDay;
  final ValueChanged<DateTime> onSelect;
  final List<EventItem> events;
  final List<TaskItem> tasks;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final first = DateTime(month.year, month.month, 1);
    final leading = first.weekday - 1;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final total = ((leading + daysInMonth) / 7).ceil() * 7;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
          child: Column(
            children: [
              Row(
                children: [
                  for (final w in const ['P', 'S', 'Ç', 'P', 'C', 'C', 'P'])
                    Expanded(
                      child: Center(child: Text(w, style: AppText.caption(p))),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: total,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  childAspectRatio: 0.88,
                ),
                itemBuilder: (context, i) {
                  final dayNum = i - leading + 1;
                  if (dayNum < 1 || dayNum > daysInMonth) {
                    return const SizedBox.shrink();
                  }
                  final d = DateTime(month.year, month.month, dayNum);
                  final isSel = Fmt.isSameDay(d, selected);
                  final isToday = Fmt.isSameDay(d, today);
                  final has = eventsByDay[Fmt.dayKey(d)]?.isNotEmpty ?? false;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(d),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSel ? p.accent : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$dayNum',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13.5,
                              fontWeight: isToday || isSel
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: isSel
                                  ? p.onAccent
                                  : (isToday ? p.accent : p.text),
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: has
                                ? (isSel
                                      ? p.accent
                                      : p.accent.withValues(alpha: 0.6))
                                : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _DayAgenda(day: selected, events: events, tasks: tasks, now: now),
      ],
    );
  }
}

// ───────────────────────── Yıl görünümü ─────────────────────────

class _YearView extends StatelessWidget {
  const _YearView({
    required this.year,
    required this.eventsByDay,
    required this.onPickMonth,
  });

  final int year;
  final Map<String, List<EventItem>> eventsByDay;
  final ValueChanged<int> onPickMonth;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            '$year',
            style: AppText.pageTitle(p).copyWith(fontSize: 26),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 12,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.25,
          ),
          itemBuilder: (context, i) {
            final m = i + 1;
            var count = 0;
            for (var d = 1; d <= 31; d++) {
              final date = DateTime(year, m, d);
              if (date.month != m) break;
              count += eventsByDay[Fmt.dayKey(date)]?.length ?? 0;
            }
            return GlassCard(
              radius: 20,
              padding: const EdgeInsets.all(12),
              onTap: () => onPickMonth(m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat('MMM', 'tr_TR').format(DateTime(year, m)),
                    style: AppText.cardTitle(p),
                  ),
                  Text('$count etkinlik', style: AppText.caption(p)),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

// ───────────────────────── Taşınan görevler ─────────────────────────

class _CarriedCard extends StatelessWidget {
  const _CarriedCard({required this.count, required this.onCarry});

  final int count;
  final VoidCallback onCarry;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Taşınan görevler', style: AppText.cardTitle(p)),
                const SizedBox(height: 2),
                Text('Dünden $count görev kaldı', style: AppText.caption(p)),
              ],
            ),
          ),
          Pill(
            'Bugüne al',
            onTap: onCarry,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            fontSize: 13,
          ),
        ],
      ),
    );
  }
}
