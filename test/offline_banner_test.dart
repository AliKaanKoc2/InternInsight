import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/providers/experience_provider.dart';
import 'package:intern_insight/widgets/offline_banner.dart';
import 'package:provider/provider.dart';

class _FakeExperienceProvider extends ChangeNotifier
    implements ExperienceProvider {
  @override
  bool isOffline = false;

  @override
  DateTime? lastSyncedAt;

  void setOffline(bool value, {DateTime? since}) {
    isOffline = value;
    lastSyncedAt = since;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('the banner appears offline and disappears online', (
    tester,
  ) async {
    final provider = _FakeExperienceProvider();
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ExperienceProvider>.value(
        value: provider,
        child: MaterialApp(
          builder: (context, child) => OfflineBanner(child: child!),
          home: const Scaffold(body: Text('Saved experiences')),
        ),
      ),
    );
    expect(find.byIcon(Icons.cloud_off), findsNothing);

    provider.setOffline(true, since: DateTime(2026, 12, 24, 14, 5));
    await tester.pump();
    expect(
      find.text('Offline. Showing data from 24 Dec, 14:05.'),
      findsOneWidget,
    );
    expect(find.text('Saved experiences'), findsOneWidget);

    provider.setOffline(true);
    await tester.pump();
    expect(find.textContaining('may be out of date'), findsOneWidget);

    provider.setOffline(false);
    await tester.pump();
    expect(find.byIcon(Icons.cloud_off), findsNothing);
  });
}
