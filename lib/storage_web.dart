import 'package:shared_preferences/shared_preferences.dart';

const storageLabel = 'Armazenamento local do navegador (shared_preferences)';
const _k = 'comprei_no_topo_state_v1';

Future<String?> readState() async => (await SharedPreferences.getInstance()).getString(_k);
Future<void> writeState(String data) async => (await SharedPreferences.getInstance()).setString(_k, data);
Future<void> clearState() async => (await SharedPreferences.getInstance()).remove(_k);
