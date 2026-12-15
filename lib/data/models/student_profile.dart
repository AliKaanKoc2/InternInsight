class StudentProfile {
  final String uid;
  final String email;
  final String fullName;
  final String major;
  final int? graduationYear;

  const StudentProfile({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.major,
    required this.graduationYear,
  });

  factory StudentProfile.fromMap(
    String documentId,
    Map<String, Object?>? data,
  ) {
    String readText(String key) {
      final value = data?[key];
      return value is String ? value : '';
    }

    final year = data?['graduationYear'];
    return StudentProfile(
      uid: documentId,
      email: readText('email'),
      fullName: readText('fullName'),
      major: readText('major'),
      graduationYear: year is int ? year : null,
    );
  }

  // The UID belongs in the document path, not in the profile fields.
  Map<String, Object?> toMap() => {
    'email': email,
    'fullName': fullName,
    'major': major,
    'graduationYear': graduationYear,
  };
}
