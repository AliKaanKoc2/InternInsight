import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/screens/experience/experience_validators.dart';

void main() {
  test('accepts real dates only', () {
    expect(validateStartDate('01/07/2026'), isNull);
    expect(validateStartDate('29/02/2024'), isNull);

    for (final value in [
      null,
      '',
      'July',
      '31/02/2026',
      '29/02/2026',
      '10/13/2026',
      '00/07/2026',
      '1/7/26',
    ]) {
      expect(validateStartDate(value), isNotNull, reason: '$value');
    }
    expect(validateStartDate('01/07/1999'), contains('2000-2030'));
  });

  test('the end date cannot be before the start date', () {
    expect(validateEndDate('28/08/2026', '01/07/2026'), isNull);
    expect(validateEndDate('01/07/2026', '01/07/2026'), isNull);
    expect(validateEndDate('30/06/2026', '01/07/2026'), contains('Before'));
    expect(validateEndDate('31/06/2026', '01/07/2026'), contains('real'));
  });
}
