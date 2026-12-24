import 'dart:convert';

import 'db.dart';

/// Yedek dosyası biçim imzası ve sürümü.
const kBackupFormat = 'everything.backup';
const kBackupVersion = 1;

/// Yedek dosyası okunamadığında fırlatılan, kullanıcıya gösterilebilir hata.
class BackupException implements Exception {
  const BackupException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Veritabanının tüm tablolarının bellekteki kopyası.
/// Hem geri al (undo) anlık görüntüsü hem de JSON yedeği için kullanılır.
class DbSnapshot {
  DbSnapshot({
    required this.workspaces,
    required this.appSettings,
    required this.entityLinks,
    required this.activities,
    required this.tasks,
    required this.calendarEvents,
    required this.habits,
    required this.habitLogs,
    required this.notes,
    required this.noteLinks,
    required this.accounts,
    required this.financeTransactions,
    required this.savingsGoals,
    required this.debts,
    required this.projects,
    required this.milestones,
    required this.goals,
    required this.contacts,
    required this.dashboardProfiles,
    required this.dashboardWidgets,
  });

  factory DbSnapshot.fromJson(Map<String, dynamic> json) {
    List<T> read<T>(String key, T Function(Map<String, dynamic>) parse) {
      final raw = json[key];
      if (raw is! List) return <T>[];
      return raw
          .whereType<Map>()
          .map((e) => parse(Map<String, dynamic>.from(e)))
          .toList();
    }

    return DbSnapshot(
      workspaces: read('workspaces', Workspace.fromJson),
      appSettings: read('appSettings', AppSetting.fromJson),
      entityLinks: read('entityLinks', EntityLink.fromJson),
      activities: read('activities', Activity.fromJson),
      tasks: read('tasks', Task.fromJson),
      calendarEvents: read('calendarEvents', CalendarEvent.fromJson),
      habits: read('habits', Habit.fromJson),
      habitLogs: read('habitLogs', HabitLog.fromJson),
      notes: read('notes', Note.fromJson),
      noteLinks: read('noteLinks', NoteLink.fromJson),
      accounts: read('accounts', Account.fromJson),
      financeTransactions: read(
        'financeTransactions',
        FinanceTransaction.fromJson,
      ),
      savingsGoals: read('savingsGoals', SavingsGoal.fromJson),
      debts: read('debts', Debt.fromJson),
      projects: read('projects', Project.fromJson),
      milestones: read('milestones', Milestone.fromJson),
      goals: read('goals', Goal.fromJson),
      contacts: read('contacts', Contact.fromJson),
      dashboardProfiles: read('dashboardProfiles', DashboardProfile.fromJson),
      dashboardWidgets: read('dashboardWidgets', DashboardWidget.fromJson),
    );
  }

  final List<Workspace> workspaces;
  final List<AppSetting> appSettings;
  final List<EntityLink> entityLinks;
  final List<Activity> activities;
  final List<Task> tasks;
  final List<CalendarEvent> calendarEvents;
  final List<Habit> habits;
  final List<HabitLog> habitLogs;
  final List<Note> notes;
  final List<NoteLink> noteLinks;
  final List<Account> accounts;
  final List<FinanceTransaction> financeTransactions;
  final List<SavingsGoal> savingsGoals;
  final List<Debt> debts;
  final List<Project> projects;
  final List<Milestone> milestones;
  final List<Goal> goals;
  final List<Contact> contacts;
  final List<DashboardProfile> dashboardProfiles;
  final List<DashboardWidget> dashboardWidgets;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'workspaces': workspaces.map((r) => r.toJson()).toList(),
    'appSettings': appSettings.map((r) => r.toJson()).toList(),
    'entityLinks': entityLinks.map((r) => r.toJson()).toList(),
    'activities': activities.map((r) => r.toJson()).toList(),
    'tasks': tasks.map((r) => r.toJson()).toList(),
    'calendarEvents': calendarEvents.map((r) => r.toJson()).toList(),
    'habits': habits.map((r) => r.toJson()).toList(),
    'habitLogs': habitLogs.map((r) => r.toJson()).toList(),
    'notes': notes.map((r) => r.toJson()).toList(),
    'noteLinks': noteLinks.map((r) => r.toJson()).toList(),
    'accounts': accounts.map((r) => r.toJson()).toList(),
    'financeTransactions': financeTransactions.map((r) => r.toJson()).toList(),
    'savingsGoals': savingsGoals.map((r) => r.toJson()).toList(),
    'debts': debts.map((r) => r.toJson()).toList(),
    'projects': projects.map((r) => r.toJson()).toList(),
    'milestones': milestones.map((r) => r.toJson()).toList(),
    'goals': goals.map((r) => r.toJson()).toList(),
    'contacts': contacts.map((r) => r.toJson()).toList(),
    'dashboardProfiles': dashboardProfiles.map((r) => r.toJson()).toList(),
    'dashboardWidgets': dashboardWidgets.map((r) => r.toJson()).toList(),
  };

  /// Onay ekranında gösterilecek "3 görev · 8 not · …" özeti.
  Map<String, int> get summary => {
    'görev': tasks.length,
    'etkinlik': calendarEvents.length,
    'not': notes.length,
    'alışkanlık': habits.length,
    'işlem': financeTransactions.length,
    'hesap': accounts.length,
    'birikim hedefi': savingsGoals.length,
    'borç': debts.length,
    'proje': projects.length,
    'hedef': goals.length,
    'kişi': contacts.length,
  };

  String get summaryText {
    final parts = <String>[];
    summary.forEach((label, count) {
      if (count > 0) parts.add('$count $label');
    });
    return parts.isEmpty ? 'boş veri' : parts.join(' · ');
  }
}

/// Veritabanındaki tüm tabloları okur.
Future<DbSnapshot> readDbSnapshot(AppDatabase db) async {
  return DbSnapshot(
    workspaces: await db.select(db.workspaces).get(),
    appSettings: await db.select(db.appSettings).get(),
    entityLinks: await db.select(db.entityLinks).get(),
    activities: await db.select(db.activities).get(),
    tasks: await db.select(db.tasks).get(),
    calendarEvents: await db.select(db.calendarEvents).get(),
    habits: await db.select(db.habits).get(),
    habitLogs: await db.select(db.habitLogs).get(),
    notes: await db.select(db.notes).get(),
    noteLinks: await db.select(db.noteLinks).get(),
    accounts: await db.select(db.accounts).get(),
    financeTransactions: await db.select(db.financeTransactions).get(),
    savingsGoals: await db.select(db.savingsGoals).get(),
    debts: await db.select(db.debts).get(),
    projects: await db.select(db.projects).get(),
    milestones: await db.select(db.milestones).get(),
    goals: await db.select(db.goals).get(),
    contacts: await db.select(db.contacts).get(),
    dashboardProfiles: await db.select(db.dashboardProfiles).get(),
    dashboardWidgets: await db.select(db.dashboardWidgets).get(),
  );
}

/// Anlık görüntüyü JSON yedeğine çevirir.
String encodeBackup(DbSnapshot snapshot, {DateTime? clock}) {
  return const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
    'format': kBackupFormat,
    'version': kBackupVersion,
    'exportedAt': (clock ?? DateTime.now()).toIso8601String(),
    'tables': snapshot.toJson(),
  });
}

/// Tüm veritabanını JSON yedeği olarak döndürür.
Future<String> exportBackupJson(AppDatabase db, {DateTime? clock}) async {
  return encodeBackup(await readDbSnapshot(db), clock: clock);
}

/// JSON yedeğini çözer ve doğrular; geçersizse [BackupException] fırlatır.
DbSnapshot decodeBackup(String jsonText) {
  final Object? raw;
  try {
    raw = jsonDecode(jsonText);
  } catch (_) {
    throw const BackupException('Dosya geçerli bir JSON değil.');
  }
  if (raw is! Map<String, dynamic> || raw['format'] != kBackupFormat) {
    throw const BackupException('Bu dosya everything. yedeği değil.');
  }
  final version = raw['version'];
  if (version is! int || version < 1 || version > kBackupVersion) {
    throw const BackupException(
      'Yedek sürümü bu uygulama tarafından desteklenmiyor.',
    );
  }
  final tables = raw['tables'];
  if (tables is! Map<String, dynamic>) {
    throw const BackupException('Yedek içeriği eksik.');
  }
  try {
    final snapshot = DbSnapshot.fromJson(tables);
    if (snapshot.workspaces.isEmpty) {
      throw const BackupException('Yedekte çalışma alanı bulunamadı.');
    }
    return snapshot;
  } on BackupException {
    rethrow;
  } catch (_) {
    throw const BackupException(
      'Yedek içeriği okunamadı; dosya bozuk olabilir.',
    );
  }
}
