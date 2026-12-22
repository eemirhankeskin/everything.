import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/format.dart';
import 'db.dart';
import 'models.dart';

const _uuid = Uuid();

/// Tüm ekranların ihtiyaç duyduğu veriyi tek seferde toplar.
class HomeData {
  HomeData({
    required this.now,
    required this.workspace,
    required this.userName,
    required this.tasks,
    required this.events,
    required this.habits,
    required this.finance,
    required this.projects,
    required this.goals,
    required this.upcoming,
    required this.notes,
    required this.profiles,
    required this.activeProfileId,
    required this.widgets,
    required this.counts,
  });

  final DateTime now;
  final Workspace workspace;
  final String userName;
  final List<TaskItem> tasks;
  final List<EventItem> events;
  final List<HabitItem> habits;
  final FinanceOverview finance;
  final List<ProjectItem> projects;
  final List<GoalItem> goals;
  final List<UpcomingItem> upcoming;
  final List<NoteItem> notes;
  final List<DashboardProfile> profiles;
  final String activeProfileId;
  final List<DashboardWidget> widgets;
  final Map<String, int> counts;

  bool get isDemo => workspace.isDemo;
}

class Repo {
  Repo(this.db);

  final AppDatabase db;

  // ── Ayarlar ──────────────────────────────────────────────
  Future<String?> getSetting(String key) async {
    final row = await (db.select(db.appSettings)..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) async {
    await db.into(db.appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(key: key, value: value),
    );
  }

  Future<String> activeWorkspaceId() async {
    final id = await getSetting('activeWorkspaceId');
    if (id != null) return id;
    final ws = await db.select(db.workspaces).get();
    if (ws.isNotEmpty) return ws.first.id;
    return '';
  }

  // ── Toplu okuma ──────────────────────────────────────────
  Future<HomeData> loadHome({DateTime? clock}) async {
    final now = clock ?? DateTime.now();
    final today = Fmt.dateOnly(now);

    final wsId = await activeWorkspaceId();
    final workspaces = await db.select(db.workspaces).get();
    final workspace = workspaces.firstWhere(
      (w) => w.id == wsId,
      orElse: () => workspaces.first,
    );
    final userName = (await getSetting('userName')) ?? 'Ben';

    // Görevler
    final taskRows = await db.customSelect(
      '''
      SELECT t.id AS id, t.title AS title, t.priority AS priority, t.status AS status,
             t.due_at AS dueAt, t.start_at AS startAt, t.estimate_min AS estimateMin,
             t.done_at AS doneAt, p.name AS projectName, g.title AS goalTitle
      FROM tasks t
      LEFT JOIN projects p ON p.id = t.project_id
      LEFT JOIN goals g ON g.id = t.goal_id
      WHERE t.workspace_id = ? AND t.parent_id IS NULL
      ORDER BY t.sort_order ASC
      ''',
      variables: [Variable<String>(wsId)],
      readsFrom: {db.tasks, db.projects, db.goals},
    ).get();
    final tasks = taskRows.map((r) {
      final doneAt = r.readNullable<DateTime>('doneAt');
      return TaskItem(
        id: r.read<String>('id'),
        title: r.read<String>('title'),
        priority: r.read<int>('priority'),
        dueAt: r.readNullable<DateTime>('dueAt'),
        startAt: r.readNullable<DateTime>('startAt'),
        doneAt: doneAt,
        done: r.read<int>('status') == 2,
        projectName: r.readNullable<String>('projectName'),
        estimateMin: r.readNullable<int>('estimateMin'),
        goalTitle: r.readNullable<String>('goalTitle'),
      );
    }).toList();

    // Etkinlikler (son 7 + gelecek 30 gün)
    final eventRows = await db.customSelect(
      '''
      SELECT id, title, kind, start_at AS startAt, end_at AS endAt, location, contact_id
      FROM calendar_events
      WHERE workspace_id = ? AND start_at >= ? AND start_at <= ?
      ORDER BY start_at ASC
      ''',
      variables: [
        Variable<String>(wsId),
        Variable<DateTime>(today.subtract(const Duration(days: 7))),
        Variable<DateTime>(today.add(const Duration(days: 30))),
      ],
      readsFrom: {db.calendarEvents},
    ).get();
    final events = eventRows
        .map((r) => EventItem(
              id: r.read<String>('id'),
              title: r.read<String>('title'),
              kind: r.read<String>('kind'),
              startAt: r.read<DateTime>('startAt'),
              endAt: r.read<DateTime>('endAt'),
              location: r.readNullable<String>('location'),
            ))
        .toList();

    // Alışkanlıklar
    final habitRows = await db.select(db.habits).get()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final activeHabits = habitRows.where((h) => !h.archived).toList();
    final logRows = await db.select(db.habitLogs).get();
    final logsByHabit = <String, Set<String>>{};
    for (final l in logRows) {
      if (l.done) logsByHabit.putIfAbsent(l.habitId, () => {}).add(l.day);
    }
    final habits = activeHabits.map((h) {
      final days = logsByHabit[h.id] ?? <String>{};
      final last7 = List<bool>.generate(7, (i) {
        final d = DateTime(today.year, today.month, today.day - (6 - i));
        return days.contains(Fmt.dayKey(d));
      });
      final doneToday = days.contains(Fmt.dayKey(today));
      // streak: bugün yapıldıysa bugünden, değilse dünden geriye say
      var streak = 0;
      var cursor = doneToday ? today : DateTime(today.year, today.month, today.day - 1);
      while (days.contains(Fmt.dayKey(cursor))) {
        streak++;
        cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
      }
      return HabitItem(
        id: h.id,
        name: h.name,
        icon: h.icon,
        doneToday: doneToday,
        last7: last7,
        streak: streak,
        targetPerWeek: h.targetPerWeek,
      );
    }).toList();

    final finance = await _loadFinance(wsId, now);
    final projects = await _loadProjects(wsId);
    final goals = await _loadGoals(wsId);
    final contacts = await db.select(db.contacts).get();
    final notes = await _loadNotes(wsId);

    // Yaklaşanlar
    final upcoming = <UpcomingItem>[];
    for (final p in finance.upcomingPayments) {
      upcoming.add(UpcomingItem(title: p.title, kind: 'payment', at: p.dueAt, amountMinor: p.amountMinor));
    }
    for (final e in events.where((e) => e.startAt.isAfter(now))) {
      if (Fmt.isSameDay(e.startAt, now)) continue;
      upcoming.add(UpcomingItem(title: e.title, kind: 'event', at: e.startAt));
    }
    for (final c in contacts) {
      if (c.birthday == null) continue;
      final next = _nextOccurrence(c.birthday!, today);
      if (next.difference(today).inDays <= 45) {
        upcoming.add(UpcomingItem(title: '${c.name} — doğum günü', kind: 'birthday', at: next));
      }
    }
    for (final pr in projects) {
      if (pr.nextMilestoneAt != null && pr.nextMilestone != null) {
        upcoming.add(UpcomingItem(title: '${pr.name}: ${pr.nextMilestone}', kind: 'milestone', at: pr.nextMilestoneAt!));
      }
    }
    for (final t in tasks.where((t) => !t.done && t.dueAt != null && t.dueAt!.isAfter(now))) {
      upcoming.add(UpcomingItem(title: t.title, kind: 'deadline', at: t.dueAt!));
    }
    upcoming.sort((a, b) => a.at.compareTo(b.at));
    // aynı gün + aynı başlık tekilleştir
    final seen = <String>{};
    final deduped = <UpcomingItem>[];
    for (final u in upcoming) {
      final key = '${u.kind}|${u.title}|${Fmt.dayKey(u.at)}';
      if (seen.add(key)) deduped.add(u);
    }

    // Dashboard
    final profiles = await db.select(db.dashboardProfiles).get()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    var activeProfileId = await getSetting('activeProfileId');
    if (profiles.isNotEmpty && !profiles.any((p) => p.id == activeProfileId)) {
      activeProfileId = profiles.first.id;
    }
    final widgets = profiles.isEmpty
        ? <DashboardWidget>[]
        : await (db.select(db.dashboardWidgets)
              ..where((w) => w.profileId.equals(activeProfileId!))
              ..orderBy([(w) => OrderingTerm.asc(w.position)]))
            .get();

    final counts = {
      'tasks': tasks.where((t) => !t.done).length,
      'accounts': finance.accounts.length,
      'contacts': contacts.length,
      'projects': projects.length,
      'notes': notes.length,
      'goals': goals.length,
      'habits': habits.length,
    };

    return HomeData(
      now: now,
      workspace: workspace,
      userName: userName,
      tasks: tasks,
      events: events,
      habits: habits,
      finance: finance,
      projects: projects,
      goals: goals,
      upcoming: deduped,
      notes: notes,
      profiles: profiles,
      activeProfileId: activeProfileId ?? '',
      widgets: widgets,
      counts: counts,
    );
  }

  DateTime _nextOccurrence(DateTime date, DateTime today) {
    var next = DateTime(today.year, date.month, date.day);
    if (next.isBefore(today)) next = DateTime(today.year + 1, date.month, date.day);
    return next;
  }

  Future<FinanceOverview> _loadFinance(String wsId, DateTime now) async {
    final accounts = await (db.select(db.accounts)
          ..where((a) => a.workspaceId.equals(wsId))
          ..orderBy([(a) => OrderingTerm.asc(a.sortOrder)]))
        .get();

    final tx = await (db.select(db.financeTransactions)
          ..where((t) => t.workspaceId.equals(wsId)))
        .get();

    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 1);
    var income = 0;
    var expense = 0;
    for (final t in tx) {
      if (!t.occurredAt.isBefore(monthStart) && t.occurredAt.isBefore(monthEnd)) {
        if (t.kind == 'income') {
          income += t.amountMinor;
        } else {
          expense += t.amountMinor;
        }
      }
    }

    // Son 6 ay
    final monthly = <MonthBar>[];
    for (var i = 5; i >= 0; i--) {
      final start = DateTime(now.year, now.month - i, 1);
      final end = DateTime(start.year, start.month + 1, 1);
      var inc = 0;
      var exp = 0;
      for (final t in tx) {
        if (!t.occurredAt.isBefore(start) && t.occurredAt.isBefore(end)) {
          if (t.kind == 'income') {
            inc += t.amountMinor;
          } else {
            exp += t.amountMinor;
          }
        }
      }
      monthly.add(MonthBar(month: start, incomeMinor: inc, expenseMinor: exp));
    }

    final assets = accounts.fold<int>(0, (s, a) => s + a.balanceMinor);

    final debts = await (db.select(db.debts)..where((d) => d.workspaceId.equals(wsId))).get();
    var debtTotal = 0;
    final payments = <PaymentItem>[];
    final today = Fmt.dateOnly(now);
    for (final d in debts) {
      debtTotal += d.remainingMinor;
      // Bu ayın dueDay'ı geçtiyse gelecek aya kaydır
      var due = DateTime(today.year, today.month, d.dueDay.clamp(1, 28), 9);
      if (due.isBefore(today)) {
        due = DateTime(today.year, today.month + 1, d.dueDay.clamp(1, 28), 9);
      }
      payments.add(PaymentItem(
        title: d.name,
        dueAt: due,
        amountMinor: d.installmentMinor > 0 ? d.installmentMinor : d.remainingMinor,
        kind: d.kind,
      ));
    }
    payments.sort((a, b) => a.dueAt.compareTo(b.dueAt));

    final goals = await (db.select(db.savingsGoals)
          ..where((g) => g.workspaceId.equals(wsId)))
        .get();
    final savings = goals
        .map((g) => SavingsGoalItem(
              id: g.id,
              name: g.name,
              targetMinor: g.targetMinor,
              currentMinor: g.currentMinor,
              dueAt: g.dueAt,
            ))
        .toList();

    return FinanceOverview(
      incomeMinor: income,
      expenseMinor: expense,
      netWorthMinor: assets - debtTotal,
      debtMinor: debtTotal,
      assetMinor: assets,
      accounts: accounts
          .map((a) => AccountItem(id: a.id, name: a.name, kind: a.kind, balanceMinor: a.balanceMinor))
          .toList(),
      upcomingPayments: payments,
      savingsGoals: savings,
      monthly: monthly,
    );
  }

  Future<List<ProjectItem>> _loadProjects(String wsId) async {
    final rows = await (db.select(db.projects)
          ..where((p) => p.workspaceId.equals(wsId))
          ..orderBy([(p) => OrderingTerm.asc(p.sortOrder)]))
        .get();
    final milestones = await db.select(db.milestones).get();
    final tasks = await db.select(db.tasks).get();

    final now = DateTime.now();
    return rows.map((p) {
      final ms = milestones
          .where((m) => m.projectId == p.id && !m.done && m.dueAt != null)
          .toList()
        ..sort((a, b) => a.dueAt!.compareTo(b.dueAt!));
      final next = ms.isEmpty ? null : ms.first;
      final mine = tasks.where((t) => t.projectId == p.id).toList();
      return ProjectItem(
        id: p.id,
        name: p.name,
        progress: p.progress,
        description: p.description,
        nextMilestone: next?.title,
        nextMilestoneAt: next?.dueAt,
        dueAt: p.dueAt,
        openTasks: mine.where((t) => t.status != 2).where((t) => t.dueAt == null || t.dueAt!.isAfter(now.subtract(const Duration(days: 1)))).length,
        doneTasks: mine.where((t) => t.status == 2).length,
      );
    }).toList();
  }

  Future<List<GoalItem>> _loadGoals(String wsId) async {
    final rows = await (db.select(db.goals)..where((g) => g.workspaceId.equals(wsId))).get();
    return rows
        .map((g) => GoalItem(
              id: g.id,
              title: g.title,
              horizon: g.horizon,
              category: g.category,
              progress: g.progress,
              targetDate: g.targetDate,
            ))
        .toList();
  }

  Future<List<NoteItem>> _loadNotes(String wsId) async {
    final rows = await (db.select(db.notes)
          ..where((n) => n.workspaceId.equals(wsId))
          ..orderBy([(n) => OrderingTerm.desc(n.updatedAt)]))
        .get();
    return rows
        .map((n) => NoteItem(
              id: n.id,
              title: n.title,
              folder: n.folder,
              kind: n.kind,
              updatedAt: n.updatedAt,
            ))
        .toList();
  }

  // ── Yazma işlemleri ──────────────────────────────────────

  Future<void> toggleTask(String id, bool done, {DateTime? at}) async {
    final now = at ?? DateTime.now();
    await (db.update(db.tasks)..where((t) => t.id.equals(id))).write(
      TasksCompanion(
        status: Value(done ? 2 : 0),
        doneAt: Value(done ? now : null),
      ),
    );
    final task = await (db.select(db.tasks)..where((t) => t.id.equals(id))).getSingleOrNull();
    await _logActivity(
      entityKind: 'task',
      entityId: id,
      action: done ? 'completed' : 'reopened',
      summary: '${task?.title ?? 'Görev'} ${done ? 'tamamlandı' : 'yeniden açıldı'}',
      at: now,
    );
  }

  Future<void> toggleHabit(String habitId, DateTime day) async {
    final key = Fmt.dayKey(day);
    final existing = await (db.select(db.habitLogs)
          ..where((l) => l.habitId.equals(habitId) & l.day.equals(key)))
        .getSingleOrNull();
    if (existing == null) {
      await db.into(db.habitLogs).insert(
            HabitLogsCompanion.insert(
              id: _uuid.v4(),
              habitId: habitId,
              day: key,
              done: const Value(true),
            ),
          );
    } else if (existing.done) {
      await (db.delete(db.habitLogs)..where((l) => l.id.equals(existing.id))).go();
    } else {
      await (db.update(db.habitLogs)..where((l) => l.id.equals(existing.id)))
          .write(const HabitLogsCompanion(done: Value(true)));
    }
  }

  Future<void> addTask({
    required String title,
    int priority = 1,
    DateTime? dueAt,
    int? estimateMin,
    String? projectId,
  }) async {
    final wsId = await activeWorkspaceId();
    final now = DateTime.now();
    final id = _uuid.v4();
    await db.into(db.tasks).insert(
          TasksCompanion.insert(
            id: id,
            workspaceId: wsId,
            title: title,
            priority: Value(priority),
            dueAt: Value(dueAt),
            estimateMin: Value(estimateMin),
            projectId: Value(projectId),
          ),
        );
    await _logActivity(
      entityKind: 'task',
      entityId: id,
      action: 'created',
      summary: 'Yeni görev: $title',
      at: now,
    );
  }

  Future<void> addNote({required String title, String body = '', String folder = '', String kind = 'quick'}) async {
    final wsId = await activeWorkspaceId();
    final now = DateTime.now();
    await db.into(db.notes).insert(
          NotesCompanion.insert(
            id: _uuid.v4(),
            workspaceId: wsId,
            title: title,
            body: Value(body),
            folder: Value(folder),
            kind: Value(kind),
            updatedAt: Value(now),
            createdAt: Value(now),
          ),
        );
  }

  Future<void> addTransaction({
    required String kind,
    required String category,
    required int amountMinor,
    String note = '',
  }) async {
    final wsId = await activeWorkspaceId();
    final now = DateTime.now();
    final id = _uuid.v4();

    // İşlem ilk hesaba yazılır; boş çalışma alanında "Vadesiz hesap" açılır.
    final accounts = await (db.select(db.accounts)
          ..where((a) => a.workspaceId.equals(wsId))
          ..orderBy([(a) => OrderingTerm.asc(a.sortOrder)]))
        .get();
    late final String accountId;
    if (accounts.isNotEmpty) {
      accountId = accounts.first.id;
    } else {
      accountId = 'a_vadesiz_$wsId';
      await db.into(db.accounts).insert(
            AccountsCompanion.insert(
              id: accountId,
              workspaceId: wsId,
              name: 'Vadesiz hesap',
              balanceMinor: const Value(0),
            ),
          );
    }

    await db.into(db.financeTransactions).insert(
          FinanceTransactionsCompanion.insert(
            id: id,
            workspaceId: wsId,
            accountId: Value(accountId),
            kind: kind,
            category: category,
            amountMinor: amountMinor,
            occurredAt: now,
            note: Value(note),
          ),
        );
    // Hesap bakiyesini güncelle
    await db.customStatement(
      'UPDATE accounts SET balance_minor = balance_minor + ? WHERE id = ?',
      [kind == 'income' ? amountMinor : -amountMinor, accountId],
    );
  }

  Future<void> addEvent({
    required String title,
    required DateTime startAt,
    required DateTime endAt,
    String kind = 'other',
  }) async {
    final wsId = await activeWorkspaceId();
    await db.into(db.calendarEvents).insert(
          CalendarEventsCompanion.insert(
            id: _uuid.v4(),
            workspaceId: wsId,
            title: title,
            startAt: startAt,
            endAt: endAt,
            kind: Value(kind),
          ),
        );
  }

  Future<void> addHabit(String name) async {
    final wsId = await activeWorkspaceId();
    final count = (await db.select(db.habits).get()).length;
    await db.into(db.habits).insert(
          HabitsCompanion.insert(
            id: _uuid.v4(),
            workspaceId: wsId,
            name: name,
            sortOrder: Value(count),
          ),
        );
  }

  Future<void> addGoal(String title, {String horizon = 'yearly'}) async {
    final wsId = await activeWorkspaceId();
    await db.into(db.goals).insert(
          GoalsCompanion.insert(
            id: _uuid.v4(),
            workspaceId: wsId,
            title: title,
            horizon: Value(horizon),
          ),
        );
  }

  /// Taşınan (dün veya öncesinden kalan) açık görevleri bugüne alır.
  Future<int> carryOverToToday(DateTime now) async {
    final today = Fmt.dateOnly(now);
    final rows = await db.select(db.tasks).get();
    var moved = 0;
    for (final t in rows) {
      if (t.status == 2 || t.dueAt == null) continue;
      if (t.dueAt!.isBefore(today)) {
        await (db.update(db.tasks)..where((x) => x.id.equals(t.id))).write(
          TasksCompanion(dueAt: Value(DateTime(today.year, today.month, today.day, 18))),
        );
        moved++;
      }
    }
    return moved;
  }

  Future<void> moveTaskTo(String id, DateTime date) async {
    await (db.update(db.tasks)..where((t) => t.id.equals(id))).write(
      TasksCompanion(dueAt: Value(date)),
    );
  }

  // ── Dashboard kişiselleştirme ────────────────────────────
  Future<void> setActiveProfile(String profileId) => setSetting('activeProfileId', profileId);

  Future<void> setWidgetSize(String widgetRowId, String size) async {
    await (db.update(db.dashboardWidgets)..where((w) => w.id.equals(widgetRowId)))
        .write(DashboardWidgetsCompanion(size: Value(size)));
  }

  Future<void> setWidgetVisible(String widgetRowId, bool visible) async {
    await (db.update(db.dashboardWidgets)..where((w) => w.id.equals(widgetRowId)))
        .write(DashboardWidgetsCompanion(visible: Value(visible)));
  }

  Future<void> setWidgetVariant(String widgetRowId, String variant) async {
    await (db.update(db.dashboardWidgets)..where((w) => w.id.equals(widgetRowId)))
        .write(DashboardWidgetsCompanion(variant: Value(variant)));
  }

  Future<void> reorderWidgets(List<String> orderedRowIds) async {
    for (var i = 0; i < orderedRowIds.length; i++) {
      await (db.update(db.dashboardWidgets)..where((w) => w.id.equals(orderedRowIds[i])))
          .write(DashboardWidgetsCompanion(position: Value(i)));
    }
  }

  Future<void> _logActivity({
    required String entityKind,
    required String entityId,
    required String action,
    required String summary,
    required DateTime at,
  }) async {
    await db.into(db.activities).insert(
          ActivitiesCompanion.insert(
            id: _uuid.v4(),
            entityKind: entityKind,
            entityId: entityId,
            action: action,
            summary: summary,
            at: Value(at),
          ),
        );
  }
}
