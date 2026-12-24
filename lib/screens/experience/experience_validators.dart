/// Reads dd/mm/yyyy. Returns null for anything that is not a real date,
/// for example 31/02/2026.
DateTime? parseDate(String? value) {
  final parts = (value ?? '').trim().split('/');
  if (parts.length != 3 || parts[2].length != 4) return null;

  final day = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final year = int.tryParse(parts[2]);
  if (day == null || month == null || year == null) return null;

  // DateTime turns 31 February into 3 March, so check that nothing moved.
  final date = DateTime(year, month, day);
  return date.day == day && date.month == month && date.year == year
      ? date
      : null;
}

String? validateStartDate(String? value) {
  final date = parseDate(value);
  if (date == null) return 'Use a real dd/mm/yyyy.';
  if (date.year < 2000 || date.year > 2030) return 'Year: 2000-2030.';
  return null;
}

String? validateEndDate(String? value, String startText) {
  final error = validateStartDate(value);
  if (error != null) return error;

  final start = parseDate(startText);
  if (start != null && parseDate(value)!.isBefore(start)) {
    return 'Before the start.';
  }
  return null;
}
