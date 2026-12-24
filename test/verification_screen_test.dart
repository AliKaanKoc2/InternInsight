import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/models/organization.dart';
import 'package:intern_insight/data/models/verification_request.dart';
import 'package:intern_insight/providers/organization_provider.dart';
import 'package:intern_insight/providers/verification_provider.dart';
import 'package:intern_insight/screens/verification/verification_screen.dart';
import 'package:provider/provider.dart';

class _FakeOrganizationProvider extends ChangeNotifier
    implements OrganizationProvider {
  @override
  List<Organization> organizations = _load();

  // Firestore creates new objects for every update.
  static List<Organization> _load() => [
    Organization.fromMap('org_1', {'name': 'Example Company'}),
    Organization.fromMap('org_2', {'name': 'Other Company'}),
  ];

  void receiveUpdate() {
    organizations = _load();
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeVerificationProvider extends ChangeNotifier
    implements VerificationProvider {
  @override
  List<VerificationRequest> get myRequests => const [];

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeOrganizationProvider organizations;
  late _FakeVerificationProvider verification;

  Future<void> openScreen(WidgetTester tester) async {
    organizations = _FakeOrganizationProvider();
    verification = _FakeVerificationProvider();
    addTearDown(organizations.dispose);
    addTearDown(verification.dispose);
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<OrganizationProvider>.value(
            value: organizations,
          ),
          ChangeNotifierProvider<VerificationProvider>.value(
            value: verification,
          ),
        ],
        child: const MaterialApp(home: VerificationScreen()),
      ),
    );
  }

  testWidgets('a live update keeps the selected organization', (tester) async {
    await openScreen(tester);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Example Company').last);
    await tester.pumpAndSettle();

    organizations.receiveUpdate();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Example Company'), findsOneWidget);
  });

  testWidgets('an empty form shows what is missing', (tester) async {
    await openScreen(tester);
    expect(find.text('No verification requests yet.'), findsOneWidget);

    await tester.tap(find.text('Submit request'));
    await tester.pumpAndSettle();

    expect(find.text('Select the organization.'), findsOneWidget);
    expect(find.text('Enter your role.'), findsOneWidget);
    expect(find.text('Upload a document first.'), findsOneWidget);
  });
}
