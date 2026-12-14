import 'dart:io';

import 'package:flutter/services.dart';

const _channel = MethodChannel('com.compreinotopo.app/history');
Future<File> _file() async =>
    File('${await _channel.invokeMethod<String>('directory')}/history.json');

Future<String?> readHistory() async {
  final file = await _file();
  return await file.exists() ? await file.readAsString() : null;
}

Future<bool> nearLimit(int length) async =>
    (await _channel.invokeMethod<int>('available'))! <
    length * 4 + 16 * 1024 * 1024;

Future<void> writeHistory(String? previous, String data) async {
  final file = await _file();
  final lock = await File('${file.path}.lock').open(mode: FileMode.append);
  try {
    await lock.lock(FileLock.blockingExclusive);
    if (await readHistory() != previous) throw StateError('Histórico alterado');
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(data, flush: true);
    await tmp.rename(file.path);
  } finally {
    await lock.close();
  }
}
