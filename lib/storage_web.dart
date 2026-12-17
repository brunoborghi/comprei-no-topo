import 'package:shared_preferences/shared_preferences.dart';

const storageLabel = 'Armazenamento local do navegador (shared_preferences)';
const _k = 'comprei_no_topo_state_v1';
const _feedKey = 'comprei_no_topo_feed_v1';
const _noticeKey = 'comprei_no_topo_notices_v1';

Future<String?> readState() async =>
    (await SharedPreferences.getInstance()).getString(_k);
Future<void> _write(String key, String data) async {
  final prefs = await SharedPreferences.getInstance();
  try {
    if (!await prefs.setString(key, data)) {
      throw StateError('Falha de gravação.');
    }
  } catch (_) {
    await prefs.reload();
    rethrow;
  }
}

Future<void> writeState(String data) => _write(_k, data);
Future<void> backupLegacyState(String data) => _write('$_k.legacy', data);
Future<void> clearState() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('$_k.legacy');
  await prefs.remove(_k);
}

Future<String?> readFeed() async =>
    (await SharedPreferences.getInstance()).getString(_feedKey);
Future<void> writeFeed(String data) async =>
    (await SharedPreferences.getInstance()).setString(_feedKey, data);
Future<void> clearFeed() async =>
    (await SharedPreferences.getInstance()).remove(_feedKey);

Future<String?> readNotices() async =>
    (await SharedPreferences.getInstance()).getString(_noticeKey);
Future<void> writeNotices(String data) async =>
    (await SharedPreferences.getInstance()).setString(_noticeKey, data);
Future<void> clearNotices() async =>
    (await SharedPreferences.getInstance()).remove(_noticeKey);
