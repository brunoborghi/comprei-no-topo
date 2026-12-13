import 'package:flutter/services.dart';

typedef NoticeOpened = void Function(String payload);

class CntNotices {
  static const _channel = MethodChannel('cnt_notices');
  static NoticeOpened? onOpened;

  static void listen(NoticeOpened opened) {
    onOpened = opened;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'opened' && call.arguments is String) {
        onOpened?.call(call.arguments as String);
      }
    });
  }

  static Future<void> show({
    required int id,
    required String channel,
    required String title,
    required String body,
    required String payload,
    required String publicText,
  }) {
    return _channel.invokeMethod<void>('show', {
      'id': id,
      'channel': channel,
      'title': title,
      'body': body,
      'payload': payload,
      'publicText': publicText,
    });
  }

  static Future<void> ensureChannels() =>
      _channel.invokeMethod<void>('ensureChannels');

  static Future<void> openSettings() =>
      _channel.invokeMethod<void>('openSettings');
}
