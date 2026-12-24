# everything.

**Kişisel Yaşam İşletim Sistemi** — Türkçe, iOS öncelikli, tamamen yerel çalışan (offline, hesapsız, yapay zekâsız) Flutter uygulaması.

Tek uygulamada günlük planlama, görevler, takvim, alışkanlıklar, notlar, finans, projeler ve hedefler. Tüm veriler cihazda kalır.

## Özellikler (Milestone 1)

- **Ana** — tarih/selamlama başlığı, arama, bildirim merkezi, **Günün özeti**, **Günüm** (yaklaşan etkinlikler; dokununca düzenle/sil), **Öncelikli görevler** (tamamlananlar en alta iner), **Yaşam özeti**, **Alışkanlıklar** (tek dokunuş + haftalık noktalar; "Düzenle" ile yönet), **Projeler**, **Yaklaşanlar**, **Günlük brifing** (kural tabanlı `InsightsEngine`), **Son notlar** (dokununca not editörü açılır).
- **Takvim** — Gün / Hafta / Ay / Yıl görünümleri, hafta şeridi, "Bugün", gecikmiş görevleri "Bugüne al" kartı (geri alınabilir); gün ajandasındaki etkinlik ve görevlere dokununca düzenleme/silme.
- **Alan** — tüm modüller tek ızgarada (Görevler, Takvim, Alışkanlıklar, Notlar, Finans, Projeler, Hedefler, Analiz) + satır içi arama; **Notlar** (başlık, içerik, klasör, sabitleme) ve **Hedefler** (ufuk, kategori, ilerleme kaydırıcısı, hedef tarih) oluşturma/düzenleme/silme; **Finans** ve **Projeler** bu sekmenin alt sayfalarıdır (alt bar görünür kalır).
- **Finans** — net servet, gelir/gider grafiği, hesaplar (ekle/düzenle/sil), işlemler (gelir/gider ekle, düzenle, sil; hesap bakiyesi otomatik düzeltilir), borçlar ve yaklaşan ödemeler, birikim hedefleri.
- **Projeler** — proje ekle/düzenle/sil, ilerleme kaydırıcısı, kilometre taşları (ekle, tamamla, düzenle, sil) ve projeye bağlı görevler.
- **Analiz** — günlük/haftalık/aylık tamamlama oranları, brifing, istatistikler, aylık değerlendirme, hedef ilerlemeleri, alışkanlık performansı.
- **Profil** — isim, tema (Sistem / Açık / Koyu), 4 dashboard profili (Günlük, İş, Finans, Kişisel), modül yol haritası, demo verisi yönetimi (temizle / yeniden yükle — ikisi de geri alınabilir), **yedekleme** (JSON indir / yedekten geri yükle).
- **Hızlı ekle** — Görev, Etkinlik, Not, Gelir/Gider, Alışkanlık formları; her kayıt ilgili modüle anında yansır. Tüm formlar düzenleme ve silme destekler.
- **Geri al** — her yazma işlemi (ekleme, güncelleme, silme, işaretleme, taşıma, yedek geri yükleme, demo temizleme) oturum boyunca bellekte tutulan anlık görüntülerle geri alınabilir; silme bildirimlerinde "Geri al" düğmesi çıkar (en fazla 25 adım).
- **Dashboard kişiselleştirme** — bileşenleri sürükleyerek sırala, göz ile gizle, boyut seç (bileşene göre geniş / uzun / büyük; dar ekranda hepsi tek sütun).
- **Global arama** — görev, not, etkinlik, proje, hedef ve hesaplarda gruplu sonuçlar.

## Teknoloji

| Katman | Seçim |
| --- | --- |
| UI | Flutter 3.50 / Dart 3.14, `material_ui` + `cupertino_ui`, Inter + InterDisplay |
| Durum | Riverpod 3 (`FutureProvider`, `dataVersionProvider` ile yenileme) |
| Yönlendirme | go_router 18 (`StatefulShellRoute.indexedStack`, 5 sekme) |
| Veri | Drift 2 (SQLite) — web'de `sqlite3.wasm` + IndexedDB (`everything`), mobilde dosya tabanlı SQLite |
| Biçimlendirme | intl, `tr_TR` — para `₺48.200`, tarih "20 Aralık Pazar" |

## Mimari

```
lib/
  app/        # router, kabuk (yüzen alt bar / cam sidebar), tema modu, provider'lar
  data/       # Drift şeması (db.dart), modeller, sorgular/mutasyonlar/geri al (repo.dart), demo verisi (seed.dart), JSON yedek (backup.dart, backup_io*.dart)
  domain/     # InsightsEngine (özet, brifing, öncelik sıralaması), Türkçe biçimlendiriciler
  design/     # renk token'ları, tipografi, ortak bileşenler (GlassCard, Pill, showGlassSheet…)
  features/   # home, plan, workspace, finance, projects, insights, profile, shared (quick_add, actions, search_sheet)
test/         # biçim, yedek, repo (CRUD/geri al/bakiye), analiz motoru, widget testleri
```

- **Tasarım dili**: buz mavisi palet (`#EEF1F8 → #F3F6FB → #DEE6F3`), vurgu `#0B6CE1`, kart `#F6F7FB`; köşe yarıçapları kart 26 / karo 24 / çip 999 / nav 40 / gün 16 / sayfa 30. **iPhone 13 hedefi: 390×844 pt**, çentik üst 47 pt / ev göstergesi alt 34 pt güvenli alan.
- **Yerel öncelik**: ağ çağrısı, hesap, telemetri ve AI yoktur. Brifing cümleleri kullanıcının kendi verisinden deterministik kurallarla üretilir.
- **Demo çalışma alanı**: ilk açılışta "Demo" rozetiyle örnek veri yüklenir (tarihler yükleme anına göre görecelidir). Profil → "Demo verisini temizle" ile boş çalışma alanına geçilir, "Örnek verileri yeniden yükle" ile geri gelir.

## Çalıştırma

```powershell
cd everything
flutter pub get
flutter run -d chrome            # Chrome'da yerel önizleme (geliştirme sunucusu)
flutter build web                # build\web çıktısı
python tool\serve.py             # derlenmiş sürümü önbelleksiz sun: http://127.0.0.1:8123/
```

Şema değiştiğinde Drift kodunu yeniden üretmek için:

```powershell
dart run build_runner build --delete-conflicting-outputs
```

### Test ve CI

```powershell
flutter analyze                  # sıfır uyarı
flutter test                     # 45 test: biçim, yedek, repo CRUD/geri al/bakiye, analiz, widget
```

GitHub Actions (`.github/workflows/ci.yml`) her `main` push'unda ve pull request'te `flutter analyze`, `flutter test` ve `flutter build web --release` çalıştırır.

### iOS notu

Proje iOS için hazırdır (`ios/`). Derleme ve imzalama için macOS + Xcode gerekir; Windows'ta web hedefiyle önizleme yapılır. `.github/workflows/ios-unsigned-ipa.yml` iş akışı GitHub Actions'ta (`macos-26-intel`) `flutter build ios --release --no-codesign` ile imzasız derleme yapıp `Runner-unsigned.ipa` dosyasını **everything-unsigned-ipa** adıyla artifact olarak yükler. Actions → **iOS imzasız IPA** → ilgili çalıştırma → Artifacts bölümünden indirilen `.ipa`, Sideloadly ile Apple ID'ni kullanarak cihaza kurulabilir. İş akışı elle ("Run workflow") veya `v*` etiketi push edilerek tetiklenir.

### Yedekleme

Profil → **Yedekleme** kartı:

- **Yedeği indir** — tüm veritabanı `everything-yedek-YYYYAAGG-SSDD.json` dosyasına yazılır (`format: "everything.backup"`, `version: 1`, `tables` altında 20 tablo). Web'de tarayıcı indirmesi, mobilde belgeler klasöründeki `yedekler/` dizini + paylaşım sayfası kullanılır.
- **Yedekten geri yükle** — JSON dosyası seçilir, içerik doğrulanır ve özet önizlemesi gösterilir; onaylanınca mevcut verilerin yerine yazılır. Geri yükleme geri alınabilir ("Geri al" bildirimi). Geçersiz dosyalar Türkçe hata mesajıyla reddedilir.

### iPhone 13 uyumluluğu

- **Hedef ekran**: 390×844 pt (iPhone 13 / 13 Pro / 14), portrait. `Info.plist` iPhone'da yalnızca dikey yönelime izin verir; iPad tüm yönlerde kalır (≥900 pt'de sidebar düzeni).
- **Güvenli alanlar**: üstte `SafeArea` (çentik 47 pt), yüzen alt bar `10 + padding.bottom` (ev göstergesi 34 pt), kaydırma içerikleri `118 + padding.bottom` alt boşluk; alt sayfalar `useSafeArea` + klavye (`viewInsets`) kaçışı (klavye payı yalnızca dıştaki `showGlassSheet` katmanında bir kez uygulanır).
- **Durum çubuğu**: açık temada koyu, koyu temada açık ikonlar (`AnnotatedRegion<SystemUiOverlayStyle>`), açılış ekranı arka planı sistem temasına göre `LaunchBackground` renk seti.
- **Dokunsal geri bildirim**: görev/alışkanlık işaretleme ve sekme geçişinde `HapticFeedback.selectionClick()` (iOS'ta hafif titreşim, web'de etkisiz).
- **Uygulama simgesi**: iOS `AppIcon` seti ve web/PWA simgeleri buz mavisi "e." logosuyla güncellendi (`python tool\make_icons.py`, Pillow gerektirir). Web manifest ve `<title>` "everything." / `tr` olarak ayarlandı.
- **Minimum sürüm**: iOS 15.0 (`IPHONEOS_DEPLOYMENT_TARGET`), evrensel uygulama (`1,2`).
- **Web önizlemede güvenli alan taklidi**: `http://127.0.0.1:8123/?safe=47,34#/home` — `safe=üst,alt` sorgu parametresi yalnızca web'de MediaQuery güvenli alanlarını artırır; gerçek cihazda bu değerleri iOS verir. `?safe` verilmezse web'de tarayıcının kendi güvenli alanları (`viewport-fit=cover`) geçerlidir.

## Veri saklama

- Web: IndexedDB (`everything` veritabanı, `blocks` ve `files` depoları) üzerinde Drift WASM.
- Mobil/masaüstü: uygulama belgeleri klasöründe SQLite dosyası.

## Yol haritası

- Kişiler, Sağlık, Eğitim modülleri
- Komut paleti (⌘K) ve FTS5 ile tam metin arama
- Yerel bildirimler ve tekrarlayan kayıtlar
- GitHub Actions imzasız `.ipa` hattının ilk çalıştırması ve iPhone 13'te gerçek cihaz doğrulaması
