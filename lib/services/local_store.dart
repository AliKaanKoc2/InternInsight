import 'package:shared_preferences/shared_preferences.dart';

/// Small values kept on the device with Shared Preferences.
///
/// Every key ends with the user's UID, so two accounts on the same phone
/// never read each other's values. Storage problems never reach the screens:
/// a failed read returns null and a failed write is skipped.
class LocalStore {
  LocalStore({
    Future<String?> Function(String key)? readString,
    Future<void> Function(String key, String value)? writeString,
    Future<void> Function(String key)? removeKey,
  }) : _readString =
           readString ?? ((key) => SharedPreferencesAsync().getString(key)),
       _writeString =
           writeString ??
           ((key, value) => SharedPreferencesAsync().setString(key, value)),
       _removeKey = removeKey ?? ((key) => SharedPreferencesAsync().remove(key));

  final Future<String?> Function(String key) _readString;
  final Future<void> Function(String key, String value) _writeString;
  final Future<void> Function(String key) _removeKey;

  String _key(String uid, String name) => '$name.$uid';

  Future<String?> read(String uid, String name) async {
    if (uid.isEmpty) return null;
    try {
      return await _readString(_key(uid, name));
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String uid, String name, String value) async {
    if (uid.isEmpty) return;
    try {
      await _writeString(_key(uid, name), value);
    } catch (_) {
      // The app keeps working without the saved value.
    }
  }

  Future<void> remove(String uid, String name) async {
    if (uid.isEmpty) return;
    try {
      await _removeKey(_key(uid, name));
    } catch (_) {
      // Nothing to clean up.
    }
  }
}
