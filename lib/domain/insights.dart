import '../data/models.dart';
import '../data/repo.dart';
import 'format.dart';

enum DayStatus { empty, behind, onTrack, ahead }

class DayOverview {
  const DayOverview({
    required this.completed,
    required this.remaining,
    required this.events,
    required this.progress,
    required this.weekly,
    required this.monthly,
    required this.status,
  });

  final int completed;
  final int remaining;
  final int events;
  final double progress;
  final double weekly;
  final double monthly;
  final DayStatus status;

  String get statusLabel => switch (status) {
    DayStatus.ahead => 'Önde',
    DayStatus.onTrack => 'Yolunda',
    DayStatus.behind => 'Biraz geride',
    DayStatus.empty => 'Sakin gün',
  };
}

class Briefing {
  const Briefing({required this.lines, required this.generatedAt});

  final List<String> lines;
  final DateTime generatedAt;
}

/// Deterministik analiz motoru. AI modeli yok; cümleler kullanıcının
/// kendi verisinden kurallı olarak üretilir. Faz 4'te aynı arayüzün
/// arkasına LLM bağlanabilir, kart değişmez.
class InsightsEngine {
  InsightsEngine(this.data) : now = data.now;

  final HomeData data;
  final DateTime now;

  DayOverview overview() {
    final today = Fmt.dateOnly(now);
    final endOfToday = today.add(const Duration(days: 1));
    final weekStart = Fmt.startOfWeek(today);
    final monthStart = Fmt.startOfMonth(today);

    bool doneOn(TaskItem t, DateTime from, DateTime to) {
      if (!t.done) return false;
      final when = t.doneAt ?? t.dueAt;
      return when != null && !when.isBefore(from) && when.isBefore(to);
    }

    final completedToday = data.tasks
        .where((t) => doneOn(t, today, endOfToday))
        .length;
    final openToday = data.tasks
        .where(
          (t) => !t.done && t.dueAt != null && t.dueAt!.isBefore(endOfToday),
        )
        .length;

    final total = completedToday + openToday;
    final progress = total == 0 ? 0.0 : completedToday / total;

    // Beklenen ilerleme: günün geçen oranı (asgari %15, azami %95)
    final dayFraction = now.difference(today).inMinutes / (24 * 60);
    final expected = dayFraction.clamp(0.15, 0.95);

    final DayStatus status;
    if (total == 0) {
      status = DayStatus.empty;
    } else if (progress >= expected + 0.10) {
      status = DayStatus.ahead;
    } else if (progress >= expected - 0.12) {
      status = DayStatus.onTrack;
    } else {
      status = DayStatus.behind;
    }

    final weekDone = data.tasks
        .where(
          (t) => t.done && t.doneAt != null && !t.doneAt!.isBefore(weekStart),
        )
        .length;
    final weekOpen = data.tasks
        .where(
          (t) =>
              !t.done &&
              t.dueAt != null &&
              !t.dueAt!.isBefore(weekStart) &&
              t.dueAt!.isBefore(weekStart.add(const Duration(days: 7))),
        )
        .length;
    final weekly = (weekDone + weekOpen) == 0
        ? 0.0
        : weekDone / (weekDone + weekOpen);

    final monthDone = data.tasks
        .where(
          (t) => t.done && t.doneAt != null && !t.doneAt!.isBefore(monthStart),
        )
        .length;
    final monthOpen = data.tasks
        .where(
          (t) =>
              !t.done &&
              t.dueAt != null &&
              !t.dueAt!.isBefore(monthStart) &&
              t.dueAt!.isBefore(DateTime(now.year, now.month + 1, 1)),
        )
        .length;
    final monthly = (monthDone + monthOpen) == 0
        ? 0.0
        : monthDone / (monthDone + monthOpen);

    final eventsToday = data.events
        .where((e) => Fmt.isSameDay(e.startAt, now))
        .length;

    return DayOverview(
      completed: completedToday,
      remaining: openToday,
      events: eventsToday,
      progress: progress,
      weekly: weekly,
      monthly: monthly,
      status: status,
    );
  }

  /// Ana ekrandaki "Öncelikli görevler" listesi:
  /// açık görevler öncelik/son tarihe göre, tamamlananlar en alta.
  List<TaskItem> priorityTasks({int limit = 6}) {
    final endOfToday = Fmt.dateOnly(now).add(const Duration(days: 1));
    final open = data.tasks.where((t) => !t.done).toList()
      ..sort((a, b) {
        // Bugün/gecikmiş olanlar önce
        final aToday = a.dueAt != null && a.dueAt!.isBefore(endOfToday) ? 0 : 1;
        final bToday = b.dueAt != null && b.dueAt!.isBefore(endOfToday) ? 0 : 1;
        if (aToday != bToday) return aToday.compareTo(bToday);
        if (a.priority != b.priority) return b.priority.compareTo(a.priority);
        final ad = a.dueAt?.millisecondsSinceEpoch ?? 1 << 62;
        final bd = b.dueAt?.millisecondsSinceEpoch ?? 1 << 62;
        return ad.compareTo(bd);
      });
    // Tamamlananlar en alta: önce bugün tamamlananlar, sonra diğerleri.
    final done = data.tasks.where((t) => t.done).toList()
      ..sort((a, b) {
        final ad = a.doneAt ?? a.dueAt;
        final bd = b.doneAt ?? b.dueAt;
        if (ad == null && bd == null) return 0;
        if (ad == null) return 1;
        if (bd == null) return -1;
        return bd.compareTo(ad);
      });
    final doneToday = done.where((t) {
      final when = t.doneAt ?? t.dueAt;
      return when != null && Fmt.isSameDay(when, now);
    });
    final doneRest = done.where((t) => !doneToday.contains(t));
    return [...open, ...doneToday, ...doneRest].take(limit).toList();
  }

  List<EventItem> todayEvents() {
    final list =
        data.events.where((e) => Fmt.isSameDay(e.startAt, now)).toList()
          ..sort((a, b) => a.startAt.compareTo(b.startAt));
    return list;
  }

  /// Sıradaki etkinlik (şu andan sonra başlayacak ilk etkinlik).
  EventItem? nextEventToday() {
    final list = todayEvents().where((e) => e.endAt.isAfter(now)).toList();
    return list.isEmpty ? null : list.first;
  }

  double goalsAverage() {
    if (data.goals.isEmpty) return 0;
    return data.goals.fold<int>(0, (s, g) => s + g.progress) /
        data.goals.length /
        100;
  }

  double habitsRatio() {
    if (data.habits.isEmpty) return 0;
    return data.habits.where((h) => h.doneToday).length / data.habits.length;
  }

  List<ProjectItem> topProjects({int limit = 3}) {
    final active = data.projects.where((p) => p.progress < 100).toList();
    return active.take(limit).toList();
  }

  int savingsTargetTotal() =>
      data.finance.savingsGoals.fold(0, (s, g) => s + g.currentMinor);

  Briefing briefing() {
    final o = overview();
    final lines = <String>[];

    // 1. Görev durumu
    if (o.remaining > 0) {
      final top = priorityTasks().where((t) => !t.done).firstOrNull;
      if (top != null) {
        lines.add(
          'Bugün ${o.remaining} görevin bekliyor; en önemlisi “${top.title}”.',
        );
      }
    } else if (o.completed > 0) {
      lines.add('Bugün ${o.completed} görevin tamamlandı, açık işin kalmadı.');
    } else {
      lines.add('Bugün için planlanmış bir görevin yok.');
    }

    // 2. Sıradaki etkinlik veya ödeme
    final nextEvent = nextEventToday();
    final payment = data.finance.upcomingPayments.where((p) {
      final days = p.dueAt.difference(Fmt.dateOnly(now)).inDays;
      return days >= 0 && days <= 7;
    }).firstOrNull;

    if (payment != null) {
      final days = payment.dueAt.difference(Fmt.dateOnly(now)).inDays;
      final when = days == 0
          ? 'bugün'
          : days == 1
          ? 'yarın'
          : '$days gün sonra';
      lines.add(
        '${payment.title} ödemesi $when (${Fmt.money(payment.amountMinor)}); bu ayki birikimin ${Fmt.money(data.finance.savingsMinor)}.',
      );
    } else if (nextEvent != null) {
      lines.add(
        'Saat ${Fmt.time(nextEvent.startAt)}’te ${nextEvent.title} var.',
      );
    } else if (o.completed > 0) {
      lines.add('Bu ay ${Fmt.money(data.finance.savingsMinor)} biriktirdin.');
    }

    // 3. Hedef / alışkanlık
    if (lines.length < 3 && data.goals.isNotEmpty) {
      lines.add(
        'Hedeflerinde ortalama %${(goalsAverage() * 100).round()} ilerlemedesin; alışkanlıklarda bugün ${data.habits.where((h) => h.doneToday).length}/${data.habits.length}.',
      );
    }

    return Briefing(lines: lines.take(3).toList(), generatedAt: now);
  }
}
