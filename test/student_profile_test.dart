import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/models/student_profile.dart';

void main() {
  test('profile round trip uses the document ID and only profile fields', () {
    const fields = {
      'email': 'name@sabanciuniv.edu',
      'fullName': 'Example Student',
      'major': 'Management',
      'graduationYear': 2029,
    };
    final profile = StudentProfile.fromMap('document-id', {
      ...fields,
      'uid': 'ignored',
      'password': true,
      'token': true,
      'isAdmin': true,
    });

    expect(profile.uid, 'document-id');
    expect(profile.toMap(), fields);

    final restored = StudentProfile.fromMap(profile.uid, profile.toMap());
    expect(restored.uid, profile.uid);
    expect(restored.email, fields['email']);
    expect(restored.fullName, fields['fullName']);
    expect(restored.major, fields['major']);
    expect(restored.graduationYear, fields['graduationYear']);
  });

  test('missing documents and empty maps have safe defaults', () {
    for (final data in <Map<String, Object?>?>[null, {}]) {
      final profile = StudentProfile.fromMap('document-id', data);
      expect(profile.uid, 'document-id');
      expect(profile.toMap(), {
        'email': '',
        'fullName': '',
        'major': '',
        'graduationYear': null,
      });
    }
  });

  test('null and malformed fields do not affect valid fields', () {
    final profile = StudentProfile.fromMap('document-id', {
      'email': 42,
      'fullName': null,
      'major': 'Management',
      'graduationYear': 2029.5,
    });
    expect(profile.email, isEmpty);
    expect(profile.fullName, isEmpty);
    expect(profile.major, 'Management');
    expect(profile.graduationYear, isNull);
  });
}
