import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/models/student_profile.dart';
import 'package:intern_insight/providers/auth_provider.dart';
import 'package:intern_insight/providers/search_provider.dart';
import 'package:intern_insight/screens/search/search_logic.dart';
import 'package:intern_insight/services/auth_service.dart';
import 'package:intern_insight/services/search_preferences.dart';

class _SessionService extends Fake implements AuthService {
  final sessions = StreamController<String?>.broadcast(sync: true);

  @override
  Stream<String?> watchSession() => sessions.stream;

  @override
  Future<StudentProfile?> loadProfile(String uid) async => null;
}

void main() {
  const firstKey = 'search.preferences.first';
  const secondKey = 'search.preferences.second';
  final allFilters = SearchFilterValues(
    organizationTypes: ['Research'],
    industries: ['Science', 'Energy'],
    technologies: ['Dart', 'SQL'],
    country: 'Norway',
    city: 'Oslo',
    workType: 'Hybrid',
    rating: (start: 3.2, end: 4.8),
    verifiedOnly: true,
  );

  late _SessionService session;
  late AuthProvider auth;
  late Map<String, String> values;
  late List<String> reads;
  late List<String> writes;
  late SearchPreferences preferences;
  late List<SearchProvider> owners;

  Future<String?> read(String key) async {
    reads.add(key);
    return values[key];
  }

  Future<void> write(String key, String value) async {
    writes.add(key);
    values[key] = value;
  }

  SearchProvider openSearch([SearchPreferences? store]) {
    final search = SearchProvider(auth, preferences: store ?? preferences);
    owners.add(search);
    return search;
  }

  void closeSearch(SearchProvider search) {
    owners.remove(search);
    search.dispose();
  }

  void expectFilters(SearchFilterValues actual, SearchFilterValues expected) {
    expect(actual.organizationTypes, expected.organizationTypes);
    expect(actual.industries, expected.industries);
    expect(actual.technologies, expected.technologies);
    expect(actual.country, expected.country);
    expect(actual.city, expected.city);
    expect(actual.workType, expected.workType);
    expect(actual.rating, expected.rating);
    expect(actual.verifiedOnly, expected.verifiedOnly);
  }

  setUp(() {
    session = _SessionService();
    auth = AuthProvider(session);
    values = {};
    reads = [];
    writes = [];
    owners = [];
    preferences = SearchPreferences(readString: read, writeString: write);
  });

  tearDown(() async {
    for (final search in owners) {
      search.dispose();
    }
    auth.dispose();
    await session.sessions.close();
  });

  test('a restored session round-trips every field with a fresh owner', () async {
    final first = openSearch();
    expect(reads, isEmpty);
    session.sessions.add('first');
    await pumpEventQueue();
    first.applyFilters(allFilters);
    first.setSort(SearchSort.topRated);
    await pumpEventQueue();
    closeSearch(first);

    // A fresh preference service and state owner see only the stored snapshot.
    final restored = openSearch(
      SearchPreferences(readString: read, writeString: write),
    );
    await pumpEventQueue();
    expectFilters(restored.filters, allFilters);
    expect(restored.sort, SearchSort.topRated);
    await auth.reloadProfile();
    session.sessions.add('first');
    expect(reads, [firstKey, firstKey]);
    expect(writes, [firstKey, firstKey]);

    restored.applyFilters(SearchFilterValues());
    await pumpEventQueue();
    closeSearch(restored);
    final afterReset = openSearch();
    await pumpEventQueue();
    expectFilters(afterReset.filters, SearchFilterValues());
    expect(afterReset.sort, SearchSort.topRated);
    expect(writes, [firstKey, firstKey, firstKey]);
  });

  test('missing, corrupt, and unreadable storage leaves defaults', () async {
    session.sessions.add('first');
    for (final value in [null, '{', '[]', '{"version":2,"sort":"latest"}']) {
      if (value == null) {
        values.remove(firstKey);
      } else {
        values[firstKey] = value;
      }
      final search = openSearch();
      await pumpEventQueue();
      expectFilters(search.filters, SearchFilterValues());
      expect(search.sort, SearchSort.mostRelevant);
      expect(search.isRestoring, isFalse);
      closeSearch(search);
    }
    final search = openSearch(
      SearchPreferences(
        readString: (_) async => throw StateError('Storage unavailable'),
        writeString: write,
      ),
    );
    await pumpEventQueue();
    expectFilters(search.filters, SearchFilterValues());
    expect(search.sort, SearchSort.mostRelevant);
    expect(writes, isEmpty);
    search.setSort(SearchSort.latest);
    await pumpEventQueue();
    expect(writes, [firstKey]);
  });

  test(
    'invalid field types, old choices and rating bounds are ignored',
    () async {
      for (final (min, max) in [(2, 4), (4, 6), (5, 3), ('3', 5)]) {
        values[firstKey] = jsonEncode({
          'version': 1,
          'sort': 'removedSort',
          'filters': {
            'organizationTypes': false,
            'industries': [' Science ', 7, 'Science'],
            'technologies': 'Dart',
            'country': 42,
            'city': 'Oslo',
            'workType': 'Removed',
            'ratingMin': min,
            'ratingMax': max,
            'verifiedOnly': 'true',
          },
        });
        final saved = (await preferences.load('first'))!;
        expect(saved.sort, SearchSort.mostRelevant);
        expectFilters(
          saved.filters,
          SearchFilterValues(industries: ['Science'], city: 'Oslo'),
        );
      }
      expect(writes, isEmpty);
    },
  );

  test('late reads cannot cross account changes, logout or disposal', () async {
    final firstRead = Completer<String?>();
    final secondRead = Completer<String?>();
    await preferences.save(
      uid: 'first',
      filters: allFilters,
      sort: SearchSort.topRated,
    );
    await preferences.save(
      uid: 'second',
      filters: SearchFilterValues(city: 'Bergen'),
      sort: SearchSort.latest,
    );

    final store = SearchPreferences(
      readString: (key) {
        reads.add(key);
        return key == firstKey ? firstRead.future : secondRead.future;
      },
      writeString: write,
    );
    final search = openSearch(store);
    session.sessions.add('first');
    session.sessions.add('second');
    expectFilters(search.filters, SearchFilterValues());
    expect(search.sort, SearchSort.mostRelevant);
    secondRead.complete(values[secondKey]);
    await pumpEventQueue();
    expect(search.filters.city, 'Bergen');
    expect(search.sort, SearchSort.latest);
    firstRead.complete(values[firstKey]);
    await pumpEventQueue();
    expect(search.filters.city, 'Bergen');

    session.sessions.add('first');
    expectFilters(search.filters, SearchFilterValues());
    session.sessions.add(null);
    await pumpEventQueue();
    expectFilters(search.filters, SearchFilterValues());
    expect(search.sort, SearchSort.mostRelevant);
    search.setSort(SearchSort.topRated);
    search.applyFilters(SearchFilterValues(city: 'Oslo'));

    session.sessions.add('first');
    closeSearch(search);
    await pumpEventQueue();
    expect(reads, [firstKey, secondKey, firstKey, firstKey]);
    expect(writes, [firstKey, secondKey]);
  });

  test('a slow read merges with a newer filter or sort selection', () async {
    await preferences.save(
      uid: 'first',
      filters: allFilters,
      sort: SearchSort.topRated,
    );
    final stored = values[firstKey];
    session.sessions.add('first');
    for (final editSort in [true, false]) {
      final slowRead = Completer<String?>();
      final search = openSearch(
        SearchPreferences(
          readString: (_) => slowRead.future,
          writeString: write,
        ),
      );
      writes.clear();
      if (editSort) {
        search.setSort(SearchSort.mostRelevant);
      } else {
        search.applyFilters(SearchFilterValues(city: 'Bergen'));
      }
      expect(search.isRestoring, isTrue);
      expect(writes, isEmpty);
      slowRead.complete(stored);
      await pumpEventQueue();

      final expectedFilters = editSort
          ? allFilters
          : SearchFilterValues(city: 'Bergen');
      final expectedSort = editSort
          ? SearchSort.mostRelevant
          : SearchSort.topRated;
      expectFilters(search.filters, expectedFilters);
      expect(search.sort, expectedSort);
      expect(writes, [firstKey]);
      final saved = (await preferences.load('first'))!;
      expectFilters(saved.filters, expectedFilters);
      expect(saved.sort, expectedSort);
      closeSearch(search);
    }
  });

  test('a returning account restores its queued save', () async {
    final pendingWrite = Completer<void>();
    final store = SearchPreferences(
      readString: read,
      writeString: (key, value) async {
        await pendingWrite.future;
        await write(key, value);
      },
    );
    final search = openSearch(store);
    session.sessions.add('first');
    await pumpEventQueue();
    search.applyFilters(allFilters);
    session.sessions.add(null);
    session.sessions.add('first');
    await pumpEventQueue();
    expect(reads, [firstKey]);
    expectFilters(search.filters, SearchFilterValues());

    pendingWrite.complete();
    await pumpEventQueue();
    expect(reads, [firstKey, firstKey]);
    expect(writes, [firstKey]);
    expectFilters(search.filters, allFilters);
  });
}
