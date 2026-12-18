import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/providers/auth_provider.dart';
import 'package:intern_insight/screens/auth/auth_wrapper.dart';
import 'package:intern_insight/screens/auth/login_screen.dart';
import 'package:intern_insight/services/auth_service.dart';
import 'package:intern_insight/widgets/state_views.dart';
import 'package:provider/provider.dart';

class _FakeAuthService extends Fake implements AuthService {
  final sessions = StreamController<String?>.broadcast(sync: true);

  @override
  Stream<String?> watchSession() => sessions.stream;
}

void main() {
  testWidgets('AuthWrapper routes signed-out users to login', (tester) async {
    final service = _FakeAuthService();
    final auth = AuthProvider(service);
    addTearDown(() async {
      auth.dispose();
      await service.sessions.close();
    });

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: const MaterialApp(home: AuthWrapper()),
      ),
    );

    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);

    service.sessions.add(null);
    await tester.pump();

    expect(find.byType(LoadingView), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('InternInsight'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Log in'), findsOneWidget);
  });
}
