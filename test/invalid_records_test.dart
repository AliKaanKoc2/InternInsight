import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/models/organization.dart';
import 'package:intern_insight/data/models/verification_request.dart';

void main() {
  test('an organization with missing or wrong fields still loads', () {
    final empty = Organization.fromMap('org_1', {});
    expect(empty.id, 'org_1');
    expect(empty.name, '');
    expect(empty.rating, 0);

    final wrong = Organization.fromMap('org_2', {
      'name': 42,
      'industry': 'Software',
      'rating': 'high',
      'experienceCount': 3.0,
    });
    expect(wrong.name, '');
    expect(wrong.industry, 'Software');
    expect(wrong.rating, 0);
    expect(wrong.experienceCount, 3);
  });

  test('a request with an unknown status is never treated as approved', () {
    for (final status in [null, 1, 'approved?']) {
      final request = VerificationRequest.fromMap('r', {
        'status': status,
        'rejectReason': 7,
        'submittedAt': 'yesterday',
      });
      expect(request.status, 'Pending');
      expect(request.rejectReason, isNull);
      expect(request.submittedAt, '');
    }
    expect(
      VerificationRequest.fromMap('r', {'status': 'Approved'}).status,
      'Approved',
    );
  });
}
