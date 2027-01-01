import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/models/experience.dart';
import 'package:intern_insight/data/models/organization.dart';
import 'package:intern_insight/providers/admin_provider.dart';
import 'package:intern_insight/providers/auth_provider.dart';
import 'package:intern_insight/providers/experience_provider.dart';
import 'package:intern_insight/providers/organization_provider.dart';
import 'package:intern_insight/providers/search_provider.dart';
import 'package:intern_insight/providers/verification_provider.dart';
import 'package:intern_insight/screens/main_shell.dart';
import 'package:intern_insight/services/local_store.dart';
import 'package:intern_insight/services/search_preferences.dart';
import 'package:intern_insight/services/tab_preferences.dart';
import 'package:provider/provider.dart';

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  String? get uid => 'first';

  @override
  ProfileStatus get profileStatus => ProfileStatus.loading;

  @override
  Null get profile => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAdminProvider extends ChangeNotifier implements AdminProvider {
  @override
  bool get isAdmin => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeExperienceProvider extends ChangeNotifier
    implements ExperienceProvider {
  @override
  List<Experience> get experiences => const [];

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeOrganizationProvider extends ChangeNotifier
    implements OrganizationProvider {
  @override
  List<Organization> get organizations => const [];

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeVerificationProvider extends ChangeNotifier
    implements VerificationProvider {
  @override
  Set<String> get approvedOrganizationIds => const {};

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Map<String, String> values;
  late TabPreferences tabs;

  setUp(() {
    values = {};
    tabs = TabPreferences(
      LocalStore(
        readString: (key) async => values[key],
        writeString: (key, value) async => values[key] = value,
        removeKey: (key) async => values.remove(key),
      ),
    );
  });

  test('the last tab is saved separately for each user', () async {
    await tabs.save('first', 2);

    expect(await tabs.load('first', tabCount: 5), 2);
    expect(await tabs.load('second', tabCount: 5), isNull);
  });

  test('missing or invalid values are ignored', () async {
    for (final value in ['', 'home', '-1', '5', '2.5']) {
      values['navigation.lastTab.first'] = value;
      expect(
        await tabs.load('first', tabCount: 5),
        isNull,
        reason: 'saved "$value"',
      );
    }
  });

  testWidgets('the app reopens on the last selected tab', (tester) async {
    values['navigation.lastTab.first'] = '1';
    final auth = _FakeAuthProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(create: (_) => auth),
          ChangeNotifierProvider<AdminProvider>(
            create: (_) => _FakeAdminProvider(),
          ),
          ChangeNotifierProvider<ExperienceProvider>(
            create: (_) => _FakeExperienceProvider(),
          ),
          ChangeNotifierProvider<OrganizationProvider>(
            create: (_) => _FakeOrganizationProvider(),
          ),
          ChangeNotifierProvider<VerificationProvider>(
            create: (_) => _FakeVerificationProvider(),
          ),
          ChangeNotifierProvider<SearchProvider>(
            create: (_) => SearchProvider(
              auth,
              preferences: SearchPreferences(
                readString: (_) async => null,
                writeString: (_, _) async {},
              ),
            ),
          ),
        ],
        child: MaterialApp(home: MainShell(tabPreferences: tabs)),
      ),
    );
    await tester.pump();
    await tester.pump();

    int currentTab() => tester
        .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
        .currentIndex;
    expect(currentTab(), 1);

    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Organizations'),
      ),
    );
    await tester.pump();
    expect(currentTab(), 2);
    expect(values['navigation.lastTab.first'], '2');
  });
}
