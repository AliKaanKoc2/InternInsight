import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:intern_insight/data/models/student_profile.dart';
import 'package:intern_insight/providers/auth_provider.dart';
import 'package:intern_insight/services/auth_service.dart';

StudentProfile profileFor(String uid) => StudentProfile(
  uid: uid,
  email: 'name@sabanciuniv.edu',
  fullName: 'Example Student',
  major: 'Management',
  graduationYear: 2029,
);

class FakeAuthService implements AuthService {
  final sessions = StreamController<String?>.broadcast(sync: true);
  final loads = <String>[];
  final saves = <StudentProfile>[];
  int signIns = 0;
  int registrations = 0;
  int signOuts = 0;
  final resets = <String>[];
  bool inputsPreserved = false;

  Future<void> Function() onSignIn = () async {};
  Future<void> Function() onSignOut = () async {};
  Future<StudentProfile?> Function(String) onLoad = (uid) async =>
      profileFor(uid);
  Future<void> Function() onSave = () async {};
  Future<void> Function() onReset = () async {};
  final registration = Completer<RegistrationResult>();

  @override
  Stream<String?> watchSession() => sessions.stream;

  @override
  Future<void> signIn({required String email, required String password}) {
    signIns++;
    inputsPreserved = email == 'name@sabanciuniv.edu' && password == ' xxxxxx ';
    return onSignIn();
  }

  @override
  Future<RegistrationResult> register({
    required String email,
    required String password,
    required String fullName,
    required String major,
    required int graduationYear,
  }) {
    registrations++;
    inputsPreserved =
        email == 'name@sabanciuniv.edu' &&
        password == ' xxxxxx ' &&
        fullName == 'Example Student' &&
        major == 'Management' &&
        graduationYear == 2029;
    return registration.future;
  }

  @override
  Future<void> sendPasswordReset({required String email}) {
    resets.add(email);
    return onReset();
  }

  @override
  Future<StudentProfile?> loadProfile(String uid) {
    loads.add(uid);
    return onLoad(uid);
  }

  @override
  Future<void> saveProfile(StudentProfile profile) {
    saves.add(profile);
    return onSave();
  }

  @override
  Future<void> signOut() {
    signOuts++;
    return onSignOut();
  }
}

void main() {
  late FakeAuthService service;
  late AuthProvider auth;

  setUp(() {
    service = FakeAuthService();
    auth = AuthProvider(service);
  });

  tearDown(() async {
    auth.dispose();
    await service.sessions.close();
  });

  Future<void> login() =>
      auth.signIn(email: ' Name@SabanciUniv.EDU ', password: ' xxxxxx ');

  Future<void> signup() => auth.register(
    email: ' Name@SabanciUniv.EDU ',
    password: ' xxxxxx ',
    fullName: ' Example Student ',
    major: 'Management',
    graduationYear: 2029,
  );

  test(
    'waits for the first event and resolves signed out without a read',
    () async {
      expect(auth.status, SessionStatus.resolving);
      await login();
      expect(service.signIns, 0);
      service.sessions.add(null);
      expect(auth.status, SessionStatus.signedOut);
      expect(auth.profile, isNull);
      expect(service.loads, isEmpty);
    },
  );

  test('a restored session loads its profile once', () async {
    service.sessions.add('a');
    service.sessions.add('a');
    expect(auth.status, SessionStatus.signedIn);
    expect(auth.profileStatus, ProfileStatus.loading);
    await pumpEventQueue();
    expect(service.loads, ['a']);
    expect(auth.profile?.uid, 'a');
    expect(auth.profileStatus, ProfileStatus.ready);
  });

  test('login waits for the stream and blocks duplicate commands', () async {
    service.sessions.add(null);
    final first = login();
    await login();
    await first;
    await signup();
    expect(service.signIns, 1);
    expect(service.registrations, 0);
    expect(service.inputsPreserved, isTrue);
    expect(auth.status, SessionStatus.signedOut);
    expect(auth.action, AuthAction.signIn);
    service.sessions.add('a');
    await pumpEventQueue();
    expect(auth.uid, 'a');
    expect(auth.isBusy, isFalse);
    expect(auth.profile?.uid, 'a');
  });

  test('a late login error cannot override a confirmed session', () async {
    final command = Completer<void>();
    service.onSignIn = () => command.future;
    service.sessions.add(null);
    final pending = login();
    service.sessions.add('a');
    command.completeError(AuthFailure.network);
    await pending;
    expect(auth.uid, 'a');
    expect(auth.profile?.uid, 'a');
    expect(auth.authError, isNull);
  });

  test('login errors are safe, actionable and retryable', () async {
    service.sessions.add(null);
    service.onSignIn = () async => throw AuthFailure.invalidCredentials;
    await login();
    expect(auth.authError, contains('email and password'));
    expect(auth.profileError, isNull);
    expect(auth.isBusy, isFalse);
    service.onSignIn = () async => throw StateError('internal details');
    await login();
    expect(auth.authError, isNotNull);
    expect(auth.authError, isNot(contains('internal details')));
    service.onSignIn = () async {};
    await login();
    expect(auth.authError, isNull);
    expect(service.signIns, 3);
  });

  test(
    'session before registration waits for the write without a premature read',
    () async {
      service.sessions.add(null);
      final first = signup();
      await signup();
      service.sessions.add('a');
      expect(auth.status, SessionStatus.signedIn);
      expect(auth.action, AuthAction.register);
      expect(auth.profile, isNull);
      expect(service.inputsPreserved, isTrue);
      expect(service.registrations, 1);
      service.registration.complete((profile: profileFor('a'), saved: true));
      await first;
      expect(service.loads, isEmpty);
      expect(auth.profileStatus, ProfileStatus.ready);
      expect(auth.isBusy, isFalse);
    },
  );

  test('registration before the session cannot sign in by itself', () async {
    service.sessions.add(null);
    service.registration.complete((profile: profileFor('a'), saved: true));
    await signup();
    expect(auth.status, SessionStatus.signedOut);
    expect(auth.profile, isNull);
    expect(auth.isBusy, isTrue);
    service.sessions.add('a');
    expect(auth.profile?.uid, 'a');
    expect(auth.isBusy, isFalse);
  });

  test('a pending draft can never be saved to a different session', () async {
    service.sessions.add(null);
    service.registration.complete((profile: profileFor('a'), saved: false));
    await signup();
    service.sessions.add('b');
    await pumpEventQueue();
    await auth.retryProfileSave();
    expect(auth.profile?.uid, 'b');
    expect(service.loads, ['b']);
    expect(service.saves, isEmpty);
  });

  test('failed account creation stays signed out', () async {
    service.sessions.add(null);
    final request = signup();
    service.registration.completeError(AuthFailure.emailInUse);
    await request;
    expect(auth.authError, contains('already registered'));
    expect(auth.status, SessionStatus.signedOut);
    expect(auth.profileError, isNull);
    expect(auth.isBusy, isFalse);
  });

  test('partial registration retries only the profile save', () async {
    service.sessions.add(null);
    final request = signup();
    service.sessions.add('a');
    final draft = profileFor('a');
    service.registration.complete((profile: draft, saved: false));
    await request;
    expect(auth.status, SessionStatus.signedIn);
    expect(auth.authError, isNull);
    expect(auth.profileStatus, ProfileStatus.saveFailed);
    service.onSave = () async => throw StateError('private detail');
    await auth.retryProfileSave();
    expect(auth.profileError, contains('Retry saving'));
    service.onSave = () async {};
    final retry = auth.retryProfileSave();
    await auth.retryProfileSave();
    await retry;
    expect(service.saves, [draft, draft]);
    expect(service.registrations, 1);
    expect(auth.profileStatus, ProfileStatus.ready);
    expect(auth.profileError, isNull);
  });

  test(
    'profile read failures, missing and incomplete data can be repaired',
    () async {
      service.onLoad = (_) async => throw StateError('private detail');
      service.sessions.add('a');
      await pumpEventQueue();
      expect(auth.status, SessionStatus.signedIn);
      expect(auth.authError, isNull);
      expect(auth.profileStatus, ProfileStatus.loadFailed);
      expect(auth.profileError, isNot(contains('private detail')));
      service.onLoad = (_) async => null;
      await auth.reloadProfile();
      expect(auth.profileStatus, ProfileStatus.incomplete);
      service.onLoad = (uid) async =>
          StudentProfile.fromMap(uid, {'major': 'Management'});
      await auth.reloadProfile();
      expect(auth.profileStatus, ProfileStatus.incomplete);
      await auth.saveProfile(profileFor('b'));
      expect(service.saves, isEmpty);
      await auth.saveProfile(profileFor('a'));
      expect(auth.profileStatus, ProfileStatus.ready);
    },
  );

  test(
    'logout failure preserves the session, success waits for the stream',
    () async {
      service.sessions.add('a');
      await pumpEventQueue();
      service.onSignOut = () async => throw AuthFailure.network;
      await auth.signOut();
      expect(auth.authError, contains('connection'));
      expect(auth.uid, 'a');
      service.onSignOut = () async {};
      await auth.signOut();
      await auth.signOut();
      expect(service.signOuts, 2);
      expect(auth.profile?.uid, 'a');
      service.sessions.add(null);
      expect(auth.status, SessionStatus.signedOut);
      expect(auth.profile, isNull);
      expect(auth.authError, isNull);
      expect(auth.isBusy, isFalse);
    },
  );

  test(
    'a late load after logout cannot replace a new session for the same UID',
    () async {
      final read = Completer<StudentProfile?>();
      service.onLoad = (_) => read.future;
      service.sessions.add('a');
      await auth.signOut();
      service.sessions.add(null);
      service.onLoad = (_) async => null;
      service.sessions.add('a');
      read.complete(profileFor('a'));
      await pumpEventQueue();
      expect(auth.profile, isNull);
      expect(auth.profileStatus, ProfileStatus.incomplete);
    },
  );

  test(
    'switching users discards a late registration and profile save',
    () async {
      service.sessions.add(null);
      final request = signup();
      service.sessions.add('a');
      service.sessions.add('b');
      service.registration.complete((profile: profileFor('a'), saved: false));
      await request;
      expect(auth.profile?.uid, 'b');
      final write = Completer<void>();
      service.onSave = () => write.future;
      final save = auth.saveProfile(profileFor('b'));
      service.sessions.add('c');
      write.completeError(StateError('late error'));
      await save;
      expect(auth.profile?.uid, 'c');
      expect(auth.profileError, isNull);
    },
  );

  test(
    'session errors clear stale state and allow a fresh subscription',
    () async {
      service.sessions.add('a');
      service.sessions.addError(StateError('private detail'));
      await pumpEventQueue();
      expect(auth.status, SessionStatus.unavailable);
      expect(auth.uid, isNull);
      expect(auth.profile, isNull);
      expect(auth.authError, contains('check your session'));
      auth.retrySession();
      expect(auth.status, SessionStatus.resolving);
      service.sessions.add(null);
      expect(auth.authError, isNull);
      expect(auth.status, SessionStatus.signedOut);
    },
  );

  test('password reset hides unknown accounts and explains failures', () async {
    expect(await auth.sendPasswordReset(' Name@SabanciUniv.EDU '), isNull);
    expect(service.resets, ['name@sabanciuniv.edu']);

    service.onReset = () async => throw AuthFailure.invalidCredentials;
    expect(await auth.sendPasswordReset('name@sabanciuniv.edu'), isNull);

    service.onReset = () async => throw AuthFailure.network;
    expect(
      await auth.sendPasswordReset('name@sabanciuniv.edu'),
      contains('connection'),
    );
  });

  test('disposal cancels listening and ignores late work', () async {
    final other = FakeAuthService();
    final provider = AuthProvider(other);
    final read = Completer<StudentProfile?>();
    other.onLoad = (_) => read.future;
    var notifications = 0;
    provider.addListener(() => notifications++);
    other.sessions.add('a');
    expect(notifications, 1);
    provider.dispose();
    expect(other.sessions.hasListener, isFalse);
    other.sessions.add('b');
    read.complete(profileFor('a'));
    provider.retrySession();
    await provider.signOut();
    await pumpEventQueue();
    expect(other.sessions.hasListener, isFalse);
    expect(other.signOuts, 0);
    expect(other.loads, ['a']);
    expect(provider.profile, isNull);
    expect(notifications, 1);
    await other.sessions.close();
  });
}
