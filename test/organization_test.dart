import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/mock_data.dart';
import 'package:intern_insight/data/mock_organizations.dart';
import 'package:intern_insight/data/models/organization.dart';

void main() {
  test('round trip preserves the document ID linked to an experience', () {
    final experience = mockExperiences.first;
    final organization = mockOrganizations.singleWhere(
      (item) => item.id == experience.organizationId,
    );
    final data = organization.toMap();
    expect(data.containsKey('id'), isFalse);

    final loaded = Organization.fromMap(organization.id, data);

    expect(loaded.id, organization.id);
    expect(loaded.id, isNotEmpty);
    expect(loaded.id, experience.organizationId);
  });

  for (final value in [null, '', '   ', 42]) {
    test('uses the document ID for embedded id "$value"', () {
      final loaded = Organization.fromMap('doc_001', {'id': value});

      expect(loaded.id, 'doc_001');
    });
  }

  test('keeps a valid legacy ID when it differs from the document ID', () {
    final loaded = Organization.fromMap('doc_001', {'id': 'org_001'});

    expect(loaded.id, 'org_001');
  });
}
