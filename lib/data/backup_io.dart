// Platforma göre yedek dosyası kaydetme/okuma uygulaması.
// Web'de tarayıcı indirmesi + dosya seçici, diğer platformlarda dosya sistemi
// ve paylaşım sayfası kullanılır.
export 'backup_io_io.dart' if (dart.library.js_interop) 'backup_io_web.dart';
