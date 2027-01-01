import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/providers/auth_provider.dart';
import 'package:intern_insight/screens/auth/login_screen.dart';
import 'package:intern_insight/services/auth_service.dart';
import 'package:provider/provider.dart';

class _FakeAuthService extends Fake implements AuthService {
  final sessions = StreamController<String?>.broadcast(sync: true);
  final resets = <String>[];
  int signIns = 0;

  @override
  Stream<String?> watchSession() => sessions.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    signIns++;
    throw AuthFailure.invalidCredentials;
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    resets.add(email);
  }
}

void main() {
  late _FakeAuthService service;

  Future<void> openLogin(WidgetTester tester) async {
    service = _FakeAuthService();
    final auth = AuthProvider(service);
    addTearDown(() async {
      auth.dispose();
      await service.sessions.close();
    });
    service.sessions.add(null);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
  }

  testWidgets('invalid input shows errors without calling the server', (
    tester,
  ) async {
    await openLogin(tester);
    await tester.enterText(find.byType(TextFormField).first, 'me@gmail.com');
    await tester.tap(find.text('Log in'));
    await tester.pump();

    expect(find.text('Enter a valid Sabancı email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(service.signIns, 0);
  });

  testWidgets('a wrong password shows a message', (tester) async {
    await openLogin(tester);
    await tester.enterText(
      find.byType(TextFormField).first,
      'name@sabanciuniv.edu',
    );
    await tester.enterText(find.byType(TextFormField).last, 'wrong-password');
    await tester.tap(find.text('Log in'));
    await tester.pump();
    await tester.pump();

    expect(service.signIns, 1);
    expect(find.text('Check your email and password.'), findsOneWidget);
  });

  testWidgets('forgot password asks for an email, then sends the link', (
    tester,
  ) async {
    await openLogin(tester);
    await tester.tap(find.text('Forgot password?'));
    await tester.pump();
    expect(find.text('Enter your Sabancı email above first.'), findsOneWidget);
    expect(service.resets, isEmpty);

    // Let the first message close so it does not cover the button.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'name@sabanciuniv.edu',
    );
    await tester.tap(find.text('Forgot password?'));
    await tester.pump();
    await tester.pump();

    expect(service.resets, ['name@sabanciuniv.edu']);
    expect(find.textContaining('reset link'), findsOneWidget);
  });
}
