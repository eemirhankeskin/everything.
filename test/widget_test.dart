import 'package:drift/native.dart';
import 'package:everything/app/app.dart';
import 'package:everything/app/providers.dart';
import 'package:everything/data/db.dart';
import 'package:everything/data/seed.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR');
  });

  Future<void> pumpApp(WidgetTester tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedDemoIfEmpty(db);
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWith((ref) async => db)],
        child: const EverythingApp(),
      ),
    );
    // Veri yüklemesi ve ilk kareler için birkaç kez pompalama yeterli;
    // uygulamada sonsuz animasyon döngüsü yok.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  testWidgets('uygulama açılır, ana ekran ve alt gezinme görünür', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await pumpApp(tester);

    expect(find.byType(EverythingApp), findsOneWidget);
    // Alt gezinme sekmeleri
    for (final label in ['Ana', 'Takvim', 'Alan', 'Analiz', 'Profil']) {
      expect(
        find.text(label),
        findsWidgets,
        reason: '$label sekmesi görünmeli',
      );
    }
    // Demo rozeti ana ekranda görünür
    expect(find.text('Demo'), findsWidgets);
    // Selamlama başlıklardan biri
    final hasGreeting = [
      'Günaydın',
      'İyi günler',
      'İyi akşamlar',
      'İyi geceler',
    ].any((g) => find.textContaining(g).evaluate().isNotEmpty);
    expect(hasGreeting, isTrue);
  });

  testWidgets('Profil sekmesinde yedekleme kartı ve sürüm görünür', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await pumpApp(tester);

    await tester.tap(find.text('Profil').last);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }

    expect(find.text('Profil'), findsWidgets);
    expect(find.text('Görünüm'), findsOneWidget);
    // Aşağıdaki kartlara kaydır
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -900),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Yedekleme'), findsOneWidget);
    expect(find.text('Yedeği indir'), findsOneWidget);
    expect(find.text('Yedekten geri yükle'), findsOneWidget);
  });
}
