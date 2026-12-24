import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Yedeği tarayıcıda dosya olarak indirir.
Future<String?> saveBackup(String json, String fileName) async {
  final bytes = Uint8List.fromList(utf8.encode(json));
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/json;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = fileName;
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
  return fileName;
}

/// Dosya seçici açar ve seçilen JSON yedeğinin içeriğini döndürür.
Future<String?> pickBackup() {
  final completer = Completer<String?>();
  final input = web.document.createElement('input') as web.HTMLInputElement
    ..type = 'file'
    ..accept = '.json,application/json';
  input.onchange = ((web.Event _) {
    final files = input.files;
    if (files == null || files.length == 0) {
      input.remove();
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files.item(0);
    if (file == null) {
      input.remove();
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final reader = web.FileReader();
    reader.onload = ((web.Event _) {
      final result = reader.result;
      input.remove();
      if (completer.isCompleted) return;
      if (result.isA<JSString>()) {
        completer.complete((result as JSString).toDart);
      } else {
        completer.complete(null);
      }
    }).toJS;
    reader.onerror = ((web.Event _) {
      input.remove();
      if (!completer.isCompleted) completer.complete(null);
    }).toJS;
    reader.readAsText(file);
  }).toJS;
  web.document.body?.appendChild(input);
  input.click();
  return completer.future;
}
