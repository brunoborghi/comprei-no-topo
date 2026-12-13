import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Wi-Fi e ethernet contam como rede não medida. Falha do plugin trata como móvel,
/// para o CSV grande não sair no gesto padrão.
Future<bool> deviceIsUnmetered() async {
  if (kIsWeb) return false;
  try {
    final results = await Connectivity().checkConnectivity();
    return results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
  } catch (_) {
    return false;
  }
}
