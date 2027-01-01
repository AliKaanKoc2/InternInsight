import '../data/models/student_profile.dart';

enum AuthFailure implements Exception {
  invalidCredentials,
  emailInUse,
  weakPassword,
  network,
  tooManyAttempts,
}

/// A created account can have a profile that still needs to be saved.
typedef RegistrationResult = ({StudentProfile profile, bool saved});

abstract interface class AuthService {
  /// Emit the current UID (or null) on listen, then every session change.
  Stream<String?> watchSession();

  Future<void> signIn({required String email, required String password});

  /// Throw on account creation failure. If only the profile write fails,
  /// return the assigned UID and profile with saved set to false.
  Future<RegistrationResult> register({
    required String email,
    required String password,
    required String fullName,
    required String major,
    required int graduationYear,
  });

  /// Send an email with a link for choosing a new password.
  Future<void> sendPasswordReset({required String email});

  Future<StudentProfile?> loadProfile(String uid);

  /// Write only for the current session's UID. Retrying must be safe.
  Future<void> saveProfile(StudentProfile profile);

  Future<void> signOut();
}
