import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/models/experience.dart';
import 'package:intern_insight/providers/experience_provider.dart';
import 'package:intern_insight/services/experience_service.dart';
import 'package:intern_insight/services/local_store.dart';
import 'package:intern_insight/services/sync_time_store.dart';

class _FakeExperienceService extends Fake implements ExperienceService {
  final users = StreamController<String?>.broadcast(sync: true);
  final feeds = StreamController<ExperienceFeed>.broadcast(sync: true);

  @override
  Stream<String?> watchUserId() => users.stream;

  @override
  Stream<ExperienceFeed> watchExperiences() => feeds.stream;
}

void main() {
  late Map<String, String> values;
  late SyncTimeStore syncTimes;
  late _FakeExperienceService service;
  late ExperienceProvider provider;

  final first = Experience.fromMap('one', {'authorId': 'a', 'rating': 4});
  final second = Experience.fromMap('two', {'authorId': 'b', 'rating': 5});

  setUp(() {
    values = {};
    syncTimes = SyncTimeStore(
      LocalStore(
        readString: (key) async => values[key],
        writeString: (key, value) async => values[key] = value,
        removeKey: (key) async => values.remove(key),
      ),
    );
    service = _FakeExperienceService();
    provider = ExperienceProvider(
      service: service,
      syncTimes: syncTimes,
      offlineDelay: Duration.zero,
    );
  });

  tearDown(() async {
    provider.dispose();
    await service.users.close();
    await service.feeds.close();
  });

  test('the list follows the server and finds my experiences', () {
    service.users.add('a');
    expect(provider.isLoading, isTrue);

    service.feeds.add((experiences: [first, second], fromCache: false));
    expect(provider.isLoading, isFalse);
    expect(provider.experiences.length, 2);
    expect(provider.myExperiences.single.id, 'one');

    service.feeds.add((experiences: [second], fromCache: false));
    expect(provider.experiences.single.id, 'two');
    expect(provider.getExperienceById('one'), isNull);
  });

  test('saved data is marked offline until the server answers', () async {
    final saved = DateTime(2026, 12, 24, 14, 5);
    await syncTimes.save('a', saved);

    service.users.add('a');
    service.feeds.add((experiences: [first], fromCache: true));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(provider.experiences.single.id, 'one');
    expect(provider.isOffline, isTrue);
    expect(provider.lastSyncedAt, saved);

    service.feeds.add((experiences: [first, second], fromCache: false));
    expect(provider.isOffline, isFalse);
    expect(provider.lastSyncedAt!.isAfter(saved), isTrue);
  });

  test('logout removes the data before the next user signs in', () async {
    service.users.add('a');
    service.feeds.add((experiences: [first], fromCache: false));
    await pumpEventQueue();
    expect(await syncTimes.load('a'), isNotNull);

    service.users.add(null);
    expect(provider.experiences, isEmpty);
    expect(provider.lastSyncedAt, isNull);

    service.users.add('b');
    await pumpEventQueue();
    expect(provider.experiences, isEmpty);
    expect(provider.lastSyncedAt, isNull);
    expect(await syncTimes.load('b'), isNull);
  });

  test('a damaged update time is ignored', () async {
    values['experiences.lastSync.a'] = 'yesterday';
    expect(await syncTimes.load('a'), isNull);
  });
}
