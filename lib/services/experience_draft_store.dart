import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/models/experience_draft.dart';
import 'local_store.dart';

/// Saves one unfinished Add Experience form per user.
class ExperienceDraftStore {
  ExperienceDraftStore([LocalStore? store]) : _store = store ?? LocalStore();

  static const _name = 'experience.draft';

  /// Changes when a draft is submitted or cleared. The form can be open in the
  /// Add tab and from Profile at the same time, so both listen to this.
  static final ValueNotifier<int> cleared = ValueNotifier<int>(0);

  final LocalStore _store;

  Future<void> save(String uid, ExperienceDraft draft) {
    return _store.write(uid, _name, jsonEncode(draft.toMap()));
  }

  Future<ExperienceDraft?> load(String uid) async {
    final value = await _store.read(uid, _name);
    if (value == null) return null;
    try {
      final data = jsonDecode(value);
      return data is Map<String, dynamic>
          ? ExperienceDraft.fromMap(data)
          : null;
    } on FormatException {
      return null;
    }
  }

  Future<void> clear(String uid) async {
    cleared.value++;
    await _store.remove(uid, _name);
  }
}
