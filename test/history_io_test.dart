@TestOn("vm")
library;

import 'dart:io';

import 'package:comprei_no_topo/history/storage_io.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Android file adapter: atomic replace, capacity and restart', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.compreinotopo.app/history'),
          (call) async => call.method == 'available' ? 20000000 : dir.path,
        );
    expect(await readHistory(), isNull);
    expect(await nearLimit(1), isFalse);
    expect(await nearLimit(2000000), isTrue);
    await writeHistory(null, 'one');
    await expectLater(writeHistory(null, 'race'), throwsStateError);
    expect(await readHistory(), 'one');
    final tmp = Directory('${dir.path}/history.json.tmp');
    await tmp.create();
    await expectLater(
      writeHistory('one', 'two'),
      throwsA(isA<FileSystemException>()),
    );
    expect(await readHistory(), 'one');
    await tmp.delete();
    await writeHistory('one', 'two');
    expect(await readHistory(), 'two');
  });
}
