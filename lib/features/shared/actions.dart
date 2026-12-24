import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/repo.dart';

/// Bir veri yazma işlemini çalıştırır, tüm ekranları yeniler ve istenirse kısa
/// bir bildirim gösterir. [undoLabel] verilirse bildirimde "Geri al" düğmesi
/// çıkar ve yalnızca yığının tepesindeki işlem bu etikete sahipse geri alınır.
/// [toast] null ise bildirim gösterilmez (ör. alt sayfa içindeki sessiz
/// güncellemeler).
Future<void> runRepoAction(
  BuildContext context,
  Future<void> Function(Repo repo) action, {
  String? toast,
  String? undoLabel,
  bool pop = false,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final repo = await container.read(repoProvider.future);
  await action(repo);
  container.read(dataVersionProvider.notifier).bump();
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  if (pop) Navigator.of(context).pop();
  if (toast == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(toast),
      duration: Duration(seconds: undoLabel == null ? 2 : 5),
      action: undoLabel == null
          ? null
          : SnackBarAction(
              label: 'Geri al',
              onPressed: () async {
                final undone = await repo.undoLast(expectedLabel: undoLabel);
                if (undone != null) {
                  container.read(dataVersionProvider.notifier).bump();
                }
              },
            ),
    ),
  );
}
