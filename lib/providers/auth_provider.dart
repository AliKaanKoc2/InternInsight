import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models/student_profile.dart';
import '../screens/auth/auth_validators.dart';
import '../services/auth_service.dart';

enum SessionStatus { resolving, signedOut, signedIn, unavailable }

enum AuthAction { signIn, register, signOut }

enum ProfileStatus {
  idle,
  loading,
  ready,
  incomplete,
  loadFailed,
  saving,
  saveFailed,
}

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    _listen();
  }

  final AuthService _service;
  StreamSubscription<String?>? _subscription;
  bool _disposed = false;
  int _generation = 0;

  SessionStatus _status = SessionStatus.resolving;
  String? _uid;
  AuthAction? _action;
  String? _authError;
  RegistrationResult? _registration;
  StudentProfile? _profile;
  ProfileStatus _profileStatus = ProfileStatus.idle;

  SessionStatus get status => _status;
  String? get uid => _uid;
  AuthAction? get action => _action;
  String? get authError => _authError;
  StudentProfile? get profile => _profile;
  ProfileStatus get profileStatus => _profileStatus;
  bool get isBusy =>
      _action != null ||
      _profileStatus == ProfileStatus.loading ||
      _profileStatus == ProfileStatus.saving;

  String? get profileError => switch (_profileStatus) {
    ProfileStatus.loadFailed => 'Could not load your profile. Try again.',
    ProfileStatus.saveFailed => 'Could not save your profile. Retry saving.',
    _ => null,
  };

  void _listen() {
    try {
      _subscription = _service.watchSession().listen(
        _onSession,
        onError: (Object _) => _sessionUnavailable(),
        onDone: _sessionUnavailable,
      );
    } catch (_) {
      _sessionUnavailable();
    }
  }

  void retrySession() {
    if (_disposed || _status != SessionStatus.unavailable) return;
    _subscription?.cancel();
    _status = SessionStatus.resolving;
    _authError = null;
    _listen();
    notifyListeners();
  }

  void _clearSession() {
    // Invalidate outstanding work even if the same UID signs in again.
    _generation++;
    _uid = null;
    _action = null;
    _registration = null;
    _authError = null;
    _profile = null;
    _profileStatus = ProfileStatus.idle;
  }

  void _sessionUnavailable() {
    if (_disposed) return;
    _clearSession();
    _status = SessionStatus.unavailable;
    _authError = 'Could not check your session. Try again.';
    notifyListeners();
  }

  void _onSession(String? uid) {
    if (_disposed) return;
    final next = uid == null ? SessionStatus.signedOut : SessionStatus.signedIn;
    if (_status == next && _uid == uid) return;

    // The first sign-in event during registration may precede the write.
    final registering =
        _action == AuthAction.register && _uid == null && uid != null;
    if (!registering) _clearSession();
    _uid = uid;
    _status = next;
    if (registering) {
      _finishRegistration();
    } else if (uid != null) {
      unawaited(reloadProfile());
    } else {
      notifyListeners();
    }
  }

  Future<void> signIn({required String email, required String password}) =>
      _runAuth(AuthAction.signIn, () async {
        await _service.signIn(email: normalizeEmail(email), password: password);
        return null;
      });

  Future<void> register({
    required String email,
    required String password,
    required String fullName,
    required String major,
    required int graduationYear,
  }) => _runAuth(
    AuthAction.register,
    () => _service.register(
      email: normalizeEmail(email),
      password: password,
      fullName: fullName.trim(),
      major: major.trim(),
      graduationYear: graduationYear,
    ),
  );

  Future<void> signOut() => _runAuth(AuthAction.signOut, () async {
    await _service.signOut();
    return null;
  });

  /// Returns null on success, or a message for the user.
  Future<String?> sendPasswordReset(String email) async {
    try {
      await _service.sendPasswordReset(email: normalizeEmail(email));
      return null;
    } catch (error) {
      return switch (error) {
        // Do not reveal whether an account exists for this email.
        AuthFailure.invalidCredentials => null,
        AuthFailure.network => 'Check your connection and try again.',
        AuthFailure.tooManyAttempts => 'Too many attempts. Try again later.',
        _ => 'Could not send the email. Try again.',
      };
    }
  }

  Future<void> _runAuth(
    AuthAction action,
    Future<RegistrationResult?> Function() request,
  ) async {
    final requiredStatus = action == AuthAction.signOut
        ? SessionStatus.signedIn
        : SessionStatus.signedOut;
    if (_disposed || _action != null || _status != requiredStatus) return;
    final generation = _generation;
    _action = action;
    _authError = null;
    notifyListeners();
    try {
      final result = await request();
      if (generation != _generation) return;
      // Successful commands wait for the stream to confirm the session.
      if (result != null) {
        _registration = result;
        _finishRegistration();
      }
    } catch (error) {
      if (generation != _generation) return;
      _action = null;
      if (action == AuthAction.register && _uid != null) {
        await reloadProfile();
        return;
      }
      _authError = switch (error) {
        AuthFailure.invalidCredentials => 'Check your email and password.',
        AuthFailure.emailInUse => 'Email already registered. Try logging in.',
        AuthFailure.weakPassword => 'Choose a stronger password.',
        AuthFailure.network => 'Check your connection and try again.',
        AuthFailure.tooManyAttempts => 'Too many attempts. Try again later.',
        _ => 'Could not complete the request. Try again.',
      };
      notifyListeners();
    }
  }

  void _finishRegistration() {
    final result = _registration;
    if (_uid == null || result == null) {
      notifyListeners();
      return;
    }
    _registration = null;
    _action = null;
    if (result.profile.uid != _uid) {
      unawaited(reloadProfile());
      return;
    }
    _setProfile(result.profile, saved: result.saved);
  }

  void _setProfile(StudentProfile? profile, {bool saved = true}) {
    _profile = profile;
    if (!saved) {
      _profileStatus = ProfileStatus.saveFailed;
    } else if (profile == null ||
        profile.email.trim().isEmpty ||
        profile.fullName.trim().isEmpty ||
        profile.major.trim().isEmpty ||
        profile.graduationYear == null) {
      _profileStatus = ProfileStatus.incomplete;
    } else {
      _profileStatus = ProfileStatus.ready;
    }
    notifyListeners();
  }

  Future<void> reloadProfile() async {
    final uid = _uid;
    if (_disposed || uid == null || isBusy) return;
    final generation = _generation;
    _profileStatus = ProfileStatus.loading;
    notifyListeners();
    try {
      final profile = await _service.loadProfile(uid);
      if (generation != _generation) return;
      if (profile != null && profile.uid != uid) {
        throw StateError('Profile does not match the session');
      }
      _setProfile(profile);
    } catch (_) {
      if (generation != _generation) return;
      _profileStatus = ProfileStatus.loadFailed;
      notifyListeners();
    }
  }

  Future<void> saveProfile(StudentProfile profile) async {
    if (_disposed || profile.uid != _uid || isBusy) return;
    final generation = _generation;
    _profileStatus = ProfileStatus.saving;
    notifyListeners();
    try {
      await _service.saveProfile(profile);
    } catch (_) {
      if (generation == _generation) _setProfile(profile, saved: false);
      return;
    }
    if (generation == _generation) _setProfile(profile);
  }

  Future<void> retryProfileSave() async {
    if (_profileStatus == ProfileStatus.saveFailed) {
      await saveProfile(_profile!);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _subscription?.cancel();
    super.dispose();
  }
}
