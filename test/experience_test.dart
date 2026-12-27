import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/models/experience.dart';

void main() {
  test('missing and wrong fields become default values', () {
    final empty = Experience.fromMap('one', {});
    expect(empty.company, '');
    expect(empty.rating, 0);
    expect(empty.technologies, isEmpty);
    expect(empty.isVerified, isFalse);

    final wrong = Experience.fromMap('two', {
      'company': 42,
      'position': 'Developer',
      'rating': 'five',
      'isAnonymous': 'yes',
      'technologies': ['Dart', 7, null],
      'pros': 'none',
    });
    expect(wrong.company, '');
    expect(wrong.position, 'Developer');
    expect(wrong.rating, 0);
    expect(wrong.isAnonymous, isFalse);
    expect(wrong.technologies, ['Dart']);
    expect(wrong.pros, isEmpty);
  });

  test('an experience waiting for the server counts as the newest', () {
    final older = Experience.fromMap('older', {
      'createdAt': Timestamp.fromDate(DateTime(2024, 12, 1)),
    });
    final waiting = Experience.fromMap('new', {
      'createdAt': null,
    }, isPending: true);
    final broken = Experience.fromMap('broken', {'createdAt': null});

    expect(waiting.createdAt.isAfter(older.createdAt), isTrue);
    expect(broken.createdAt.isBefore(older.createdAt), isTrue);
  });
}
