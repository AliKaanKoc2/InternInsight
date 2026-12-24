import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/services/local_store.dart';
import 'package:intern_insight/services/write_result.dart';

void main() {
  test('values are separate for each user on the same device', () async {
    final values = <String, String>{};
    final store = LocalStore(
      readString: (key) async => values[key],
      writeString: (key, value) async => values[key] = value,
      removeKey: (key) async => values.remove(key),
    );

    await store.write('first', 'note', 'hello');

    expect(await store.read('first', 'note'), 'hello');
    expect(await store.read('second', 'note'), isNull);

    await store.remove('first', 'note');
    expect(await store.read('first', 'note'), isNull);
  });

  test('broken storage returns null instead of crashing', () async {
    final store = LocalStore(
      readString: (_) async => throw StateError('broken'),
      writeString: (_, _) async => throw StateError('broken'),
      removeKey: (_) async => throw StateError('broken'),
    );

    await store.write('first', 'note', 'hello');
    await store.remove('first', 'note');
    expect(await store.read('first', 'note'), isNull);
  });

  test('a write without an answer is reported as queued', () async {
    const limit = Duration(milliseconds: 10);

    expect(
      await waitForServer(Completer<void>().future, limit: limit),
      WriteResult.queued,
    );
    expect(
      await waitForServer(Future<void>.value(), limit: limit),
      WriteResult.synced,
    );
    await expectLater(
      waitForServer(Future<void>.error(StateError('denied')), limit: limit),
      throwsStateError,
    );
  });
}
