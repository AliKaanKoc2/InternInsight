import 'local_store.dart';

/// Remembers the last selected bottom tab of each user.
class TabPreferences {
  TabPreferences([LocalStore? store]) : _store = store ?? LocalStore();

  static const _name = 'navigation.lastTab';

  final LocalStore _store;

  Future<void> save(String uid, int index) {
    return _store.write(uid, _name, '$index');
  }

  /// Returns null when nothing is saved or the tab does not exist.
  Future<int?> load(String uid, {required int tabCount}) async {
    final index = int.tryParse(await _store.read(uid, _name) ?? '');
    if (index == null || index < 0 || index >= tabCount) return null;
    return index;
  }
}
