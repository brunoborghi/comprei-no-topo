import 'package:flutter/foundation.dart';

/// O toque na notificação pede a Agenda (0) ou Documentos (1).
class NoticeRouter {
  static final events = ValueNotifier<int?>(null);

  static int? get segment => events.value;

  static void request(String payload) {
    events.value = payload == 'documentos' ? 1 : 0;
  }
}
