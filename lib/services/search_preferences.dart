import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../screens/search/search_logic.dart';

class SearchPreferences {
  SearchPreferences({
    Future<String?> Function(String)? readString,
    Future<void> Function(String, String)? writeString,
  }) : _readString =
           readString ?? ((key) => SharedPreferencesAsync().getString(key)),
       _writeString =
           writeString ??
           ((key, value) => SharedPreferencesAsync().setString(key, value));

  final Future<String?> Function(String key) _readString;
  final Future<void> Function(String key, String value) _writeString;
  final _writesByUid = <String, Future<void>>{};
  Future<void>? _pendingWrite;

  String _key(String uid) => 'search.preferences.$uid';

  Future<({SearchFilterValues filters, SearchSort sort})?> load(
    String uid,
  ) async {
    if (uid.isEmpty) return null;
    try {
      // A returning account should see its last save even if it was queued.
      final pendingWrite = _writesByUid[uid];
      if (pendingWrite != null) await pendingWrite;
      final value = await _readString(_key(uid));
      if (value == null) return null;

      final snapshot = jsonDecode(value);
      if (snapshot is! Map<String, dynamic> || snapshot['version'] != 1) {
        return null;
      }
      final savedFilters = snapshot['filters'];
      final filters = savedFilters is Map<String, dynamic>
          ? savedFilters
          : const <String, dynamic>{};
      final workType = _string(filters['workType']);
      return (
        filters: SearchFilterValues(
          organizationTypes: _strings(filters['organizationTypes']),
          industries: _strings(filters['industries']),
          technologies: _strings(filters['technologies']),
          country: _string(filters['country']),
          city: _string(filters['city']),
          workType: SearchFilterValues.workTypes.contains(workType)
              ? workType
              : '',
          rating: _rating(filters['ratingMin'], filters['ratingMax']),
          verifiedOnly: filters['verifiedOnly'] == true,
        ),
        sort:
            SearchSort.values.asNameMap()[snapshot['sort']] ??
            SearchSort.mostRelevant,
      );
    } catch (_) {
      // Missing or unreadable storage should not prevent a search.
      return null;
    }
  }

  Future<void> save({
    required String uid,
    required SearchFilterValues filters,
    required SearchSort sort,
  }) {
    if (uid.isEmpty) return Future<void>.value();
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
        await _writeString(_key(uid), jsonEncode(snapshot));
      } catch (_) {
        // Search stays usable and later changes can still be saved.
      }
    });
    _pendingWrite = write;
    _writesByUid[uid] = write;
    return write.whenComplete(() {
      if (_writesByUid[uid] == write) _writesByUid.remove(uid);
    });
  }
}

String _string(Object? value) => value is String ? value.trim() : '';

List<String> _strings(Object? value) => value is List
    ? value.map(_string).where((item) => item.isNotEmpty).toSet().toList()
    : [];

({double start, double end}) _rating(Object? start, Object? end) {
  const bounds = SearchFilterValues.defaultRating;
  if (start is num &&
      end is num &&
      start >= bounds.start &&
      end <= bounds.end &&
      start <= end) {
    return (start: start.toDouble(), end: end.toDouble());
  }
  return bounds;
}
