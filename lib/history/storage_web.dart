import 'dart:js_interop';

import 'package:web/web.dart' as web;

const _key = 'cnt_history_v1';
Future<String?> readHistory() async => web.window.localStorage.getItem(_key);

Future<bool> nearLimit(int length) async {
  final store = web.window.localStorage;
  var chars = length + _key.length;
  for (var i = 0; i < store.length; i++) {
    final key = store.key(i)!;
    if (key != _key) chars += key.length + (store.getItem(key)?.length ?? 0);
  }
  // Conservative localStorage warning, separate from the origin quota.
  if (chars * 2 >= 4 * 1024 * 1024) return true;
  try {
    final estimate = await web.window.navigator.storage.estimate().toDart;
    return estimate.usage + length * 2 >= estimate.quota * .8;
  } catch (_) {
    return false;
  }
}

Future<void> writeHistory(String? previous, String data) async {
  await web.window.navigator.locks
      .request(
        _key,
        ((web.Lock? lock) {
          final store = web.window.localStorage;
          if (store.getItem(_key) != previous) {
            throw StateError('Histórico alterado');
          }
          store.setItem(_key, data);
          return true.toJS;
        }).toJS,
      )
      .toDart;
}
