import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/models/experience.dart';
import 'package:intern_insight/data/models/organization.dart';
import 'package:intern_insight/screens/search/search_logic.dart';

void main() {
  test('alternatives combine across categories using the linked document', () {
    final lab = Organization.fromMap('doc-29', {
      'name': 'North Labs',
      'type': ' Research Institute ',
      'industry': ' Science ',
    });
    final studio = Organization.fromMap('doc-41', {
      'type': 'Company',
      'industry': 'Design',
    });
    Experience item(String id, [Map<String, dynamic> changes = const {}]) =>
        Experience.fromMap(id, {
          'company': 'North Labs',
          'organizationId': ' doc-29 ',
          'location': 'Oslo, Norway',
          'technologies': [' Dart '],
          'workType': ' Hybrid ',
          'rating': 4,
          'isVerified': true,
          ...changes,
        });

    final search = ExperienceSearch(
      query: '  LaB  ',
      organizations: [studio, lab],
      experiences: [
        item('a'),
        item('b', {
          'company': 'Studio',
          'position': 'Lab assistant',
          'organizationId': 'doc-41',
          'technologies': ['SQL'],
          'rating': 4.5,
        }),
        item('wrong-link', {'organizationId': 'North Labs'}),
        item('no-query', {'company': 'Studio'}),
        item('country', {'location': 'Oslo, USA'}),
        item('city', {'location': 'Bergen, Norway'}),
        item('technology', {
          'technologies': ['Rust'],
        }),
        item('work', {'workType': 'Remote'}),
        item('unverified', {'isVerified': false}),
        item('low', {'rating': 2}),
        item('high', {'rating': 5}),
      ],
    );
    final filters = SearchFilterValues(
      organizationTypes: ['Company', 'Research'],
      industries: ['Science', 'Design'],
      technologies: ['SQL', 'Dart'],
      city: 'Oslo',
      country: 'Norway',
      workType: 'Hybrid',
      verifiedOnly: true,
      rating: (start: 4.0, end: 4.5),
    );

    void check(List<String> ids) {
      expect(search.count(filters), ids.length);
      for (final sort in SearchSort.values) {
        final results = search.results(filters, sort);
        expect(results.map((item) => item.id), unorderedEquals(ids));
      }
    }

    check(['a', 'b']);
    filters.industries.remove('Design');
    check(['a']);
    filters.organizationTypes.remove('Research');
    check([]);
    filters.organizationTypes.clear();
    filters.industries.clear();
    check(['a', 'b', 'wrong-link']);
    filters.rating = SearchFilterValues.defaultRating;
    check(['a', 'b', 'wrong-link', 'low', 'high']);
  });

  test('sorts break ties by newest then ID without reordering the source', () {
    Experience item(
      String id,
      String company,
      String role,
      int time,
      int rating,
    ) => Experience.fromMap(id, {
      'company': company,
      'position': role,
      'createdAt': Timestamp.fromMillisecondsSinceEpoch(time),
      'rating': rating,
    });

    final items = [
      item('z', 'Lab One', '', 2, 5),
      item('s', 'Collab', '', 3, 3),
      item('a', '', 'Lab assistant', 2, 5),
      item('p', 'Lab Two', '', 1, 5),
      item('e', '', ' LAB ', 1, 1),
    ];
    final original = List.of(items);
    final filters = SearchFilterValues();
    final search = ExperienceSearch(
      experiences: items,
      organizations: const [],
      query: ' lAb ',
    );
    expect(search.count(filters), 5);
    expect(
      search.results(filters, SearchSort.mostRelevant).map((item) => item.id),
      ['e', 'a', 'z', 'p', 's'],
    );
    expect(search.results(filters, SearchSort.latest).map((item) => item.id), [
      's',
      'a',
      'z',
      'e',
      'p',
    ]);
    expect(
      search.results(filters, SearchSort.topRated).map((item) => item.id),
      ['a', 'z', 'p', 's', 'e'],
    );
    final blank = ExperienceSearch(
      experiences: List.unmodifiable(items.reversed),
      organizations: const [],
      query: '  ',
    );
    final results = blank.results(filters, SearchSort.mostRelevant);
    expect(results.map((item) => item.id), ['s', 'a', 'z', 'e', 'p']);
    expect(items, original);
  });
}
