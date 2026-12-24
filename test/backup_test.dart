import 'dart:convert';

import 'package:drift/native.dart';
import 'package:everything/data/backup.dart';
import 'package:everything/data/db.dart';
import 'package:everything/data/repo.dart';
import 'package:everything/data/seed.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late Repo repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await seedDemoIfEmpty(db);
    repo = Repo(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('yedek biçimi', () {
    test('exportBackup geçerli JSON ve beklenen üst alanları üretir', () async {
      final json = await repo.exportBackup();
      final map = jsonDecode(json) as Map<String, dynamic>;
      expect(map['format'], kBackupFormat);
      expect(map['version'], kBackupVersion);
      expect(map['exportedAt'], isA<String>());
      expect(map['tables'], isA<Map<String, dynamic>>());
    });

    test('decodeBackup tüm tabloları geri okur', () async {
      final json = await repo.exportBackup();
      final snapshot = decodeBackup(json);
      expect(snapshot.workspaces, isNotEmpty);
      expect(snapshot.tasks.length, greaterThan(0));
      expect(snapshot.notes.length, greaterThan(0));
      expect(snapshot.summaryText, contains('görev'));
    });

    test('geçersiz yedekler BackupException fırlatır', () {
      expect(() => decodeBackup('bozuk json'), throwsA(isA<BackupException>()));
      expect(() => decodeBackup('{}'), throwsA(isA<BackupException>()));
      expect(
        () => decodeBackup(
          jsonEncode({'format': 'baska', 'version': 1, 'tables': {}}),
        ),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => decodeBackup(
          jsonEncode({'format': kBackupFormat, 'version': 99, 'tables': {}}),
        ),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => decodeBackup(jsonEncode({'format': kBackupFormat, 'version': 1})),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => decodeBackup(
          jsonEncode({'format': kBackupFormat, 'version': 1, 'tables': {}}),
        ),
        throwsA(isA<BackupException>()),
      );
    });

    test('yedek gidiş-dönüşü veriyi korur', () async {
      final json = await repo.exportBackup();
      final before = await repo.loadHome();
      final beforeTasks = before.tasks.map((t) => t.title).toSet();

      // Veriyi değiştir: önce yeni görev ekle, sonra başka bir yedeğe dön.
      await repo.addTask(title: 'Yedekten sonra eklenen');
      await repo.restoreBackup(json);
      final after = await repo.loadHome();
      expect(after.tasks.map((t) => t.title).toSet(), beforeTasks);
      expect(
        after.tasks.map((t) => t.title),
        isNot(contains('Yedekten sonra eklenen')),
      );
    });

    test('restoreBackup geri alınabilir', () async {
      final json = await repo.exportBackup();
      await repo.addTask(title: 'Kalıcı olmayan');
      await repo.restoreBackup(json);
      expect(
        (await repo.loadHome()).tasks.map((t) => t.title),
        isNot(contains('Kalıcı olmayan')),
      );

      final undone = await repo.undoLast(expectedLabel: 'Yedek geri yüklendi');
      expect(undone, 'Yedek geri yüklendi');
      expect(
        (await repo.loadHome()).tasks.map((t) => t.title),
        contains('Kalıcı olmayan'),
      );
    });
  });

  group('demo temizleme', () {
    test(
      'clearDemo boş kişisel çalışma alanı bırakır ve geri alınabilir',
      () async {
        await repo.clearDemo();
        final empty = await repo.loadHome();
        expect(empty.isDemo, isFalse);
        expect(empty.tasks, isEmpty);
        expect(empty.notes, isEmpty);
        expect(empty.workspace.name, isNotEmpty);

        final undone = await repo.undoLast(
          expectedLabel: 'Demo verileri temizlendi',
        );
        expect(undone, 'Demo verileri temizlendi');
        final restored = await repo.loadHome();
        expect(restored.isDemo, isTrue);
        expect(restored.tasks, isNotEmpty);
      },
    );

    test('reloadDemo yeniden demo verisi yükler', () async {
      await repo.clearDemo();
      await repo.reloadDemo();
      expect((await repo.loadHome()).isDemo, isTrue);
    });
  });
}
