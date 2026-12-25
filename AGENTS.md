# AGENTS.md — everything. için ajan kılavuzu

Bu dosya, bu depoda çalışan yapay zekâ kodlama ajanları (OpenCode, Codex, Claude Code, Cursor…) içindir.
Kod yazmadan, komut çalıştırmadan veya commit atmadan önce buradaki kuralları oku.

## 1. Proje özeti

- **everything.** — Türkçe, iOS öncelikli (hedef ekran **iPhone 13: 390×844 pt**), tamamen **yerel/çevrimdışı** kişisel yaşam işletim sistemi.
- Modüller: Ana ekran (kişiselleştirilebilir dashboard), Takvim, Alan (Görevler, Notlar, Hedefler, Finans, Projeler, Analiz), Analiz, Profil.
- **Hesap, bulut, telemetri, ağ isteği ve yapay zekâ yoktur.** Brifing/özet cümleleri `InsightsEngine` tarafından kullanıcının kendi verisinden deterministik kurallarla üretilir.
- Arayüz dili **Türkçe**'dir. Para `₺48.200` (tr_TR, kuruşsuz tam lirada), tarih "20 Aralık Pazar", kısa tarih "20 Ara" biçimindedir. Biçimlendirme elle yapılmaz; `lib/domain/format.dart` içindeki `Fmt` kullanılır.

### Teknoloji yığını

| Katman | Seçim |
| --- | --- |
| SDK | Flutter 3.50.3 / Dart 3.14.3 |
| UI | `material_ui` ^1.14.0 + `cupertino_ui` ^1.1.0 (Flutter 3.50'de `flutter/material.dart` deprecated) |
| Durum | Riverpod 3 (`FutureProvider`, `dataVersionProvider` ile yenileme) |
| Yönlendirme | go_router 18 (`StatefulShellRoute.indexedStack`, 5 sekme) |
| Veri | Drift 2.36 (SQLite). Web: `sqlite3.wasm` + IndexedDB (`everything`); mobil/masaüstü: dosya tabanlı SQLite |
| Yedek / dosya | `backup_io*.dart` (koşullu export), `file_picker`, `share_plus`, `path_provider`, `web` |
| Biçimlendirme | `intl` `tr_TR` |

## 2. Altın kurallar

1. **Kullanıcı açıkça onaylamadan `git push` yapma / remote'a hiçbir şey gönderme.** Yerelde commit at, değişiklikleri özetle ve push için onay iste.
2. `material_ui` ve `cupertino_ui` kullan. `package:flutter/material.dart`, `package:flutter/cupertino.dart` ve `dart:ui` importlarından kaçın (Flutter 3.50'de deprecated). Global localizasyonlar `material_ui`/`cupertino_ui`'den gelir; `flutter_localizations`'tan yalnızca gerekliyse `show ...` ile al.
3. Ağ isteği, uzak servis, hesap sistemi, reklam/telemetri veya AI servisi ekleme. Yeni özellikler cihazda ve çevrimdışı çalışmalı.
4. `lib/data/db.dart` şeması (20 tablo, `schemaVersion => 1`) değişmedikçe `schemaVersion`'ı artırma ve Drift kodunu yeniden üretme.
5. `pubspec.yaml` sürümü (`1.0.0+1`) Profil ekranındaki "Sürüm 1.0.0" rozetiyle aynı kalmalıdır. Sürümü değiştirirsen ikisini birlikte güncelle.
6. **Codemagic kullanılmaz** (`codemagic.yaml` bilinçli olarak kaldırıldı). iOS imzasız `.ipa` işi GitHub Actions'tadır: `.github/workflows/ios-unsigned-ipa.yml`.
7. Commit öncesi: `dart format lib test` → `flutter analyze` (0 sorun) → `flutter test` (tümü geçmeli).
8. Türkçe kullanıcı metinlerinde/commit mesajlarında düzgün Türkçe karakter kullan. Dosyalar UTF-8'dir.

## 3. Komutlar

```powershell
flutter pub get
flutter analyze                      # "No issues found!" beklenir
flutter test                         # 45 test (biçim, yedek, repo, analiz, widget)
dart format lib test
flutter build web --release          # çıktı: build\web
python tool\serve.py                 # derlenmiş web'i http://127.0.0.1:8123/ adresinde sunar
```

Yalnız `lib/data/db.dart` değiştiğinde Drift kodunu yeniden üret:

```powershell
dart run build_runner build --delete-conflicting-outputs
```

### Windows'a özgü notlar

- Yerel iOS derlemesi yapılamaz (macOS + Xcode gerekir). Windows'ta hedef Chrome/web önizlemesidir.
- `flutter analyze` PowerShell'de stderr yüzünden kırmızı `NativeCommandError` ve exit code 1 gösterebilir; gerçek sonuç çıktının sonundaki **"No issues found!"** veya **"N issues found"** satırıdır.
- Türkçe karakterlerin bozulmaması için komut çıktısını dosyaya yazıp `Get-Content -Encoding UTF8` ile oku; `Get-Content` varsayılanı bozuk gösterebilir.
- `dart format`, tek satırlık `if (...) return;` ifadelerini iki satıra bölebilir ve `curly_braces_in_flow_control_structures` info'su üretebilir; süslü parantez ekle.
- Web önizlemede iPhone 13 güvenli alanları `?safe=47,34` sorgu parametresiyle taklit edilir (örn. `http://127.0.0.1:8123/?safe=47,34#/home`). Bu yalnız web'dedir; gerçek cihazda değerleri iOS verir.

## 4. Mimari harita

```
lib/
  main.dart
  app/        # app.dart (buildRouter/GoRouter + StatefulShellRoute + EverythingApp), shell.dart (yüzen alt bar / ≥900pt sidebar),
              # providers.dart (databaseProvider, repoProvider, dataVersionProvider, homeDataProvider, themeModeProvider)
  data/       # db.dart (Drift şeması), models.dart (UI modelleri + toJson/fromJson), repo.dart (tüm okuma/yazma/geri al/yedek),
              # seed.dart (demo verisi, clearDemoData, reloadDemoData), backup.dart (DbSnapshot, encode/decode, BackupException),
              # backup_io.dart + backup_io_io.dart (mobil/masaüstü) + backup_io_web.dart (tarayıcı, dart:js_interop)
  domain/     # format.dart (Fmt: money, shortDate, longDate, parseMinor, moneyInput…), insights.dart (InsightsEngine)
  design/     # tokens.dart (renkler, yarıçaplar), theme.dart (AppText, ThemeData), components.dart (GlassCard, Pill, SectionRow,
              # LetterAvatar, GlassTile, showGlassSheet…)
  features/
    home/     # home_screen.dart, home_widgets.dart (görev/etkinlik/alışkanlık/not satırları, _HabitManagerSheet)
    plan/     # plan_screen.dart (Gün/Hafta/Ay/Yıl takvim, gün ajandası)
    workspace/ # workspace_screen.dart (Alan sekmesi, modül ızgarası, arama, _NotesSheet, _GoalsSheet)
    finance/  # finance_screen.dart
    projects/ # projects_screen.dart (_ProjectSheet)
    insights/ # insights_screen.dart
    profile/  # profile_screen.dart (isim, tema, dashboard profilleri, demo yönetimi, Yedekleme kartı)
    shared/   # quick_add.dart (TÜM ekle/düzenle/sil formları), actions.dart (runRepoAction), search_sheet.dart (global arama)
test/         # format_test, backup_test, repo_test, insights_test, widget_test
.github/workflows/  # ci.yml, ios-unsigned-ipa.yml
```

### Tasarım dili

- Palet: buz mavisi arka plan `#EEF1F8 → #F3F6FB → #DEE6F3`, vurgu `#0B6CE1`, kart `#F6F7FB`. Koyu tema token'ları `tokens.dart`'ta.
- Yarıçaplar: kart 26, karo 24, çip 999, nav 40, gün 16, sayfa 30. Yazı tipi Inter / InterDisplay (asset).
- Alt gezinme 5 sekme: **Ana · Takvim · Alan · Analiz · Profil**. Finans ve Projeler, **Alan**'ın alt rotalarıdır; alt bar bu sayfalarda da görünür kalır. Yeni bir ana modül eklemedikçe sekme sayısını değiştirme.
- Yeni ekranlar mevcut `GlassCard`, `Pill`, `SectionRow`, `Pressable`, `AppText.*` bileşenlerini kullanır.
- Alt sayfalar `showGlassSheet` / `useSafeArea` + klavye (`viewInsets`) kaçışıyla açılır; kaydırmalı içeriklerde alt boşluk `118 + padding.bottom`.
- Dokunsal geri bildirim: görev/alışkanlık işaretleme ve sekme geçişinde `HapticFeedback.selectionClick()`.

## 5. Veri katmanı ve geri alma sözleşmeleri

- **Tüm yazmalar `Repo` üzerinden gider** ve `Repo._undoable(etiket, işlem)` ile sarılır. Bu, işlemden önce 20 tablonun `DbSnapshot`'ını bellekteki `_undoStack`'e ekler (en fazla **25 adım**, uygulama kapanınca kaybolur).
- `repo.undoLast({String? expectedLabel})` yalnız yığının en üstündeki etiket `expectedLabel` ile **birebir** eşleşirse geri alır; eşleşmezse `null` döner. `clearUndo()` yığını boşaltır.
- Etiketler: `Görev eklendi/güncellendi/silindi/taşındı`, `Görevler bugüne alındı`, `Etkinlik eklendi/güncellendi/silindi`, `Alışkanlık eklendi/güncellendi/silindi`, `Not kaydedildi/güncellendi/silindi`, `Gelir kaydedildi`, `Gider kaydedildi`, `İşlem güncellendi/silindi`, `Hesap eklendi/güncellendi/silindi`, `Birikim hedefi eklendi/güncellendi/silindi`, `Borç eklendi/güncellendi/silindi`, `Proje eklendi/güncellendi/silindi`, `İlerleme güncellendi`, `Kilometre taşı eklendi/güncellendi/silindi`, `Hedef eklendi/güncellendi/silindi`, `Yedek geri yüklendi`, `Demo verileri temizlendi`, `Demo verileri yüklendi`.
- `setSetting`, `setWidgetSize/Visible/Variant`, `setActiveProfile` gibi tercih yazmaları geri alınabilir değildir (yığına girmez).
- **UI'da yazma `runRepoAction` ile yapılır** (`lib/features/shared/actions.dart`):

  ```dart
  await runRepoAction(context, () => repo.deleteTask(id), toast: 'Görev silindi', undoLabel: 'Görev silindi', pop: true);
  ```

  `repo`'yu `ProviderScope.containerOf(context).read(repoProvider)` ile bulur, `dataVersionProvider`'ı artırır (ekranlar `ref.watch(homeDataProvider)` / `ref.watch(dataVersionProvider)` ile canlı yenilenir), `pop: true` verilmişse önce sayfayı kapatır, ardından `toast` SnackBar'ını `"Geri al"` (`undoLast(expectedLabel: undoLabel)`) düğmesiyle gösterir. `toast: null` sessiz işlem demektir.
- **Formlar:** Tüm ekle/düzenle/sil formları `lib/features/shared/quick_add.dart` içindedir:
  `showQuickAdd`, `showTaskForm(existing:, initialDate:, projectId:)`, `showEventForm(existing:)`, `showNoteForm(existing:)`, `showTransactionForm(existing:)`, `showHabitForm(existing:)`, `showGoalForm(existing:)`, `showProjectForm(existing:)`, `showMilestoneForm(projectId, existing:)`, `showAccountForm(existing:)`, `showSavingsForm(existing:)`, `showDebtForm(existing:)`.
  Her form `_FormWrap` + `_errorWidget` desenini kullanır; `existing != null` ise alanlar önceden dolu açılır ve "Sil" düğmesi ilgili `repo.delete…` çağrısını `runRepoAction(..., undoLabel: '… silindi', pop: true)` ile yapar. Yeni bir alan eklerken hem ekleme hem düzenleme yolunu ve `models.dart` içindeki `toJson`/`fromJson`'ı güncelle.
- **Finans bakiyesi:** İşlem ekleme/güncelleme/silme ve hesap silme `accounts.balance_minor` değerini `Repo._applyBalanceDelta` (ham SQL `UPDATE accounts SET balance_minor = balance_minor + ? WHERE id = ?`) ile düzeltir. Gider bakiyeyi azaltır (`−`), gelir artırır (`+`). Bir işlem güncellenirken önce eski etki geri alınır, sonra yeni etki uygulanır (hesap değiştirmek dahil). Hesap silinince işlemler silinmez, yalnız `accountId` null olur; geri alma hesabı ve bağlantıları geri getirir.
- **Proje silme:** Bağlı görevler silinmez, yalnız `projectId` boşaltılır; görevler `openTasks`/`doneTasks` üzerinden sayılır; geri alma bağlantıyı geri kurar.
- **Notlar** sabitlenenler (pin) önce olacak şekilde sıralanır. **Hedefler** `progress` 0–100 aralığına kırpılır. **Alışkanlıklar** günlük log + haftalık hedef (`targetPerWeek`) ile seri (streak) hesaplar; `toggleHabit(habitId, gün)` aynı gün ikinci kez çağrılırsa işareti kaldırır.
- **Demo verisi:** `seedDemoIfEmpty(db, {clock})` yalnız veritabanı boşsa çalışır; tüm tarihler `clock`'a (varsayılan `DateTime.now()`) göre görecelidir. `repo.clearDemo()` boş bir `ws_main` (+ `prof_daily` widget'ları) bırakır; `repo.reloadDemo()` örnek veriyi geri yükler. İkisi de geri alınabilir.
- **Yedek dosyası:** `{ "format": "everything.backup", "version": 1, "exportedAt": ISO8601, "tables": { 20 tablo } }`. `encodeBackup` / `decodeBackup` (`backup.dart`) doğrular; geçersiz dosyalarda kullanıcıya gösterilebilir Türkçe mesajlı `BackupException` fırlatır. `repo.restoreBackup(jsonText)` geri alınabilirdir (`Yedek geri yüklendi`). Platform G/Ç'si `backup_io.dart` üzerinden koşullu export ile seçilir: web'de Blob indirme + `FileReader` ile dosya okuma, diğer platformlarda `path_provider` (`yedekler/` klasörü) + `share_plus` + `file_picker`.

## 6. Test kalıpları

- Veritabanı testleri: `AppDatabase(NativeDatabase.memory())` (`package:drift/native.dart`), `tearDown` içinde `db.close()`.
- Tarih biçimlendirme kullanan testlerde `setUpAll(() async { await initializeDateFormatting('tr_TR'); });`.
- Boş çalışma alanı gerektiğinde: `await seedDemoIfEmpty(db); final r = Repo(db); await r.clearDemo(); r.clearUndo();`.
- Demo veri testlerinde sabit bir `clock` (örn. `DateTime(2026, 12, 20, 14, 30)`) kullan; `repo.loadHome(clock: ...)` ve `InsightsEngine(home)` buna göre beslenir.
- Widget testleri: `ProviderScope(overrides: [databaseProvider.overrideWith((ref) async => db)], child: const EverythingApp())`; ekran boyutu `tester.view.physicalSize = const Size(390 * 3, 844 * 3); tester.view.devicePixelRatio = 3.0;` ve `addTearDown(tester.view.reset)`. Router global anahtar kullandığı için aynı testte ikinci bir `EverythingApp` pompalamayın; testlerde sayaç/animasyon döngüsü yoktur, birkaç `tester.pump(Duration(milliseconds: 250))` yeterlidir.
- Her yeni `Repo` metodu için test yaz: ekleme, güncelleme, silme, geri alma (`undoLast(expectedLabel: ...)`), yanlış etiketle geri almanın `null` döndüğü durum ve varsa yan etkiler (bakiye, sıralama, bağlantı koparma).
- Yedek testleri geçerli/geçersiz JSON, sürüm/format hataları, geri yükleme + geri alma ve demo temizle/yeniden yükle akışlarını kapsar.

## 7. Git, CI ve yayın

- Depo: `eemirhankeskin/everything.` — **repo adı sondaki noktayı içerir** (`everything..git`), URL ve API çağrılarında buna dikkat et. Varsayılan dal `main`. Depo özeldir; API erişimi kimlik doğrulaması ister.
- `.github/workflows/ci.yml` — `main`'e push ve pull request'te Ubuntu üzerinde `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build web --release`.
- `.github/workflows/ios-unsigned-ipa.yml` — elle (`workflow_dispatch`) veya `v*` etiketi push'unda `macos-26-intel` + Flutter 3.50.3 ile `flutter build ios --release --no-codesign` çalıştırır, `Runner-unsigned.ipa`'yı `everything-unsigned-ipa` adıyla artifact olarak yükler (30 gün). Kullanıcı bunu GitHub → Actions → **iOS imzasız IPA** → Run workflow → Artifacts'tan indirip **Sideloadly** ile iPhone'a kurar. `macos-latest` artık arm64 (Apple Silicon) havuzuna düşer ve Aralık 2026'daki kapasite kısıtında işler 15 dakika içinde runner alamadan iptal edilebiliyor; bu yüzden bilinçli olarak Intel etiketi (`macos-26-intel`, 4 vCPU / 14 GB) kullanılır. macOS runner'ları yine de kuyrukta bekleyebilir; bu bir hata değildir.
- Push politikası için bkz. Altın kural 1.
- Tamamlanan turlar: `42173b0` Milestone 1 (ilk sürüm), `a328c8e` Tur 1 (tam CRUD + geri al + JSON yedek + testler + CI), `071cdf2` (iOS IPA işi Codemagic'ten GitHub Actions'a taşındı).

## 8. Bilinen tuzaklar ve ipuçları

- `flutter analyze` PowerShell'de hata bassa bile gerçek sonuç son satırdadır (bkz. Bölüm 3).
- **Tüm metin dosyaları (özellikle `.gitignore`) UTF-8 olmalı.** Windows editörleri `.gitignore`'u cp1254/ANSI kaydederse `flutter build ios` daha derleme başlamadan `SwiftPackageManagerGitignoreMigration` içinde `FileSystemException: Failed to decode data using encoding 'utf-8'` ile çöker. GitHub Actions'ta bu hata "iOS derlemesi (imzasız)" adımında görünür.
- `dart format lib test` yalnızca biçimlendirir; büyük diff'lerden korkma ama anlamlı değişiklikleri biçimlendirme diff'iyle karıştırma.
- `test/` altındaki test adları Türkçe akışı anlatır; yeni testleri aynı `group/test` düzenine ekle.
- Rotalar `lib/app/app.dart` içindeki `buildRouter()` fonksiyonundadır (`/home`, `/plan`, `/workspace`, `/workspace/finance`, `/workspace/projects`, `/insights`, `/profile`); yeni bir alt rota eklerken `StatefulShellRoute` altındaki ilgili dalın `routes` listesine ekle ki alt bar görünür kalsın.
- Bir ekrana yeni yazma işlemi eklediğinde: `repo` metodu (`_undoable` ile) → `quick_add.dart` formu (varsa) → ekran/sheet (`runRepoAction` ile, canlı `ref.watch`) → `repo_test.dart` testi → gerekirse README güncellemesi.
- README kullanıcıya dönük Türkçe dokümandır; yeni özellik/komut/iş akışı eklediğinde orayı da güncelle.
