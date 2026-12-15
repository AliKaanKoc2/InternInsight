import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/screens/auth/auth_validators.dart';

void main() {
  test('email normalization trims outer whitespace and ignores case', () {
    const input = ' \tFirst.Last@SabanciUniv.EDU\n';
    expect(normalizeEmail(input), 'first.last@sabanciuniv.edu');
    expect(validateSabanciEmail(input), isNull);
  });

  test('email requires one nonempty local part and the exact domain', () {
    for (final input in [
      null,
      '',
      '   ',
      'name',
      '@sabanciuniv.edu',
      '  @sabanciuniv.edu',
      'first last@sabanciuniv.edu',
      'first\tlast@sabanciuniv.edu',
      'name@@sabanciuniv.edu',
      'name@ sabanciuniv.edu',
      'name@example.org',
      'name@sub.sabanciuniv.edu',
      'name@sabanciunivXedu',
      'name@sabanciuniv.edu.example.org',
    ]) {
      expect(validateSabanciEmail(input), isNotNull, reason: 'Input $input');
    }
  });

  test('login requires a nonblank password with no minimum length', () {
    expect(validateLoginPassword(null), isNotNull);
    expect(validateLoginPassword(''), isNotNull);
    expect(validateLoginPassword(' \t  '), isNotNull);
    expect(validateLoginPassword('x'), isNull);
  });

  test('signup counts the original password including outer spaces', () {
    expect(validateSignupPassword(null), isNotNull);
    expect(validateSignupPassword(''), isNotNull);
    expect(validateSignupPassword('x' * 7), isNotNull);
    expect(validateSignupPassword('x' * 8), isNull);
    expect(validateSignupPassword('x' * 9), isNull);
    expect(validateSignupPassword(' xxxxxx '), isNull);
  });
}
