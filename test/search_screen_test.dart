import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/core/routes/app_routes.dart';
import 'package:intern_insight/data/models/experience.dart';
import 'package:intern_insight/data/models/organization.dart';
import 'package:intern_insight/data/models/verification_request.dart';
import 'package:intern_insight/providers/admin_provider.dart';
import 'package:intern_insight/providers/auth_provider.dart';
import 'package:intern_insight/providers/experience_provider.dart';
import 'package:intern_insight/providers/organization_provider.dart';
import 'package:intern_insight/providers/search_provider.dart';
import 'package:intern_insight/providers/verification_provider.dart';
import 'package:intern_insight/screens/home/home_screen.dart';
import 'package:intern_insight/screens/main_shell.dart';
import 'package:intern_insight/screens/search/search_filters.dart';
import 'package:intern_insight/screens/search/search_screen.dart';
import 'package:intern_insight/services/search_preferences.dart';
import 'package:intern_insight/widgets/experience_card.dart';
import 'package:intern_insight/widgets/state_views.dart';
import 'package:provider/provider.dart';

class _MemoryPreferences {
  final values = <String, String>{};
  int writes = 0;
  Completer<void>? pauseNextWrite;

  Future<String?> readString(String key) async => values[key];

  Future<void> writeString(String key, String value) async {
    writes++;
    final pause = pauseNextWrite;
    pauseNextWrite = null;
    if (pause != null) await pause.future;
    values[key] = value;
  }

  Map<String, dynamic> snapshot(String uid) =>
      jsonDecode(values['search.preferences.$uid']!) as Map<String, dynamic>;
}

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  String? uid = 'first';

  @override
  ProfileStatus get profileStatus => ProfileStatus.loadFailed;

  @override
  Null get profile => null;

  @override
  String get profileError => 'Could not load your profile. Try again.';

  @override
  Future<void> reloadProfile() async {}

  @override
  Future<void> signOut() async {}

  void publish(String? value) {
    uid = value;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAdminProvider extends ChangeNotifier implements AdminProvider {
  @override
  bool get isAdmin => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// The Add tab of MainShell needs the student's verification requests.
class _FakeVerificationProvider extends ChangeNotifier
    implements VerificationProvider {
  @override
  List<VerificationRequest> get myRequests => const [];

  @override
  Set<String> get approvedOrganizationIds => const {};

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeExperienceProvider extends ChangeNotifier
    implements ExperienceProvider {
  @override
  List<Experience> experiences = const [];

  @override
  bool isLoading = true;

  @override
  String? errorMessage;

  int retries = 0;

  @override
  void loadExperiences() {
    retries++;
    isLoading = true;
    errorMessage = null;
    notifyListeners();
  }

  void publish(List<Experience> items, {String? error}) {
    experiences = List.unmodifiable(items);
    isLoading = false;
    errorMessage = error;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeOrganizationProvider extends ChangeNotifier
    implements OrganizationProvider {
  @override
  List<Organization> organizations = const [];

  @override
  bool isLoading = false;

  @override
  String? errorMessage;

  int retries = 0;

  @override
  void loadOrganizations() {
    retries++;
    isLoading = true;
    errorMessage = null;
    notifyListeners();
  }

  void publish(List<Organization> items, {String? error}) {
    organizations = List.unmodifiable(items);
    isLoading = false;
    errorMessage = error;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final north = Experience.fromMap('north', {
    'company': 'North Labs',
    'position': 'Developer',
    'rating': 3,
    'workType': 'Hybrid',
  });
  final south = Experience.fromMap('south', {
    'company': 'South Studio',
    'position': 'Lab assistant',
    'rating': 5,
    'workType': 'Hybrid',
  });
  final other = Experience.fromMap('other', {'company': 'East Studio'});

  late _FakeExperienceProvider provider;
  late _FakeOrganizationProvider organizations;
  late _FakeAuthProvider auth;
  late _MemoryPreferences preferences;
  late SearchProvider search;

  Future<void> openSearch(WidgetTester tester) async {
    await tester.pumpWidget(
      SearchScreen.testApp(
        provider: provider,
        organizationProvider: organizations,
        searchProvider: search,
        detailBuilder: (context) {
          expect(ModalRoute.of(context)!.settings.arguments, same(south));
          return const Text('Experience detail');
        },
      ),
    );
  }

  setUp(() {
    auth = _FakeAuthProvider();
    preferences = _MemoryPreferences();
    search = SearchProvider(
      auth,
      preferences: SearchPreferences(
        readString: preferences.readString,
        writeString: preferences.writeString,
      ),
    );
    addTearDown(auth.dispose);
    addTearDown(search.dispose);
    provider = _FakeExperienceProvider();
    organizations = _FakeOrganizationProvider();
    addTearDown(provider.dispose);
    addTearDown(organizations.dispose);
  });

  Future<void> openFilters(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await openSearch(tester);
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
  }

  Finder inSheet(String text) => find.descendant(
    of: find.byType(SearchFilters),
    matching: find.text(text),
  );

  final institute = Organization.fromMap('lab-doc', {
    'type': ' Research Institute ',
    'industry': ' Science ',
  });
  final linked = Experience.fromMap('linked', {
    'organizationId': 'lab-doc',
    'location': ' Oslo, Norway ',
    'technologies': [' Dart ', '', 'Dart'],
  });
  final unlinked = Experience.fromMap('unlinked', {
    'organizationId': 'missing',
    'location': 'Bergen, Norway',
    'technologies': [' SQL ', '  '],
  });

  test(
    'saved snapshot contains the sort and independent applied filters',
    () async {
      final draft = SearchFilterValues(
        organizationTypes: ['Research'],
        industries: ['Science'],
        technologies: ['Dart'],
        country: 'Norway',
        city: 'Oslo',
        workType: 'Hybrid',
        rating: (start: 3.5, end: 4.5),
        verifiedOnly: true,
      );
      search.setSort(SearchSort.mostRelevant);
      expect(preferences.writes, 0);
      search.applyFilters(draft);
      draft.organizationTypes.clear();
      draft.industries.add('Energy');
      draft.technologies.add('SQL');
      draft.city = 'Bergen';
      search.filters.technologies.clear();
      expect(search.filters.technologies, ['Dart']);
      await pumpEventQueue();
      expect(preferences.writes, 1);
      expect(preferences.snapshot('first'), {
        'version': 1,
        'sort': 'mostRelevant',
        'filters': {
          'organizationTypes': ['Research'],
          'industries': ['Science'],
          'technologies': ['Dart'],
          'country': 'Norway',
          'city': 'Oslo',
          'workType': 'Hybrid',
          'ratingMin': 3.5,
          'ratingMax': 4.5,
          'verifiedOnly': true,
        },
      });
    },
  );

  test(
    'rapid updates wait for earlier writes and keep their original UID',
    () async {
      await pumpEventQueue();
      final firstWrite = Completer<void>();
      preferences.pauseNextWrite = firstWrite;
      search.applyFilters(SearchFilterValues(technologies: ['Dart']));
      search.setSort(SearchSort.latest);
      auth.publish('second');
      expect(search.filters.technologies, isEmpty);
      expect(search.sort, SearchSort.mostRelevant);
      await pumpEventQueue();
      search.applyFilters(SearchFilterValues(technologies: ['SQL']));
      search.setSort(SearchSort.topRated);
      auth.publish(null);
      search.applyFilters(SearchFilterValues(technologies: ['Rust']));
      search.setSort(SearchSort.latest);
      auth.publish('');
      search.setSort(SearchSort.topRated);

      await pumpEventQueue();
      expect(preferences.writes, 1);
      expect(preferences.values, isEmpty);
      firstWrite.complete();
      await pumpEventQueue();
      expect(preferences.writes, 4);
      expect(
        preferences.values.keys,
        unorderedEquals([
          'search.preferences.first',
          'search.preferences.second',
        ]),
      );
      expect(preferences.snapshot('first')['sort'], 'latest');
      expect(preferences.snapshot('first')['filters']['technologies'], [
        'Dart',
      ]);
      expect(preferences.snapshot('second')['sort'], 'topRated');
      expect(preferences.snapshot('second')['filters']['technologies'], [
        'SQL',
      ]);
    },
  );

  testWidgets('restored chips and order agree in MainShell and Home search', (
    tester,
  ) async {
    final admin = _FakeAdminProvider();
    addTearDown(admin.dispose);
    final verification = _FakeVerificationProvider();
    addTearDown(verification.dispose);
    auth.publish(null);
    await SearchPreferences(writeString: preferences.writeString).save(
      uid: 'first',
      filters: SearchFilterValues(country: 'Norway', workType: 'Hybrid'),
      sort: SearchSort.topRated,
    );
    final newer = Experience.fromMap('newer', {
      'location': 'Oslo, Norway',
      'workType': 'Hybrid',
      'rating': 3,
      'createdAt': Timestamp.fromMillisecondsSinceEpoch(2000),
    });
    final older = Experience.fromMap('older', {
      'location': 'Bergen, Norway',
      'workType': 'Hybrid',
      'rating': 5,
      'createdAt': Timestamp.fromMillisecondsSinceEpoch(1000),
    });
    provider.publish([newer, older, other]);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AdminProvider>.value(value: admin),
          ChangeNotifierProvider<VerificationProvider>.value(
            value: verification,
          ),
        ],
        child: SearchScreen.testApp(
          provider: provider,
          organizationProvider: organizations,
          searchProvider: search,
          detailBuilder: (_) => const SizedBox.shrink(),
          home: const MainShell(),
        ),
      ),
    );
    expect(find.byType(LoadingView, skipOffstage: false), findsNothing);
    auth.publish('first');
    await tester.pumpAndSettle();

    void expectRestoredSearch() {
      expect(find.text('Norway'), findsOneWidget);
      expect(find.text('Hybrid'), findsOneWidget);
      expect(find.text('Top rated'), findsOneWidget);
      expect(
        tester
            .widgetList<ExperienceCard>(find.byType(ExperienceCard))
            .map((card) => card.experience.id),
        ['older', 'newer'],
      );
    }

    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expectRestoredSearch();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byTooltip('Search'),
      ),
    );
    await tester.pumpAndSettle();
    expectRestoredSearch();
    expect(preferences.writes, 1);
  });

  testWidgets('restored choices wait for successful live data', (tester) async {
    auth.publish(null);
    organizations.loadOrganizations();
    await SearchPreferences(writeString: preferences.writeString).save(
      uid: 'first',
      filters: SearchFilterValues(
        organizationTypes: ['Research', 'Removed'],
        industries: ['Science'],
        technologies: ['Dart', 'Rust'],
        country: 'Sweden',
        city: 'Stockholm',
      ),
      sort: SearchSort.latest,
    );
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    auth.publish('first');
    await openSearch(tester);
    await tester.pump();
    expect(find.text('Filters 7'), findsOneWidget);
    await tester.tap(find.text('Filters 7'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    Finder selectedLocation(String label, String value) => find
        .descendant(of: find.byKey(ValueKey(label)), matching: find.text(value))
        .hitTestable();

    expect(selectedLocation('Country', 'Sweden'), findsOneWidget);
    expect(selectedLocation('City', 'Stockholm'), findsOneWidget);
    provider.publish([], error: 'Experiences unavailable');
    organizations.publish([], error: 'Organizations unavailable');
    await tester.pumpAndSettle();
    expect(selectedLocation('Country', 'Sweden'), findsOneWidget);

    provider.publish([linked, unlinked]);
    organizations.publish([institute]);
    await tester.pumpAndSettle();
    expect(selectedLocation('Country', 'Any'), findsOneWidget);
    expect(selectedLocation('City', 'Any'), findsOneWidget);
    await tester.tap(inSheet('Show 1 result'));
    await tester.pumpAndSettle();
    expect(find.text('Filters 3'), findsOneWidget);
    expect(find.byKey(const ValueKey('linked')), findsOneWidget);
    final filters = preferences.snapshot('first')['filters'];
    expect(filters['organizationTypes'], ['Research']);
    expect(filters['industries'], ['Science']);
    expect(filters['technologies'], ['Dart']);
  });

  test(
    'a failed write leaves search usable and the next snapshot can save',
    () async {
      final failingWrite = Completer<void>();
      preferences.pauseNextWrite = failingWrite;
      search.applyFilters(SearchFilterValues(technologies: ['Dart']));
      await pumpEventQueue();
      expect(preferences.writes, 1);
      search.setSort(SearchSort.latest);
      failingWrite.completeError(StateError('Storage unavailable'));
      await pumpEventQueue();

      expect(search.filters.technologies, ['Dart']);
      expect(search.sort, SearchSort.latest);
      expect(preferences.writes, 2);
      expect(preferences.snapshot('first')['sort'], 'latest');
      expect(preferences.snapshot('first')['filters']['technologies'], [
        'Dart',
      ]);
    },
  );

  testWidgets('both routes share chips and sorting but keep separate queries', (
    tester,
  ) async {
    provider.publish([north, south, other]);
    await openFilters(tester);
    expect(preferences.writes, 0);
    await tester.tap(inSheet('Hybrid'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Show 2 results'));
    await tester.pumpAndSettle();
    expect(search.filters.workType, 'Hybrid');
    await tester.tap(find.text('Most relevant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top rated').last);
    await tester.pumpAndSettle();
    expect(search.sort, SearchSort.topRated);
    await tester.enterText(find.byType(EditableText), 'north');
    await tester.pumpAndSettle();
    expect(find.text('1 result'), findsOneWidget);
    expect(preferences.writes, 2);
    expect(preferences.values.keys, ['search.preferences.first']);
    expect(preferences.snapshot('first')['sort'], 'topRated');
    expect(preferences.snapshot('first')['filters']['workType'], 'Hybrid');

    final navigator = Navigator.of(tester.element(find.byType(SearchScreen)));
    navigator.pushNamed(AppRoutes.search);
    await tester.pumpAndSettle();
    expect(find.text('north'), findsNothing);
    expect(find.text('Filters 1'), findsOneWidget);
    expect(find.text('2 results'), findsOneWidget);
    expect(
      tester
          .widget<ExperienceCard>(find.byType(ExperienceCard).first)
          .experience,
      same(south),
    );
    await tester.tap(find.text('Top rated'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Latest').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('3 results'), findsOneWidget);
    expect(preferences.writes, 4);
    expect(preferences.snapshot('first')['sort'], 'latest');
    expect(preferences.snapshot('first')['filters']['workType'], '');

    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('north'), findsOneWidget);
    expect(find.text('1 result'), findsOneWidget);
    expect(find.text('Latest'), findsOneWidget);
    expect(find.text('Filters'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('3 results'), findsOneWidget);
  });

  testWidgets('only a confirmed reset reaches the other route', (tester) async {
    provider.publish([linked, unlinked]);
    await openFilters(tester);
    await tester.tap(inSheet('Dart'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Show 1 result'));
    await tester.pumpAndSettle();
    final navigator = Navigator.of(tester.element(find.byType(SearchScreen)));
    navigator.pushNamed(AppRoutes.search);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filters 1'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('SQL'));
    await tester.pumpAndSettle();
    expect(inSheet('Show 2 results'), findsOneWidget);
    expect(search.filters.technologies, ['Dart']);
    await tester.tap(find.byTooltip('Close filters'));
    await tester.pumpAndSettle();
    expect(find.text('1 result', skipOffstage: false), findsNWidgets(2));

    await tester.tap(find.text('Filters 1'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Reset'));
    await tester.pumpAndSettle();
    expect(search.filters.technologies, ['Dart']);
    await tester.tap(inSheet('Show 2 results'));
    await tester.pumpAndSettle();
    expect(find.text('2 results', skipOffstage: false), findsNWidgets(2));
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('Filters'), findsOneWidget);
  });

  testWidgets('only a UID change clears applied settings and open drafts', (
    tester,
  ) async {
    provider.publish([linked, unlinked]);
    search.applyFilters(SearchFilterValues(technologies: ['Dart']));
    search.setSort(SearchSort.latest);
    await openSearch(tester);
    await tester.tap(find.text('Filters 1'));
    await tester.pumpAndSettle();
    auth.publish('first');
    await tester.pumpAndSettle();
    expect(inSheet('Show 1 result'), findsOneWidget);
    expect(search.sort, SearchSort.latest);

    auth.publish('second');
    await tester.pumpAndSettle();
    expect(inSheet('Show 2 results'), findsOneWidget);
    expect(search.filters.technologies, isEmpty);
    await tester.tap(inSheet('Show 2 results'));
    await tester.pumpAndSettle();
    expect(find.text('Most relevant'), findsOneWidget);
    expect(find.text('Filters'), findsOneWidget);

    search.applyFilters(SearchFilterValues(technologies: ['SQL']));
    search.setSort(SearchSort.topRated);
    await tester.pumpAndSettle();
    expect(find.text('1 result'), findsOneWidget);
    auth.publish(null);
    await tester.pumpAndSettle();
    expect(find.text('2 results'), findsOneWidget);
    expect(find.text('Most relevant'), findsOneWidget);
    expect(find.text('Filters'), findsOneWidget);
  });

  testWidgets('a confirmation from a stale filter sheet cannot save', (
    tester,
  ) async {
    provider.publish([linked, unlinked]);
    await openFilters(tester);
    await tester.tap(inSheet('Dart'));
    await tester.pumpAndSettle();

    // Switch accounts before the open sheet can rebuild for the new session.
    auth.publish('second');
    await tester.tap(inSheet('Show 1 result'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchFilters), findsNothing);
    expect(search.filters.technologies, isEmpty);
    expect(preferences.writes, 0);
  });

  test('experience-only criteria work without an organization', () {
    final filters = SearchFilterValues(city: 'Bergen', technologies: ['SQL']);
    expect(filters.matches(unlinked, const {}), isTrue);
    filters.industries.add('Science');
    expect(filters.matches(unlinked, const {}), isFalse);
    expect(SearchFilterValues().matches(other, const {}), isTrue);
  });

  test('type and industry must both match the linked document', () {
    final filters = SearchFilterValues(
      organizationTypes: ['Research'],
      industries: ['Science'],
    );
    final lookup = organizationsById([institute]);
    expect(filters.matches(linked, lookup), isTrue);
    filters.industries[0] = 'Energy';
    expect(filters.matches(linked, lookup), isFalse);
  });

  testWidgets(
    'open sheet follows organization IDs, counts and removed choices',
    (tester) async {
      provider.publish([linked, unlinked]);
      await openFilters(tester);
      expect(inSheet('No organizations available yet.'), findsOneWidget);
      expect(inSheet('Show 2 results'), findsOneWidget);

      final second = Organization.fromMap('missing', {
        'type': 'Research',
        'industry': 'Science',
      });
      organizations.publish([institute, Organization.fromMap('blank', {})]);
      await tester.pumpAndSettle();
      await tester.tap(inSheet('Research'));
      await tester.pumpAndSettle();
      expect(inSheet('Show 1 result'), findsOneWidget);
      await tester.tap(inSheet('Science'));
      await tester.pumpAndSettle();

      organizations.publish([institute, second]);
      await tester.pumpAndSettle();
      expect(inSheet('Research'), findsOneWidget);
      expect(inSheet('Science'), findsOneWidget);
      expect(inSheet('Show 2 results'), findsOneWidget);
      organizations.publish([institute]);
      await tester.pumpAndSettle();
      await tester.tap(inSheet('Show 1 result'));
      await tester.pumpAndSettle();
      expect(find.text('Filters 2'), findsOneWidget);
      expect(find.byKey(const ValueKey('linked')), findsOneWidget);
      expect(find.byKey(const ValueKey('unlinked')), findsNothing);

      organizations.publish([second]);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('unlinked')), findsOneWidget);
      expect(find.byKey(const ValueKey('linked')), findsNothing);
      await tester.tap(find.text('Filters 2'));
      await tester.pumpAndSettle();
      organizations.publish([]);
      await tester.pumpAndSettle();
      expect(inSheet('Science'), findsNothing);
      await tester.tap(inSheet('Show 2 results'));
      await tester.pumpAndSettle();
      expect(find.text('Filters'), findsOneWidget);
    },
  );

  testWidgets('technology choices refresh while a valid draft survives', (
    tester,
  ) async {
    provider.publish([linked, unlinked]);
    await openFilters(tester);
    expect(inSheet('Dart'), findsOneWidget);
    organizations.publish([], error: 'Organizations unavailable');
    await tester.pumpAndSettle();
    await tester.tap(inSheet('SQL'));
    await tester.pumpAndSettle();
    expect(inSheet('Show 1 result'), findsOneWidget);
    final added = Experience.fromMap('new', {
      'technologies': ['SQL', 'Rust'],
    });
    provider.publish([linked, unlinked, added]);
    await tester.pumpAndSettle();
    expect(inSheet('Rust'), findsOneWidget);
    expect(inSheet('Show 2 results'), findsOneWidget);
    provider.publish([linked]);
    await tester.pumpAndSettle();
    expect(inSheet('SQL'), findsNothing);
    expect(inSheet('Show 1 result'), findsOneWidget);
  });

  testWidgets('country limits cities and stale dropdown selections clear', (
    tester,
  ) async {
    final paris = Experience.fromMap('paris', {'location': 'Paris, France'});
    final solo = Experience.fromMap('solo', {'location': ' Lima '});
    provider.publish([
      linked,
      unlinked,
      paris,
      solo,
      other,
      Experience.fromMap('blank', {'location': ' , '}),
    ]);
    await openFilters(tester);

    Future<void> openDropdown(String label) async {
      await tester.tap(find.byKey(ValueKey(label)));
      await tester.pumpAndSettle();
    }

    Future<void> choose(String option) async {
      await tester.tap(find.text(option).hitTestable());
      await tester.pumpAndSettle();
    }

    await openDropdown('Country');
    expect(find.text('Lima').hitTestable(), findsNothing);
    await choose('Norway');
    expect(inSheet('Show 2 results'), findsOneWidget);
    await openDropdown('City');
    expect(find.text('Paris').hitTestable(), findsNothing);
    expect(find.text('Bergen').hitTestable(), findsOneWidget);
    await choose('Oslo');
    expect(inSheet('Show 1 result'), findsOneWidget);
    await openDropdown('Country');
    await choose('France');
    expect(inSheet('Oslo'), findsNothing);
    expect(inSheet('Show 1 result'), findsOneWidget);
    await openDropdown('City');
    await choose('Paris');

    provider.publish([solo, other]);
    await tester.pumpAndSettle();
    expect(inSheet('Show 2 results'), findsOneWidget);
    await openDropdown('City');
    await choose('Lima');
    await tester.tap(inSheet('Show 1 result'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('solo')), findsOneWidget);
  });

  testWidgets(
    'sheet retries each source and preserves a draft through loading',
    (tester) async {
      provider.publish([]);
      organizations.publish([institute]);
      await openFilters(tester);
      expect(inSheet('No experiences available yet.'), findsOneWidget);
      expect(inSheet('Show 0 results'), findsOneWidget);
      provider.publish([linked, unlinked]);
      await tester.pumpAndSettle();
      await tester.tap(inSheet('Research'));
      await tester.pumpAndSettle();

      organizations.publish([], error: 'Organizations unavailable');
      await tester.pumpAndSettle();
      expect(inSheet('Organizations unavailable'), findsOneWidget);
      expect(inSheet('Show results'), findsOneWidget);
      await tester.tap(inSheet('Try again'));
      await tester.pump();
      expect(organizations.retries, 1);
      expect(find.bySemanticsLabel('Loading organizations'), findsOneWidget);
      organizations.publish([institute]);
      await tester.pumpAndSettle();
      expect(inSheet('Show 1 result'), findsOneWidget);

      provider.publish([], error: 'Experiences unavailable');
      await tester.pumpAndSettle();
      expect(inSheet('Experiences unavailable'), findsOneWidget);
      await tester.tap(inSheet('Try again'));
      await tester.pump();
      expect(provider.retries, 1);
      expect(find.bySemanticsLabel('Loading experiences'), findsOneWidget);
      provider.publish([linked, unlinked]);
      await tester.pumpAndSettle();
      expect(inSheet('Show 1 result'), findsOneWidget);
    },
  );

  testWidgets('loading, error, retry and empty data are distinct', (
    tester,
  ) async {
    await openSearch(tester);
    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.byType(EmptyView), findsNothing);

    provider.publish([north], error: 'Could not load experiences');
    await tester.pump();
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text('Could not load experiences'), findsOneWidget);
    expect(find.byType(ExperienceCard), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(provider.retries, 1);
    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.byType(ErrorView), findsNothing);

    provider.publish([]);
    await tester.pump();
    expect(find.text('No experiences available yet.'), findsOneWidget);
    expect(find.text('No matching experiences.'), findsNothing);
  });

  testWidgets(
    'keeps the query and sort across data changes and opens the live experience',
    (tester) async {
      provider.publish([other]);
      await openSearch(tester);
      await tester.enterText(find.byType(EditableText), ' LaB ');
      await tester.pump();
      expect(find.text('No matching experiences.'), findsOneWidget);
      expect(find.text('0 results'), findsOneWidget);

      provider.publish([north, other]);
      await tester.pump();
      expect(find.text('1 result'), findsOneWidget);
      expect(find.text('Developer'), findsOneWidget);

      await tester.tap(find.text('Most relevant'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Top rated').last);
      await tester.pumpAndSettle();

      provider.publish([north, other, south]);
      await tester.pump();
      expect(find.text(' LaB '), findsOneWidget);
      expect(find.text('2 results'), findsOneWidget);
      expect(
        tester
            .widget<ExperienceCard>(find.byType(ExperienceCard).first)
            .experience,
        same(south),
      );
      await tester.tap(find.text('Lab assistant'));
      await tester.pumpAndSettle();
      expect(find.text('Experience detail'), findsOneWidget);
    },
  );

  testWidgets('clearing an impossible query restores results', (tester) async {
    provider.publish([north]);
    await openSearch(tester);
    await tester.enterText(find.byType(EditableText), 'impossible');
    await tester.pump();
    expect(find.text('No matching experiences.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.text('impossible'), findsNothing);
    expect(find.text('Developer'), findsOneWidget);
  });

  testWidgets('draft follows the current query and applies the counted rows', (
    tester,
  ) async {
    final exact = Experience.fromMap('z-exact', {
      'company': 'Lab',
      'organizationId': 'lab-doc',
      'technologies': ['Dart'],
      'rating': 5,
    });
    final prefix = Experience.fromMap('a-prefix', {
      'position': 'Lab assistant',
      'organizationId': 'lab-doc',
      'technologies': ['Dart'],
      'rating': 3,
    });
    organizations.publish([institute]);
    provider.publish([linked, exact, north]);
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await openSearch(tester);
    final query = tester
        .widget<EditableText>(find.byType(EditableText))
        .controller;
    await tester.enterText(find.byType(EditableText), 'north');
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Research'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Dart'));
    await tester.pumpAndSettle();
    expect(inSheet('Show 0 results'), findsOneWidget);

    query.text = ' LaB ';
    await tester.pumpAndSettle();
    expect(inSheet('Show 1 result'), findsOneWidget);
    provider.publish([linked, prefix, exact, north]);
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Show 2 results'));
    await tester.pumpAndSettle();

    void expectRows(List<Experience> rows, {int filterCount = 2}) {
      expect(find.text('Filters $filterCount'), findsOneWidget);
      expect(find.text('${rows.length} results'), findsOneWidget);
      expect(
        tester
            .widgetList<ExperienceCard>(find.byType(ExperienceCard))
            .map((card) => card.experience),
        rows,
      );
    }

    expectRows([exact, prefix]);
    await tester.tap(find.text('Most relevant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Latest').last);
    await tester.pumpAndSettle();
    expectRows([prefix, exact]);
    await tester.tap(find.text('Latest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top rated').last);
    await tester.pumpAndSettle();
    expectRows([exact, prefix]);

    final missing = Experience.fromMap('missing-org', {
      'company': 'Other Labs',
      'organizationId': 'unknown',
      'technologies': ['Dart'],
      'rating': 4,
    });
    provider.publish([missing, prefix, exact, north]);
    await tester.pumpAndSettle();
    expectRows([exact, prefix]);
    await tester.tap(find.byTooltip('Delete').first);
    await tester.pumpAndSettle();
    expect(find.text('Research'), findsNothing);
    expectRows([exact, missing, prefix], filterCount: 1);
  });

  testWidgets('cancel discards edits and Reset takes effect only on Apply', (
    tester,
  ) async {
    provider.publish([linked, unlinked]);
    await openFilters(tester);
    await tester.tap(inSheet('Dart'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Show 1 result'));
    await tester.pumpAndSettle();
    expect(search.filters.technologies, ['Dart']);
    expect(preferences.writes, 1);
    expect(preferences.values.keys, ['search.preferences.first']);
    final afterApply = preferences.snapshot('first');
    expect(afterApply['sort'], 'mostRelevant');
    expect(afterApply['filters']['technologies'], ['Dart']);

    for (final action in ['SQL', 'Reset']) {
      await tester.tap(find.text('Filters 1'));
      await tester.pumpAndSettle();
      await tester.tap(inSheet(action));
      await tester.pumpAndSettle();
      expect(inSheet('Show 2 results'), findsOneWidget);
      await tester.tap(find.byTooltip('Close filters'));
      await tester.pumpAndSettle();
      expect(find.text('Filters 1'), findsOneWidget);
      expect(find.text('1 result'), findsOneWidget);
      expect(find.byKey(const ValueKey('linked')), findsOneWidget);
      expect(find.byKey(const ValueKey('unlinked')), findsNothing);
      expect(preferences.snapshot('first'), afterApply);
      expect(preferences.writes, 1);
    }

    await tester.tap(find.text('Filters 1'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Reset'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('Show 2 results'));
    await tester.pumpAndSettle();
    expect(find.text('Filters'), findsOneWidget);
    expect(find.byTooltip('Delete'), findsNothing);
    expect(find.text('2 results'), findsOneWidget);
    expect(find.byType(ExperienceCard), findsNWidgets(2));
    expect(preferences.snapshot('first')['filters']['technologies'], isEmpty);
    expect(preferences.writes, 2);
  });

  testWidgets(
    'sheet counts live matches and a zero-match filter can be removed',
    (tester) async {
      provider.publish([north, other]);
      await openSearch(tester);
      await tester.enterText(find.byType(EditableText), 'lab');
      await tester.tap(find.text('Filters'));
      await tester.pumpAndSettle();
      expect(find.text('Show 1 result'), findsOneWidget);

      provider.publish([north, other, south]);
      await tester.pump();
      expect(find.text('Show 2 results'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Remote'),
        250,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Remote'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show 0 results'));
      await tester.pumpAndSettle();
      expect(find.text('No matching experiences.'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('2 results'), findsOneWidget);
      expect(find.text('lab'), findsOneWidget);
    },
  );
}
