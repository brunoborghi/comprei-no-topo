import 'package:shared_preferences/shared_preferences.dart';

/// Local UI preference, independent of backups and background snapshot writes.
class PrivacyGuard {
  static const key = 'cnt_privacy_mask_v1';
  final bool masked;
  const PrivacyGuard({this.masked = true});

  static Future<PrivacyGuard> read([SharedPreferencesAsync? store]) async {
    final value = await (store ?? SharedPreferencesAsync()).getBool(key);
    return PrivacyGuard(masked: value ?? true);
  }

  Future<void> persist([SharedPreferencesAsync? store]) =>
      (store ?? SharedPreferencesAsync()).setBool(key, masked);

  /// Construct neither a series nor its adapter while protected.
  T present<T>({required T neutral, required T Function() financial}) =>
      masked ? neutral : financial();
}
