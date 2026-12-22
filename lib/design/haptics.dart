import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Dokunsal geri bildirim: yalnızca native (iOS/Android); web'de
/// `navigator.vibrate` çağrısı yapıp konsolu kirletmemesi için atlanır.
void tapHaptic() {
  if (kIsWeb) return;
  HapticFeedback.selectionClick();
}
