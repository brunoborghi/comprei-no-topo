@TestOn('browser')
library;

import 'package:comprei_no_topo/history/storage_web.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Web: origin storage, atomic replacement and stale tab', () async {
    expect(await readHistory(), isNull);
    expect(await nearLimit(3000000), isTrue);
    await writeHistory(null, 'one');
    await expectLater(writeHistory(null, 'two'), throwsA(anything));
    expect(await readHistory(), 'one');
    await writeHistory('one', 'two');
    expect(await readHistory(), 'two');
    await expectLater(
      writeHistory('two', 'x' * (6 * 1024 * 1024)),
      throwsA(anything),
    );
    expect(await readHistory(), 'two');
  });
}
