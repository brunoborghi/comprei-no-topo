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

Future<void> clearState() async {
  final f = await _file();
  if (await f.exists()) await f.delete();
}
