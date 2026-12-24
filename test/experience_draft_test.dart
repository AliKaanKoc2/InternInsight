import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/models/experience_draft.dart';
import 'package:intern_insight/services/experience_draft_store.dart';
import 'package:intern_insight/services/local_store.dart';

void main() {
  late Map<String, String> values;
  late ExperienceDraftStore drafts;

  setUp(() {
    values = {};
    drafts = ExperienceDraftStore(
      LocalStore(
        readString: (key) async => values[key],
        writeString: (key, value) async => values[key] = value,
        removeKey: (key) async => values.remove(key),
      ),
    );
  });

  test('an unfinished form is restored only for its own user', () async {
    await drafts.save(
      'first',
      const ExperienceDraft(
        fields: {'role': 'SW Intern', 'city': 'Istanbul'},
        rating: 4,
        isAnonymous: true,
        technologies: ['Flutter'],
      ),
    );

    final restored = await drafts.load('first');
    expect(restored?.field('role'), 'SW Intern');
    expect(restored?.field('city'), 'Istanbul');
    expect(restored?.field('salary'), '');
    expect(restored?.rating, 4);
    expect(restored?.isAnonymous, isTrue);
    expect(restored?.technologies, ['Flutter']);

    expect(await drafts.load('second'), isNull);
  });

  test('damaged drafts are ignored or cleaned', () async {
    values['experience.draft.first'] = 'not json';
    expect(await drafts.load('first'), isNull);

    values['experience.draft.first'] = '[1, 2]';
    expect(await drafts.load('first'), isNull);

    values['experience.draft.first'] =
        '{"fields": {"role": 5, "city": "Izmir"}, "rating": 99, '
        '"technologies": ["Dart", 7]}';
    final cleaned = await drafts.load('first');
    expect(cleaned?.fields, {'city': 'Izmir'});
    expect(cleaned?.rating, 0);
    expect(cleaned?.technologies, ['Dart']);
  });

  test('clearing removes the draft and tells open forms', () async {
    await drafts.save('first', const ExperienceDraft(rating: 3));
    final before = ExperienceDraftStore.cleared.value;

    await drafts.clear('first');

    expect(await drafts.load('first'), isNull);
    expect(ExperienceDraftStore.cleared.value, before + 1);
  });
}
