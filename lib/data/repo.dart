import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/format.dart';
import 'backup.dart';
import 'db.dart';
import 'models.dart';
import 'seed.dart';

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

class _UndoEntry {
  const _UndoEntry(this.label, this.snapshot);
  final String label;
  final DbSnapshot snapshot;
}

class Repo {
  Repo(this.db);

  final AppDatabase db;

  /// Geri alınabilir işlemlerin yığını (oturum boyunca bellekte).
  final List<_UndoEntry> _undoStack = [];
  static const _maxUndo = 25;

  // ── Geri al ──────────────────────────────────────────────

  bool get canUndo => _undoStack.isNotEmpty;
  String? get lastUndoLabel =>
      _undoStack.isEmpty ? null : _undoStack.last.label;

  /// Demo temizleme / yedek geri yükleme gibi işlemlerden sonra eski
  /// anlık görüntülerin geri gelmemesi için yığını boşaltır.
  void clearUndo() => _undoStack.clear();

  /// Son işlemi geri alır ve geri alınan işlemin etiketini döndürür.
  /// [expectedLabel] verilirse yalnızca yığının tepesindeki işlem bu etikete
  /// sahipse geri alınır (ör. silme bildirimindeki "Geri al" düğmesi).
  Future<String?> undoLast({String? expectedLabel}) async {
    if (_undoStack.isEmpty) return null;
    if (expectedLabel != null && _undoStack.last.label != expectedLabel) {
      return null;
    }
    final entry = _undoStack.removeLast();
    await _restoreSnapshot(entry.snapshot);
    return entry.label;
  }

  /// [action] çalışmadan önce tüm tabloların anlık görüntüsünü alır; işlem
  /// başarılı olursa geri al yığınına ekler.
  Future<T> _undoable<T>(String label, Future<T> Function() action) async {
    final snapshot = await readDbSnapshot(db);
    final result = await action();
    _undoStack.add(_UndoEntry(label, snapshot));
    if (_undoStack.length > _maxUndo) _undoStack.removeAt(0);
    return result;
  }

  Future<void> _restoreSnapshot(DbSnapshot s) => _writeAll(s);

  Future<void> _writeAll(DbSnapshot s) async {
    await db.batch((b) {
      b.deleteWhere(db.dashboardWidgets, (_) => const Constant(true));
      b.deleteWhere(db.dashboardProfiles, (_) => const Constant(true));
      b.deleteWhere(db.activities, (_) => const Constant(true));
      b.deleteWhere(db.entityLinks, (_) => const Constant(true));
      b.deleteWhere(db.noteLinks, (_) => const Constant(true));
      b.deleteWhere(db.notes, (_) => const Constant(true));
      b.deleteWhere(db.habitLogs, (_) => const Constant(true));
      b.deleteWhere(db.habits, (_) => const Constant(true));
      b.deleteWhere(db.calendarEvents, (_) => const Constant(true));
      b.deleteWhere(db.tasks, (_) => const Constant(true));
      b.deleteWhere(db.financeTransactions, (_) => const Constant(true));
      b.deleteWhere(db.accounts, (_) => const Constant(true));
      b.deleteWhere(db.savingsGoals, (_) => const Constant(true));
      b.deleteWhere(db.debts, (_) => const Constant(true));
      b.deleteWhere(db.milestones, (_) => const Constant(true));
      b.deleteWhere(db.projects, (_) => const Constant(true));
      b.deleteWhere(db.goals, (_) => const Constant(true));
      b.deleteWhere(db.contacts, (_) => const Constant(true));
      b.deleteWhere(db.workspaces, (_) => const Constant(true));
      b.deleteWhere(db.appSettings, (_) => const Constant(true));

      b.insertAll(db.workspaces, s.workspaces);
      b.insertAll(db.appSettings, s.appSettings);
      b.insertAll(db.entityLinks, s.entityLinks);
      b.insertAll(db.activities, s.activities);
      b.insertAll(db.tasks, s.tasks);
      b.insertAll(db.calendarEvents, s.calendarEvents);
      b.insertAll(db.habits, s.habits);
      b.insertAll(db.habitLogs, s.habitLogs);
      b.insertAll(db.notes, s.notes);
      b.insertAll(db.noteLinks, s.noteLinks);
      b.insertAll(db.accounts, s.accounts);
      b.insertAll(db.financeTransactions, s.financeTransactions);
      b.insertAll(db.savingsGoals, s.savingsGoals);
      b.insertAll(db.debts, s.debts);
      b.insertAll(db.projects, s.projects);
      b.insertAll(db.milestones, s.milestones);
      b.insertAll(db.goals, s.goals);
      b.insertAll(db.contacts, s.contacts);
      b.insertAll(db.dashboardProfiles, s.dashboardProfiles);
      b.insertAll(db.dashboardWidgets, s.dashboardWidgets);
    });
  }

  // ── Ayarlar ──────────────────────────────────────────────
  Future<String?> getSetting(String key) async {
    final row = await (db.select(
      db.appSettings,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) async {
    await db
        .into(db.appSettings)
        .insertOnConflictUpdate(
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

  // ── Yedekleme ────────────────────────────────────────────

  /// Tüm veritabanını JSON yedeği olarak döndürür.
  Future<String> exportBackup({DateTime? clock}) =>
      exportBackupJson(db, clock: clock);

  /// JSON yedeğini doğrular ve mevcut verilerin yerine yazar. Geri alınabilir.
  Future<void> restoreBackup(String jsonText) async {
    final snapshot = decodeBackup(jsonText);
    await _undoable('Yedek geri yüklendi', () => _writeAll(snapshot));
  }

  /// Demo verisini temizler, boş kişisel çalışma alanı bırakır. Geri alınabilir.
  Future<void> clearDemo() {
    return _undoable('Demo verileri temizlendi', () => clearDemoData(db));
  }

  /// Boş alandan örnek demo çalışma alanına döner. Geri alınabilir.
  Future<void> reloadDemo() {
    return _undoable('Demo verileri yüklendi', () => reloadDemoData(db));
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
    final taskRows = await db
        .customSelect(
          '''
      SELECT t.id AS id, t.title AS title, t.notes AS notes, t.priority AS priority, t.status AS status,
             t.due_at AS dueAt, t.start_at AS startAt, t.estimate_min AS estimateMin,
             t.done_at AS doneAt, t.project_id AS projectId, p.name AS projectName, g.title AS goalTitle
      FROM tasks t
      LEFT JOIN projects p ON p.id = t.project_id
      LEFT JOIN goals g ON g.id = t.goal_id
      WHERE t.workspace_id = ? AND t.parent_id IS NULL
      ORDER BY t.sort_order ASC
      ''',
          variables: [Variable<String>(wsId)],
          readsFrom: {db.tasks, db.projects, db.goals},
        )
        .get();
    final tasks = taskRows.map((r) {
      final doneAt = r.readNullable<DateTime>('doneAt');
      return TaskItem(
        id: r.read<String>('id'),
        title: r.read<String>('title'),
        notes: r.read<String>('notes'),
        priority: r.read<int>('priority'),
        dueAt: r.readNullable<DateTime>('dueAt'),
        startAt: r.readNullable<DateTime>('startAt'),
        doneAt: doneAt,
        done: r.read<int>('status') == 2,
        projectId: r.readNullable<String>('projectId'),
        projectName: r.readNullable<String>('projectName'),
        estimateMin: r.readNullable<int>('estimateMin'),
        goalTitle: r.readNullable<String>('goalTitle'),
      );
    }).toList();

    // Etkinlikler (son 7 + gelecek 30 gün)
    final eventRows = await db
        .customSelect(
          '''
      SELECT id, title, kind, notes, start_at AS startAt, end_at AS endAt, location, contact_id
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
        )
        .get();
    final events = eventRows
        .map(
          (r) => EventItem(
            id: r.read<String>('id'),
            title: r.read<String>('title'),
            kind: r.read<String>('kind'),
            notes: r.read<String>('notes'),
            startAt: r.read<DateTime>('startAt'),
            endAt: r.read<DateTime>('endAt'),
            location: r.readNullable<String>('location'),
          ),
        )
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
      var cursor = doneToday
          ? today
          : DateTime(today.year, today.month, today.day - 1);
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
    final projects = await _loadProjects(wsId, now);
    final goals = await _loadGoals(wsId);
    final contacts = await db.select(db.contacts).get();
    final notes = await _loadNotes(wsId);

    // Yaklaşanlar
    final upcoming = <UpcomingItem>[];
    for (final p in finance.upcomingPayments) {
      upcoming.add(
        UpcomingItem(
          title: p.title,
          kind: 'payment',
          at: p.dueAt,
          amountMinor: p.amountMinor,
        ),
      );
    }
    for (final e in events.where((e) => e.startAt.isAfter(now))) {
      if (Fmt.isSameDay(e.startAt, now)) continue;
      upcoming.add(UpcomingItem(title: e.title, kind: 'event', at: e.startAt));
    }
    for (final c in contacts) {
      if (c.birthday == null) continue;
      final next = _nextOccurrence(c.birthday!, today);
      if (next.difference(today).inDays <= 45) {
        upcoming.add(
          UpcomingItem(
            title: '${c.name} — doğum günü',
            kind: 'birthday',
            at: next,
          ),
        );
      }
    }
    for (final pr in projects) {
      if (pr.nextMilestoneAt != null && pr.nextMilestone != null) {
        upcoming.add(
          UpcomingItem(
            title: '${pr.name}: ${pr.nextMilestone}',
            kind: 'milestone',
            at: pr.nextMilestoneAt!,
          ),
        );
      }
    }
    for (final t in tasks.where(
      (t) => !t.done && t.dueAt != null && t.dueAt!.isAfter(now),
    )) {
      upcoming.add(
        UpcomingItem(title: t.title, kind: 'deadline', at: t.dueAt!),
      );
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
    if (next.isBefore(today)) {
      next = DateTime(today.year + 1, date.month, date.day);
    }
    return next;
  }

  Future<FinanceOverview> _loadFinance(String wsId, DateTime now) async {
    final accounts =
        await (db.select(db.accounts)
              ..where((a) => a.workspaceId.equals(wsId))
              ..orderBy([(a) => OrderingTerm.asc(a.sortOrder)]))
            .get();
    final accountNames = {for (final a in accounts) a.id: a.name};

    final tx = await (db.select(
      db.financeTransactions,
    )..where((t) => t.workspaceId.equals(wsId))).get();

    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 1);
    var income = 0;
    var expense = 0;
    for (final t in tx) {
      if (!t.occurredAt.isBefore(monthStart) &&
          t.occurredAt.isBefore(monthEnd)) {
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

    final debts = await (db.select(
      db.debts,
    )..where((d) => d.workspaceId.equals(wsId))).get();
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
      payments.add(
        PaymentItem(
          id: d.id,
          title: d.name,
          dueAt: due,
          amountMinor: d.installmentMinor > 0
              ? d.installmentMinor
              : d.remainingMinor,
          kind: d.kind,
        ),
      );
    }
    payments.sort((a, b) => a.dueAt.compareTo(b.dueAt));

    final goals = await (db.select(
      db.savingsGoals,
    )..where((g) => g.workspaceId.equals(wsId))).get();
    final savings = goals
        .map(
          (g) => SavingsGoalItem(
            id: g.id,
            name: g.name,
            targetMinor: g.targetMinor,
            currentMinor: g.currentMinor,
            dueAt: g.dueAt,
          ),
        )
        .toList();

    final transactions =
        tx
            .map(
              (t) => TransactionItem(
                id: t.id,
                kind: t.kind,
                category: t.category,
                amountMinor: t.amountMinor,
                occurredAt: t.occurredAt,
                note: t.note,
                accountId: t.accountId,
                accountName: t.accountId == null
                    ? null
                    : accountNames[t.accountId],
              ),
            )
            .toList()
          ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

    return FinanceOverview(
      incomeMinor: income,
      expenseMinor: expense,
      netWorthMinor: assets - debtTotal,
      debtMinor: debtTotal,
      assetMinor: assets,
      accounts: accounts
          .map(
            (a) => AccountItem(
              id: a.id,
              name: a.name,
              kind: a.kind,
              balanceMinor: a.balanceMinor,
            ),
          )
          .toList(),
      upcomingPayments: payments,
      savingsGoals: savings,
      monthly: monthly,
      transactions: transactions,
      debts: debts
          .map(
            (d) => DebtItem(
              id: d.id,
              name: d.name,
              kind: d.kind,
              remainingMinor: d.remainingMinor,
              installmentMinor: d.installmentMinor,
              dueDay: d.dueDay,
            ),
          )
          .toList(),
    );
  }

  Future<List<ProjectItem>> _loadProjects(String wsId, DateTime now) async {
    final rows =
        await (db.select(db.projects)
              ..where((p) => p.workspaceId.equals(wsId))
              ..orderBy([(p) => OrderingTerm.asc(p.sortOrder)]))
            .get();
    final milestones = await db.select(db.milestones).get();
    final tasks = await db.select(db.tasks).get();

    return rows.map((p) {
      final all = milestones.where((m) => m.projectId == p.id).toList()
        ..sort((a, b) {
          if (a.done != b.done) return a.done ? 1 : -1;
          final ad = a.dueAt?.millisecondsSinceEpoch ?? (1 << 62);
          final bd = b.dueAt?.millisecondsSinceEpoch ?? (1 << 62);
          if (ad != bd) return ad.compareTo(bd);
          return a.sortOrder.compareTo(b.sortOrder);
        });
      final pending = all.where((m) => !m.done && m.dueAt != null).toList();
      final next = pending.isEmpty ? null : pending.first;
      final mine = tasks.where((t) => t.projectId == p.id).toList();
      return ProjectItem(
        id: p.id,
        name: p.name,
        progress: p.progress,
        description: p.description,
        status: p.status,
        nextMilestone: next?.title,
        nextMilestoneAt: next?.dueAt,
        dueAt: p.dueAt,
        openTasks: mine
            .where((t) => t.status != 2)
            .where(
              (t) =>
                  t.dueAt == null ||
                  t.dueAt!.isAfter(now.subtract(const Duration(days: 1))),
            )
            .length,
        doneTasks: mine.where((t) => t.status == 2).length,
        milestones: all
            .map(
              (m) => MilestoneItem(
                id: m.id,
                projectId: m.projectId,
                title: m.title,
                dueAt: m.dueAt,
                done: m.done,
                sortOrder: m.sortOrder,
              ),
            )
            .toList(),
      );
    }).toList();
  }

  Future<List<GoalItem>> _loadGoals(String wsId) async {
    final rows = await (db.select(
      db.goals,
    )..where((g) => g.workspaceId.equals(wsId))).get();
    return rows
        .map(
          (g) => GoalItem(
            id: g.id,
            title: g.title,
            horizon: g.horizon,
            category: g.category,
            progress: g.progress,
            targetDate: g.targetDate,
          ),
        )
        .toList();
  }

  Future<List<NoteItem>> _loadNotes(String wsId) async {
    final rows =
        await (db.select(db.notes)
              ..where((n) => n.workspaceId.equals(wsId))
              ..orderBy([(n) => OrderingTerm.desc(n.updatedAt)]))
            .get();
    rows.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return rows
        .map(
          (n) => NoteItem(
            id: n.id,
            title: n.title,
            body: n.body,
            folder: n.folder,
            kind: n.kind,
            pinned: n.pinned,
            updatedAt: n.updatedAt,
            createdAt: n.createdAt,
          ),
        )
        .toList();
  }

  // ── Görevler ─────────────────────────────────────────────

  Future<void> toggleTask(String id, bool done, {DateTime? at}) {
    return _undoable('Görev güncellendi', () async {
      final now = at ?? DateTime.now();
      await (db.update(db.tasks)..where((t) => t.id.equals(id))).write(
        TasksCompanion(
          status: Value(done ? 2 : 0),
          doneAt: Value(done ? now : null),
        ),
      );
      final task = await (db.select(
        db.tasks,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      await _logActivity(
        entityKind: 'task',
        entityId: id,
        action: done ? 'completed' : 'reopened',
        summary:
            '${task?.title ?? 'Görev'} ${done ? 'tamamlandı' : 'yeniden açıldı'}',
        at: now,
      );
    });
  }

  Future<void> addTask({
    required String title,
    String notes = '',
    int priority = 1,
    DateTime? dueAt,
    int? estimateMin,
    String? projectId,
  }) {
    return _undoable('Görev eklendi', () async {
      final wsId = await activeWorkspaceId();
      final now = DateTime.now();
      final id = _uuid.v4();
      await db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: id,
              workspaceId: wsId,
              title: title,
              notes: Value(notes),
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
    });
  }

  Future<void> updateTask(
    String id, {
    required String title,
    String notes = '',
    required int priority,
    DateTime? dueAt,
    int? estimateMin,
    String? projectId,
  }) {
    return _undoable('Görev güncellendi', () async {
      await (db.update(db.tasks)..where((t) => t.id.equals(id))).write(
        TasksCompanion(
          title: Value(title),
          notes: Value(notes),
          priority: Value(priority),
          dueAt: Value(dueAt),
          estimateMin: Value(estimateMin),
          projectId: Value(projectId),
        ),
      );
      await _logActivity(
        entityKind: 'task',
        entityId: id,
        action: 'updated',
        summary: 'Görev güncellendi: $title',
        at: DateTime.now(),
      );
    });
  }

  Future<void> deleteTask(String id) {
    return _undoable('Görev silindi', () async {
      final task = await (db.select(
        db.tasks,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (task == null) return;
      await (db.delete(
        db.tasks,
      )..where((t) => t.id.equals(id) | t.parentId.equals(id))).go();
      await _logActivity(
        entityKind: 'task',
        entityId: id,
        action: 'deleted',
        summary: 'Görev silindi: ${task.title}',
        at: DateTime.now(),
      );
    });
  }

  /// Taşınan (dün veya öncesinden kalan) açık görevleri bugüne alır.
  Future<int> carryOverToToday(DateTime now) {
    return _undoable('Görevler bugüne alındı', () async {
      final today = Fmt.dateOnly(now);
      final rows = await db.select(db.tasks).get();
      var moved = 0;
      for (final t in rows) {
        if (t.status == 2 || t.dueAt == null) continue;
        if (t.dueAt!.isBefore(today)) {
          await (db.update(db.tasks)..where((x) => x.id.equals(t.id))).write(
            TasksCompanion(
              dueAt: Value(DateTime(today.year, today.month, today.day, 18)),
            ),
          );
          moved++;
        }
      }
      return moved;
    });
  }

  Future<void> moveTaskTo(String id, DateTime date) {
    return _undoable('Görev taşındı', () async {
      await (db.update(db.tasks)..where((t) => t.id.equals(id))).write(
        TasksCompanion(dueAt: Value(date)),
      );
    });
  }

  // ── Etkinlikler ──────────────────────────────────────────

  Future<void> addEvent({
    required String title,
    required DateTime startAt,
    required DateTime endAt,
    String kind = 'other',
    String location = '',
    String notes = '',
  }) {
    return _undoable('Etkinlik eklendi', () async {
      final wsId = await activeWorkspaceId();
      await db
          .into(db.calendarEvents)
          .insert(
            CalendarEventsCompanion.insert(
              id: _uuid.v4(),
              workspaceId: wsId,
              title: title,
              startAt: startAt,
              endAt: endAt,
              kind: Value(kind),
              location: Value(location),
              notes: Value(notes),
            ),
          );
    });
  }

  Future<void> updateEvent(
    String id, {
    required String title,
    required DateTime startAt,
    required DateTime endAt,
    required String kind,
    String location = '',
    String notes = '',
  }) {
    return _undoable('Etkinlik güncellendi', () async {
      await (db.update(db.calendarEvents)..where((e) => e.id.equals(id))).write(
        CalendarEventsCompanion(
          title: Value(title),
          startAt: Value(startAt),
          endAt: Value(endAt),
          kind: Value(kind),
          location: Value(location),
          notes: Value(notes),
        ),
      );
    });
  }

  Future<void> deleteEvent(String id) {
    return _undoable('Etkinlik silindi', () async {
      await (db.delete(db.calendarEvents)..where((e) => e.id.equals(id))).go();
    });
  }

  // ── Alışkanlıklar ────────────────────────────────────────

  Future<void> toggleHabit(String habitId, DateTime day) {
    return _undoable('Alışkanlık güncellendi', () async {
      final key = Fmt.dayKey(day);
      final existing =
          await (db.select(db.habitLogs)
                ..where((l) => l.habitId.equals(habitId) & l.day.equals(key)))
              .getSingleOrNull();
      if (existing == null) {
        await db
            .into(db.habitLogs)
            .insert(
              HabitLogsCompanion.insert(
                id: _uuid.v4(),
                habitId: habitId,
                day: key,
                done: const Value(true),
              ),
            );
      } else if (existing.done) {
        await (db.delete(
          db.habitLogs,
        )..where((l) => l.id.equals(existing.id))).go();
      } else {
        await (db.update(db.habitLogs)..where((l) => l.id.equals(existing.id)))
            .write(const HabitLogsCompanion(done: Value(true)));
      }
    });
  }

  Future<void> addHabit(String name, {int targetPerWeek = 7}) {
    return _undoable('Alışkanlık eklendi', () async {
      final wsId = await activeWorkspaceId();
      final count = (await db.select(db.habits).get()).length;
      await db
          .into(db.habits)
          .insert(
            HabitsCompanion.insert(
              id: _uuid.v4(),
              workspaceId: wsId,
              name: name,
              targetPerWeek: Value(targetPerWeek.clamp(1, 7)),
              sortOrder: Value(count),
            ),
          );
    });
  }

  Future<void> updateHabit(
    String id, {
    required String name,
    required int targetPerWeek,
  }) {
    return _undoable('Alışkanlık güncellendi', () async {
      await (db.update(db.habits)..where((h) => h.id.equals(id))).write(
        HabitsCompanion(
          name: Value(name),
          targetPerWeek: Value(targetPerWeek.clamp(1, 7)),
        ),
      );
    });
  }

  Future<void> deleteHabit(String id) {
    return _undoable('Alışkanlık silindi', () async {
      await (db.delete(db.habitLogs)..where((l) => l.habitId.equals(id))).go();
      await (db.delete(db.habits)..where((h) => h.id.equals(id))).go();
    });
  }

  // ── Notlar ───────────────────────────────────────────────

  Future<void> addNote({
    required String title,
    String body = '',
    String folder = '',
    String kind = 'quick',
    bool pinned = false,
  }) {
    return _undoable('Not kaydedildi', () async {
      final wsId = await activeWorkspaceId();
      final now = DateTime.now();
      await db
          .into(db.notes)
          .insert(
            NotesCompanion.insert(
              id: _uuid.v4(),
              workspaceId: wsId,
              title: title,
              body: Value(body),
              folder: Value(folder),
              kind: Value(kind),
              pinned: Value(pinned),
              updatedAt: Value(now),
              createdAt: Value(now),
            ),
          );
    });
  }

  Future<void> updateNote(
    String id, {
    required String title,
    required String body,
    required String folder,
    required String kind,
    bool? pinned,
  }) {
    return _undoable('Not güncellendi', () async {
      await (db.update(db.notes)..where((n) => n.id.equals(id))).write(
        NotesCompanion(
          title: Value(title),
          body: Value(body),
          folder: Value(folder),
          kind: Value(kind),
          pinned: pinned == null ? const Value.absent() : Value(pinned),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  Future<void> deleteNote(String id) {
    return _undoable('Not silindi', () async {
      await (db.delete(
        db.noteLinks,
      )..where((l) => l.fromNoteId.equals(id) | l.toNoteId.equals(id))).go();
      await (db.delete(db.notes)..where((n) => n.id.equals(id))).go();
    });
  }

  // ── Finans: işlemler, hesaplar, borçlar, birikim ─────────

  Future<void> _applyBalanceDelta(String? accountId, int delta) async {
    if (accountId == null || delta == 0) return;
    await db.customStatement(
      'UPDATE accounts SET balance_minor = balance_minor + ? WHERE id = ?',
      [delta, accountId],
    );
  }

  /// İşlem ilk hesaba yazılır; boş çalışma alanında "Vadesiz hesap" açılır.
  Future<void> addTransaction({
    required String kind,
    required String category,
    required int amountMinor,
    String note = '',
    DateTime? occurredAt,
    String? accountId,
  }) {
    return _undoable(
      kind == 'income' ? 'Gelir kaydedildi' : 'Gider kaydedildi',
      () async {
        final wsId = await activeWorkspaceId();
        final now = occurredAt ?? DateTime.now();
        final accounts =
            await (db.select(db.accounts)
                  ..where((a) => a.workspaceId.equals(wsId))
                  ..orderBy([(a) => OrderingTerm.asc(a.sortOrder)]))
                .get();
        late final String targetId;
        if (accountId != null && accounts.any((a) => a.id == accountId)) {
          targetId = accountId;
        } else if (accounts.isNotEmpty) {
          targetId = accounts.first.id;
        } else {
          targetId = 'a_vadesiz_$wsId';
          await db
              .into(db.accounts)
              .insert(
                AccountsCompanion.insert(
                  id: targetId,
                  workspaceId: wsId,
                  name: 'Vadesiz hesap',
                  balanceMinor: const Value(0),
                ),
              );
        }

        await db
            .into(db.financeTransactions)
            .insert(
              FinanceTransactionsCompanion.insert(
                id: _uuid.v4(),
                workspaceId: wsId,
                accountId: Value(targetId),
                kind: kind,
                category: category,
                amountMinor: amountMinor,
                occurredAt: now,
                note: Value(note),
              ),
            );
        await _applyBalanceDelta(
          targetId,
          kind == 'income' ? amountMinor : -amountMinor,
        );
      },
    );
  }

  Future<void> updateTransaction(
    String id, {
    required String kind,
    required String category,
    required int amountMinor,
    String note = '',
    DateTime? occurredAt,
    String? accountId,
  }) {
    return _undoable('İşlem güncellendi', () async {
      final old = await (db.select(
        db.financeTransactions,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (old == null) return;

      var targetId = accountId ?? old.accountId;
      if (targetId == null) {
        final accounts = await (db.select(
          db.accounts,
        )..orderBy([(a) => OrderingTerm.asc(a.sortOrder)])).get();
        if (accounts.isNotEmpty) {
          targetId = accounts.first.id;
        } else {
          final wsId = await activeWorkspaceId();
          targetId = 'a_vadesiz_$wsId';
          await db
              .into(db.accounts)
              .insert(
                AccountsCompanion.insert(
                  id: targetId,
                  workspaceId: wsId,
                  name: 'Vadesiz hesap',
                  balanceMinor: const Value(0),
                ),
              );
        }
      }

      final oldDelta = old.kind == 'income'
          ? old.amountMinor
          : -old.amountMinor;
      final newDelta = kind == 'income' ? amountMinor : -amountMinor;
      // Eski hesabın bakiyesinden eski etkiyi geri al, yeni hesaba yeni etkiyi ekle.
      await _applyBalanceDelta(old.accountId, -oldDelta);
      await _applyBalanceDelta(targetId, newDelta);

      await (db.update(
        db.financeTransactions,
      )..where((t) => t.id.equals(id))).write(
        FinanceTransactionsCompanion(
          kind: Value(kind),
          category: Value(category),
          amountMinor: Value(amountMinor),
          note: Value(note),
          occurredAt: Value(occurredAt ?? old.occurredAt),
          accountId: Value(targetId),
        ),
      );
    });
  }

  Future<void> deleteTransaction(String id) {
    return _undoable('İşlem silindi', () async {
      final old = await (db.select(
        db.financeTransactions,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (old == null) return;
      final delta = old.kind == 'income' ? old.amountMinor : -old.amountMinor;
      await _applyBalanceDelta(old.accountId, -delta);
      await (db.delete(
        db.financeTransactions,
      )..where((t) => t.id.equals(id))).go();
    });
  }

  Future<void> addAccount({
    required String name,
    String kind = 'checking',
    int balanceMinor = 0,
  }) {
    return _undoable('Hesap eklendi', () async {
      final wsId = await activeWorkspaceId();
      final count = (await db.select(db.accounts).get()).length;
      await db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: _uuid.v4(),
              workspaceId: wsId,
              name: name,
              kind: Value(kind),
              balanceMinor: Value(balanceMinor),
              sortOrder: Value(count),
            ),
          );
    });
  }

  Future<void> updateAccount(
    String id, {
    required String name,
    required String kind,
    required int balanceMinor,
  }) {
    return _undoable('Hesap güncellendi', () async {
      await (db.update(db.accounts)..where((a) => a.id.equals(id))).write(
        AccountsCompanion(
          name: Value(name),
          kind: Value(kind),
          balanceMinor: Value(balanceMinor),
        ),
      );
    });
  }

  Future<void> deleteAccount(String id) {
    return _undoable('Hesap silindi', () async {
      // Hesaba bağlı işlemler silinmez; yalnızca hesap bağlantısı koparılır.
      await (db.update(db.financeTransactions)
            ..where((t) => t.accountId.equals(id)))
          .write(const FinanceTransactionsCompanion(accountId: Value(null)));
      await (db.delete(db.accounts)..where((a) => a.id.equals(id))).go();
    });
  }

  Future<void> addSavingsGoal({
    required String name,
    required int targetMinor,
    int currentMinor = 0,
    DateTime? dueAt,
  }) {
    return _undoable('Birikim hedefi eklendi', () async {
      final wsId = await activeWorkspaceId();
      await db
          .into(db.savingsGoals)
          .insert(
            SavingsGoalsCompanion.insert(
              id: _uuid.v4(),
              workspaceId: wsId,
              name: name,
              targetMinor: targetMinor,
              currentMinor: Value(currentMinor),
              dueAt: Value(dueAt),
            ),
          );
    });
  }

  Future<void> updateSavingsGoal(
    String id, {
    required String name,
    required int targetMinor,
    required int currentMinor,
    DateTime? dueAt,
  }) {
    return _undoable('Birikim hedefi güncellendi', () async {
      await (db.update(db.savingsGoals)..where((g) => g.id.equals(id))).write(
        SavingsGoalsCompanion(
          name: Value(name),
          targetMinor: Value(targetMinor),
          currentMinor: Value(currentMinor),
          dueAt: Value(dueAt),
        ),
      );
    });
  }

  Future<void> deleteSavingsGoal(String id) {
    return _undoable('Birikim hedefi silindi', () async {
      await (db.delete(db.savingsGoals)..where((g) => g.id.equals(id))).go();
    });
  }

  Future<void> addDebt({
    required String name,
    String kind = 'installment',
    required int remainingMinor,
    int installmentMinor = 0,
    int dueDay = 1,
  }) {
    return _undoable('Borç eklendi', () async {
      final wsId = await activeWorkspaceId();
      await db
          .into(db.debts)
          .insert(
            DebtsCompanion.insert(
              id: _uuid.v4(),
              workspaceId: wsId,
              name: name,
              kind: Value(kind),
              remainingMinor: remainingMinor,
              installmentMinor: Value(installmentMinor),
              dueDay: Value(dueDay.clamp(1, 28)),
            ),
          );
    });
  }

  Future<void> updateDebt(
    String id, {
    required String name,
    required String kind,
    required int remainingMinor,
    required int installmentMinor,
    required int dueDay,
  }) {
    return _undoable('Borç güncellendi', () async {
      await (db.update(db.debts)..where((d) => d.id.equals(id))).write(
        DebtsCompanion(
          name: Value(name),
          kind: Value(kind),
          remainingMinor: Value(remainingMinor),
          installmentMinor: Value(installmentMinor),
          dueDay: Value(dueDay.clamp(1, 28)),
        ),
      );
    });
  }

  Future<void> deleteDebt(String id) {
    return _undoable('Borç silindi', () async {
      await (db.delete(db.debts)..where((d) => d.id.equals(id))).go();
    });
  }

  // ── Projeler & kilometre taşları ─────────────────────────

  Future<void> addProject({
    required String name,
    String description = '',
    DateTime? dueAt,
  }) {
    return _undoable('Proje eklendi', () async {
      final wsId = await activeWorkspaceId();
      final count = (await db.select(db.projects).get()).length;
      await db
          .into(db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: _uuid.v4(),
              workspaceId: wsId,
              name: name,
              description: Value(description),
              dueAt: Value(dueAt),
              sortOrder: Value(count),
              updatedAt: Value(DateTime.now()),
            ),
          );
    });
  }

  Future<void> updateProject(
    String id, {
    required String name,
    required String description,
    DateTime? dueAt,
  }) {
    return _undoable('Proje güncellendi', () async {
      await (db.update(db.projects)..where((p) => p.id.equals(id))).write(
        ProjectsCompanion(
          name: Value(name),
          description: Value(description),
          dueAt: Value(dueAt),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  Future<void> setProjectProgress(String id, int progress) {
    return _undoable('İlerleme güncellendi', () async {
      final value = progress.clamp(0, 100);
      await (db.update(db.projects)..where((p) => p.id.equals(id))).write(
        ProjectsCompanion(
          progress: Value(value),
          updatedAt: Value(DateTime.now()),
        ),
      );
      final project = await (db.select(
        db.projects,
      )..where((p) => p.id.equals(id))).getSingleOrNull();
      await _logActivity(
        entityKind: 'project',
        entityId: id,
        action: 'progress',
        summary: '${project?.name ?? 'Proje'} %$value’e ulaştı',
        at: DateTime.now(),
      );
    });
  }

  Future<void> deleteProject(String id) {
    return _undoable('Proje silindi', () async {
      await (db.delete(
        db.milestones,
      )..where((m) => m.projectId.equals(id))).go();
      await (db.update(db.tasks)..where((t) => t.projectId.equals(id))).write(
        const TasksCompanion(projectId: Value(null)),
      );
      await (db.delete(db.projects)..where((p) => p.id.equals(id))).go();
    });
  }

  Future<void> addMilestone(
    String projectId, {
    required String title,
    DateTime? dueAt,
  }) {
    return _undoable('Kilometre taşı eklendi', () async {
      final count = (await (db.select(
        db.milestones,
      )..where((m) => m.projectId.equals(projectId))).get()).length;
      await db
          .into(db.milestones)
          .insert(
            MilestonesCompanion.insert(
              id: _uuid.v4(),
              projectId: projectId,
              title: title,
              dueAt: Value(dueAt),
              sortOrder: Value(count),
            ),
          );
    });
  }

  Future<void> updateMilestone(
    String id, {
    required String title,
    DateTime? dueAt,
  }) {
    return _undoable('Kilometre taşı güncellendi', () async {
      await (db.update(db.milestones)..where((m) => m.id.equals(id))).write(
        MilestonesCompanion(title: Value(title), dueAt: Value(dueAt)),
      );
    });
  }

  Future<void> toggleMilestone(String id, bool done) {
    return _undoable('Kilometre taşı güncellendi', () async {
      await (db.update(db.milestones)..where((m) => m.id.equals(id))).write(
        MilestonesCompanion(done: Value(done)),
      );
    });
  }

  Future<void> deleteMilestone(String id) {
    return _undoable('Kilometre taşı silindi', () async {
      await (db.delete(db.milestones)..where((m) => m.id.equals(id))).go();
    });
  }

  // ── Hedefler ─────────────────────────────────────────────

  Future<void> addGoal(
    String title, {
    String horizon = 'yearly',
    String category = 'personal',
    int progress = 0,
    DateTime? targetDate,
  }) {
    return _undoable('Hedef eklendi', () async {
      final wsId = await activeWorkspaceId();
      await db
          .into(db.goals)
          .insert(
            GoalsCompanion.insert(
              id: _uuid.v4(),
              workspaceId: wsId,
              title: title,
              horizon: Value(horizon),
              category: Value(category),
              progress: Value(progress.clamp(0, 100)),
              targetDate: Value(targetDate),
            ),
          );
    });
  }

  Future<void> updateGoal(
    String id, {
    required String title,
    required String horizon,
    required int progress,
    String? category,
    DateTime? targetDate,
  }) {
    return _undoable('Hedef güncellendi', () async {
      await (db.update(db.goals)..where((g) => g.id.equals(id))).write(
        GoalsCompanion(
          title: Value(title),
          horizon: Value(horizon),
          category: category == null ? const Value.absent() : Value(category),
          progress: Value(progress.clamp(0, 100)),
          targetDate: Value(targetDate),
        ),
      );
    });
  }

  Future<void> deleteGoal(String id) {
    return _undoable('Hedef silindi', () async {
      await (db.update(db.tasks)..where((t) => t.goalId.equals(id))).write(
        const TasksCompanion(goalId: Value(null)),
      );
      await (db.delete(db.goals)..where((g) => g.id.equals(id))).go();
    });
  }

  // ── Dashboard kişiselleştirme ────────────────────────────
  Future<void> setActiveProfile(String profileId) =>
      setSetting('activeProfileId', profileId);

  Future<void> setWidgetSize(String widgetRowId, String size) async {
    await (db.update(db.dashboardWidgets)
          ..where((w) => w.id.equals(widgetRowId)))
        .write(DashboardWidgetsCompanion(size: Value(size)));
  }

  Future<void> setWidgetVisible(String widgetRowId, bool visible) async {
    await (db.update(db.dashboardWidgets)
          ..where((w) => w.id.equals(widgetRowId)))
        .write(DashboardWidgetsCompanion(visible: Value(visible)));
  }

  Future<void> setWidgetVariant(String widgetRowId, String variant) async {
    await (db.update(db.dashboardWidgets)
          ..where((w) => w.id.equals(widgetRowId)))
        .write(DashboardWidgetsCompanion(variant: Value(variant)));
  }

  Future<void> reorderWidgets(List<String> orderedRowIds) async {
    for (var i = 0; i < orderedRowIds.length; i++) {
      await (db.update(db.dashboardWidgets)
            ..where((w) => w.id.equals(orderedRowIds[i])))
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
    await db
        .into(db.activities)
        .insert(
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
