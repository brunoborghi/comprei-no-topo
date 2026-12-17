import 'dart:io';

import 'package:path_provider/path_provider.dart';

const storageLabel = 'Arquivo JSON local no aparelho (path_provider)';

Future<File> _file() async {
  final dir = await getApplicationDocumentsDirectory();
  return File('${dir.path}/comprei_no_topo_state.json');
}

Future<String?> readState() async {
  final f = await _file();
  if (!await f.exists()) return null;
  return f.readAsString();
}

Future<void> writeState(String data) async {
  final f = await _file();
  final tmp = File('${f.path}.tmp');
  await tmp.writeAsString(data, flush: true);
  await tmp.rename(f.path);
}

Future<void> backupLegacyState(String raw) async {
  final f = await _file();
  final tmp = File('${f.path}.legacy.tmp');
  await tmp.writeAsString(raw, flush: true);
  await tmp.rename('${f.path}.legacy');
}

Future<void> clearState() async {
  final backup = File('${(await _file()).path}.legacy');
  if (await backup.exists()) await backup.delete();
  final f = await _file();
  if (await f.exists()) await f.delete();
}

Future<File> _feedFile() async {
  final dir = await getApplicationDocumentsDirectory();
  return File('${dir.path}/comprei_no_topo_feed.json');
}

Future<String?> readFeed() async {
  final file = await _feedFile();
  if (!await file.exists()) return null;
  return file.readAsString();
}

Future<void> writeFeed(String data) async {
  final file = await _feedFile();
  final tmp = File('${file.path}.tmp');
  await tmp.writeAsString(data, flush: true);
  await tmp.rename(file.path);
}

Future<void> clearFeed() async {
  final file = await _feedFile();
  if (await file.exists()) await file.delete();
}

Future<File> _noticeFile() async {
  final dir = await getApplicationDocumentsDirectory();
  return File('${dir.path}/comprei_no_topo_notices.json');
}

Future<String?> readNotices() async {
  final file = await _noticeFile();
  if (!await file.exists()) return null;
  return file.readAsString();
}

Future<void> writeNotices(String data) async {
  final file = await _noticeFile();
  final tmp = File('${file.path}.tmp');
  await tmp.writeAsString(data, flush: true);
  await tmp.rename(file.path);
}

Future<void> clearNotices() async {
  final file = await _noticeFile();
  if (await file.exists()) await file.delete();
}
