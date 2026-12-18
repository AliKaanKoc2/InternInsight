import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../screens/search/search_logic.dart';

class SearchPreferences {
  SearchPreferences({Future<void> Function(String, String)? writeString})
    : _writeString =
          writeString ??
          ((key, value) => SharedPreferencesAsync().setString(key, value));

  final Future<void> Function(String key, String value) _writeString;
  Future<void>? _pendingWrite;

  Future<void> save({
    required String uid,
    required SearchFilterValues filters,
    required SearchSort sort,
  }) {
    final snapshot = {
      'version': 1,
      'sort': sort.name,
      'filters': {
        'organizationTypes': List.of(filters.organizationTypes),
        'industries': List.of(filters.industries),
        'technologies': List.of(filters.technologies),
        'country': filters.country,
        'city': filters.city,
        'workType': filters.workType,
        'ratingMin': filters.rating.start,
        'ratingMax': filters.rating.end,
        'verifiedOnly': filters.verifiedOnly,
      },
    };
    final write = (_pendingWrite ?? Future<void>.value()).then((_) async {
      try {
        await _writeString('search.preferences.$uid', jsonEncode(snapshot));
      } catch (_) {
        // Search stays usable and later changes can still be saved.
      }
    });
    _pendingWrite = write;
    return write;
  }
}
