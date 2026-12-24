import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'db.g.dart';

// ───────────────────────── Omurga ─────────────────────────

class Workspaces extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get isDemo => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Herhangi iki kaydı birbirine bağlar. Modüller arası ilişkinin tek kaynağı.
class EntityLinks extends Table {
  TextColumn get id => text()();
  TextColumn get fromKind => text()();
  TextColumn get fromId => text()();
  TextColumn get toKind => text()();
  TextColumn get toId => text()();
  TextColumn get relation => text().withDefault(const Constant('related'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Life Timeline'ın tohumu: her önemli işlem buraya bir satır düşer.
class Activities extends Table {
  TextColumn get id => text()();
  TextColumn get entityKind => text()();
  TextColumn get entityId => text()();
  TextColumn get action => text()();
  TextColumn get summary => text()();
  DateTimeColumn get at => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ───────────────────────── Günlük yaşam ─────────────────────────

class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get title => text()();
  TextColumn get notes => text().withDefault(const Constant(''))();

  /// 0 yapılacak · 1 devam ediyor · 2 tamamlandı
  IntColumn get status => integer().withDefault(const Constant(0))();

  /// 0 düşük · 1 orta · 2 yüksek
  IntColumn get priority => integer().withDefault(const Constant(1))();
  DateTimeColumn get dueAt => dateTime().nullable()();
  DateTimeColumn get startAt => dateTime().nullable()();
  IntColumn get estimateMin => integer().nullable()();
  TextColumn get projectId => text().nullable()();
  TextColumn get goalId => text().nullable()();
  TextColumn get parentId => text().nullable()();
  TextColumn get recurrence => text().nullable()();
  DateTimeColumn get doneAt => dateTime().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class CalendarEvents extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get title => text()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get startAt => dateTime()();
  DateTimeColumn get endAt => dateTime()();
  BoolColumn get allDay => boolean().withDefault(const Constant(false))();

  /// work · person · health · finance · project · other
  TextColumn get kind => text().withDefault(const Constant('other'))();
  TextColumn get location => text().withDefault(const Constant(''))();
  TextColumn get contactId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class Habits extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get name => text()();
  TextColumn get icon => text().withDefault(const Constant('check'))();
  IntColumn get color => integer().withDefault(const Constant(0))();

  /// daily · weekly
  TextColumn get cadence => text().withDefault(const Constant('daily'))();
  IntColumn get targetPerWeek => integer().withDefault(const Constant(7))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class HabitLogs extends Table {
  TextColumn get id => text()();
  TextColumn get habitId => text()();

  /// yyyy-MM-dd
  TextColumn get day => text()();
  BoolColumn get done => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class Notes extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get title => text()();
  TextColumn get body => text().withDefault(const Constant(''))();
  TextColumn get folder => text().withDefault(const Constant(''))();

  /// quick · doc · journal · idea · meeting · research
  TextColumn get kind => text().withDefault(const Constant('quick'))();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class NoteLinks extends Table {
  TextColumn get fromNoteId => text()();
  TextColumn get toNoteId => text()();

  @override
  Set<Column> get primaryKey => {fromNoteId, toNoteId};
}

// ───────────────────────── Finans ─────────────────────────

class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();

  /// checking · cash · gold · investment · savings
  TextColumn get kind => text().withDefault(const Constant('checking'))();
  TextColumn get name => text()();
  IntColumn get balanceMinor => integer().withDefault(const Constant(0))();
  TextColumn get currency => text().withDefault(const Constant('TRY'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class FinanceTransactions extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get accountId => text().nullable()();

  /// income · expense
  TextColumn get kind => text()();
  TextColumn get category => text()();
  IntColumn get amountMinor => integer()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get projectId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class SavingsGoals extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get name => text()();
  IntColumn get targetMinor => integer()();
  IntColumn get currentMinor => integer().withDefault(const Constant(0))();
  DateTimeColumn get dueAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class Debts extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get name => text()();

  /// credit_card · loan · installment · personal
  TextColumn get kind => text().withDefault(const Constant('installment'))();
  IntColumn get remainingMinor => integer()();
  IntColumn get installmentMinor => integer().withDefault(const Constant(0))();
  IntColumn get dueDay => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

// ───────────────────────── Projeler & hedefler ─────────────────────────

class Projects extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get progress => integer().withDefault(const Constant(0))();
  DateTimeColumn get dueAt => dateTime().nullable()();
  IntColumn get color => integer().withDefault(const Constant(0))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class Milestones extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text()();
  TextColumn get title => text()();
  DateTimeColumn get dueAt => dateTime().nullable()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Goals extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get title => text()();

  /// daily · weekly · monthly · yearly · three_year · five_year
  TextColumn get horizon => text().withDefault(const Constant('yearly'))();
  TextColumn get category => text().withDefault(const Constant('personal'))();
  IntColumn get progress => integer().withDefault(const Constant(0))();
  IntColumn get targetValue => integer().nullable()();
  IntColumn get currentValue => integer().nullable()();
  DateTimeColumn get startAt => dateTime().nullable()();
  DateTimeColumn get targetDate => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class Contacts extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get name => text()();

  /// family · friend · work · partner · client · education · other
  TextColumn get relation => text().withDefault(const Constant('other'))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get email => text().withDefault(const Constant(''))();
  DateTimeColumn get birthday => dateTime().nullable()();
  DateTimeColumn get lastContactAt => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

// ───────────────────────── Dashboard kişiselleştirme ─────────────────────────

class DashboardProfiles extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get icon => text().withDefault(const Constant('sparkle'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class DashboardWidgets extends Table {
  TextColumn get id => text()();
  TextColumn get profileId => text()();
  TextColumn get widgetId => text()();
  IntColumn get position => integer().withDefault(const Constant(0))();

  /// small · wide · tall · large
  TextColumn get size => text().withDefault(const Constant('wide'))();
  TextColumn get variant => text().withDefault(const Constant(''))();
  BoolColumn get visible => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Workspaces,
    AppSettings,
    EntityLinks,
    Activities,
    Tasks,
    CalendarEvents,
    Habits,
    HabitLogs,
    Notes,
    NoteLinks,
    Accounts,
    FinanceTransactions,
    SavingsGoals,
    Debts,
    Projects,
    Milestones,
    Goals,
    Contacts,
    DashboardProfiles,
    DashboardWidgets,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _open() {
    return driftDatabase(
      name: 'everything',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }
}
