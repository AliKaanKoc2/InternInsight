import 'local_store.dart';

/// Remembers when each user last received the experience list from the server.
/// The list itself is cached by Firestore; this is the "Last updated" time.
class SyncTimeStore {
  SyncTimeStore([LocalStore? store]) : _store = store ?? LocalStore();

  static const _name = 'experiences.lastSync';

  final LocalStore _store;

  Future<void> save(String uid, DateTime time) {
    return _store.write(uid, _name, time.toIso8601String());
  }

  /// Returns null when nothing valid is saved.
  Future<DateTime?> load(String uid) async {
    return DateTime.tryParse(await _store.read(uid, _name) ?? '');
  }
}
