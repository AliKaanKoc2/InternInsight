import 'dart:async';

import 'package:flutter/foundation.dart';

import '../screens/search/search_logic.dart';
import '../services/search_preferences.dart';
import 'auth_provider.dart';

class SearchProvider extends ChangeNotifier {
  SearchProvider(this._auth, {SearchPreferences? preferences})
    : _preferences = preferences ?? SearchPreferences(),
      _uid = _auth.uid {
    _auth.addListener(_onAuthChanged);
  }

  final AuthProvider _auth;
  final SearchPreferences _preferences;
  String? _uid;
  int _session = 0;
  SearchFilterValues _filters = SearchFilterValues();
  SearchSort _sort = SearchSort.mostRelevant;

  // Invalidate open controls even if the same account signs back in.
  int get session => _session;
  SearchFilterValues get filters => SearchFilterValues.copy(_filters);
  SearchSort get sort => _sort;

  void applyFilters(SearchFilterValues filters) {
    _filters = SearchFilterValues.copy(filters);
    _commit();
  }

  void setSort(SearchSort sort) {
    if (_sort == sort) return;
    _sort = sort;
    _commit();
  }

  void _commit() {
    final uid = _uid;
    if (uid != null && uid.isNotEmpty) {
      unawaited(_preferences.save(uid: uid, filters: _filters, sort: _sort));
    }
    notifyListeners();
  }

  void _onAuthChanged() {
    if (_uid == _auth.uid) return;
    _uid = _auth.uid;
    _session++;
    _filters = SearchFilterValues();
    _sort = SearchSort.mostRelevant;
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
