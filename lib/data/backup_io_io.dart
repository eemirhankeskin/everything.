import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Yedeği uygulamanın belgeler klasöründeki `yedekler` dizinine yazar ve
/// paylaşım sayfasını açar. Kaydedilen dosyanın yolunu döndürür.
Future<String?> saveBackup(String json, String fileName) async {
  final dir = await getApplicationDocumentsDirectory();
  final backupDir = Directory('${dir.path}${Platform.pathSeparator}yedekler');
  if (!await backupDir.exists()) {
    await backupDir.create(recursive: true);
  }
  final file = File('${backupDir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsString(json, flush: true);
  try {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'everything. yedeği',
      ),
    );
  } catch (_) {
    // Paylaşım sayfası açılamazsa dosya yine de yedekler klasöründe kalır.
  }
  return file.path;
}

/// Kullanıcının seçtiği JSON yedeğinin içeriğini döndürür; iptal edilirse null.
Future<String?> pickBackup() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['json'],
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  return utf8.decode(bytes);
}
