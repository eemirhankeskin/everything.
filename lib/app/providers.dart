import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db.dart';
import '../data/repo.dart';
import '../data/seed.dart';

/// Riverpod 3 hataları otomatik yeniden dener; başlangıç hatalarını gizlememek
/// için veri katmanında bu davranışı kapatıyoruz.
Duration? _noRetry(int retryCount, Object error) => null;

/// Tek veritabanı örneği; ilk açılışta demo çalışma alanı tohumlanır.
final databaseProvider = FutureProvider<AppDatabase>((ref) async {
  final db = AppDatabase();
  await seedDemoIfEmpty(db);
  ref.onDispose(db.close);
  return db;
}, retry: _noRetry);

final repoProvider = FutureProvider<Repo>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return Repo(db);
}, retry: _noRetry);

/// Her yazma işleminden sonra artırılır; tüm veri provider'ları buna bakar.
class DataVersion extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final dataVersionProvider = NotifierProvider<DataVersion, int>(DataVersion.new);

final homeDataProvider = FutureProvider<HomeData>((ref) async {
  ref.watch(dataVersionProvider);
  final repo = await ref.watch(repoProvider.future);
  return repo.loadHome();
}, retry: _noRetry);

/// Tema modu (sistem / açık / koyu) — ayarlarda saklanır.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  Future<void> load() async {
    final repo = await ref.read(repoProvider.future);
    final saved = await repo.getSetting('themeMode');
    state = switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    final repo = await ref.read(repoProvider.future);
    await repo.setSetting('themeMode', switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

/// Kısayol: veri değiştiğini bildir.
extension RefreshRef on WidgetRef {
  void refreshAll() => read(dataVersionProvider.notifier).bump();
}
