@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'no network client, telemetry or logging in history and export code',
    () {
      for (final file in [
        ...Directory('lib/history').listSync().whereType<File>(),
        File('lib/pages/intelligence.dart'),
      ]) {
        final code = file.readAsStringSync();
        expect(
          code,
          isNot(
            matches(
              RegExp(
                r'package:(http|dio|firebase|analytics)|HttpClient|XMLHttpRequest|\.fetch\(|sendBeacon|debugPrint\(|print\(|https?://',
              ),
            ),
          ),
          reason: file.path,
        );
      }
    },
  );
}
