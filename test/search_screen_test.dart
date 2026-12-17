import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/models/experience.dart';
import 'package:intern_insight/providers/experience_provider.dart';
import 'package:intern_insight/screens/search/search_screen.dart';
import 'package:intern_insight/widgets/experience_card.dart';
import 'package:intern_insight/widgets/state_views.dart';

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

  Future<void> openSearch(WidgetTester tester) async {
    await tester.pumpWidget(
      SearchScreen.testApp(
        provider: provider,
        detailBuilder: (context) {
          expect(ModalRoute.of(context)!.settings.arguments, same(south));
          return const Text('Experience detail');
        },
      ),
    );
  }

  setUp(() {
    provider = _FakeExperienceProvider();
    addTearDown(provider.dispose);
  });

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
