import 'package:drift/native.dart';
import 'package:everything/data/db.dart';
import 'package:everything/data/seed.dart';
import 'package:everything/data/repo.dart';
import 'package:everything/domain/insights.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  late AppDatabase db;
  late Repo repo;
  final clock = DateTime(2026, 12, 20, 14, 30);

  setUpAll(() async {
    await initializeDateFormatting('tr_TR');
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await seedDemoIfEmpty(db, clock: clock);
    repo = Repo(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('demo veriyle analiz çıktıları tutarlı', () async {
    final home = await repo.loadHome(clock: clock);
    final engine = InsightsEngine(home);

    final o = engine.overview();
    expect(o.completed + o.remaining, greaterThanOrEqualTo(0));
    expect(o.progress, inInclusiveRange(0, 1));
    expect(o.weekly, inInclusiveRange(0, 1));
    expect(o.monthly, inInclusiveRange(0, 1));
    expect(o.events, home.events.where((e) => e.startAt.day == 20).length);
    expect(o.statusLabel, isNotEmpty);

    final priority = engine.priorityTasks();
    expect(priority, isNotEmpty);
    expect(priority.length, lessThanOrEqualTo(6));
    // Açık görevler, tamamlananlardan önce gelmeli.
    final firstDone = priority.indexWhere((t) => t.done);
    if (firstDone != -1) {
      expect(priority.skip(firstDone).every((t) => t.done), isTrue);
    }

    expect(engine.goalsAverage(), inInclusiveRange(0, 1));
    expect(engine.habitsRatio(), inInclusiveRange(0, 1));
    expect(engine.savingsTargetTotal(), greaterThanOrEqualTo(0));
    expect(engine.topProjects().every((p) => p.progress < 100), isTrue);

    final briefing = engine.briefing();
    expect(briefing.lines, isNotEmpty);
    expect(briefing.lines.length, lessThanOrEqualTo(3));
    expect(briefing.generatedAt, clock);
  });

  test('boş çalışma alanında motor güvenli varsayılanlar döndürür', () async {
    await repo.clearDemo();
    final home = await repo.loadHome(clock: clock);
    final engine = InsightsEngine(home);
    final o = engine.overview();
    expect(o.status, DayStatus.empty);
    expect(o.progress, 0);
    expect(engine.goalsAverage(), 0);
    expect(engine.habitsRatio(), 0);
    expect(engine.priorityTasks(), isEmpty);
    expect(engine.topProjects(), isEmpty);
    expect(engine.nextEventToday(), isNull);
    expect(engine.briefing().lines, isNotEmpty);
  });
}
