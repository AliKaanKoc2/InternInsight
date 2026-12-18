import 'dart:async';

import 'package:flutter/foundation.dart';

import '../screens/search/search_logic.dart';
import '../services/search_preferences.dart';
import 'auth_provider.dart';

class SearchProvider extends ChangeNotifier {
  SearchProvider(this._auth, {SearchPreferences? preferences})
    : _preferences = preferences ?? SearchPreferences() {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthProvider _auth;
  final SearchPreferences _preferences;
  String? _uid;
  int _session = 0;
  SearchFilterValues _filters = SearchFilterValues();
  SearchSort _sort = SearchSort.mostRelevant;
  bool _hydrating = false;
  bool _filtersEdited = false;
  bool _sortEdited = false;

  // Invalidate open controls even if the same account signs back in.
  int get session => _session;
  SearchFilterValues get filters => SearchFilterValues.copy(_filters);
  SearchSort get sort => _sort;
  bool get isRestoring => _hydrating;

  void applyFilters(SearchFilterValues filters) {
    _filters = SearchFilterValues.copy(filters);
    if (_hydrating) _filtersEdited = true;
    _commit();
  }

  void setSort(SearchSort sort) {
    if (_sort == sort && (!_hydrating || _sortEdited)) return;
    _sort = sort;
    if (_hydrating) _sortEdited = true;
    _commit();
  }

  void _commit() {
    final uid = _uid;
    if (uid != null && !_hydrating) _save(uid);
    notifyListeners();
  }

  void _save(String uid) {
    unawaited(_preferences.save(uid: uid, filters: _filters, sort: _sort));
  }

  Future<void> _restore(String uid, int session) async {
    final saved = await _preferences.load(uid);
    if (session != _session) return;

    // An early edit wins for its own control. The other setting can restore.
    if (saved != null) {
      if (!_filtersEdited) _filters = saved.filters;
      if (!_sortEdited) _sort = saved.sort;
    }
    _hydrating = false;
    if (_filtersEdited || _sortEdited) _save(uid);
    notifyListeners();
  }

  void _onAuthChanged() {
    final authUid = _auth.uid;
    final uid = authUid == '' ? null : authUid;
    if (_uid == uid) return;
    _uid = uid;
    _session++;
    _filters = SearchFilterValues();
    _sort = SearchSort.mostRelevant;
    _hydrating = uid != null;
    _filtersEdited = false;
    _sortEdited = false;
    if (uid != null) unawaited(_restore(uid, _session));
    notifyListeners();
  }

  @override
  void dispose() {
    _session++;
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
