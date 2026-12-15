String normalizeEmail(String email) => email.trim().toLowerCase();

final _sabanciEmail = RegExp(r'^[^@\s]+@sabanciuniv\.edu$');

String? validateSabanciEmail(String? value) {
  if (!_sabanciEmail.hasMatch(normalizeEmail(value ?? ''))) {
    return 'Enter a valid Sabancı email address.';
  }
  return null;
}

String? validateLoginPassword(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Enter your password.';
  }
  return null;
}

String? validateSignupPassword(String? value) {
  if (value == null || value.length < 8) {
    return 'Password must be at least 8 characters';
  }
  return null;
}
