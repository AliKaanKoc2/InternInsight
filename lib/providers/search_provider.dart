import 'package:flutter/foundation.dart';

import '../screens/search/search_logic.dart';
import 'auth_provider.dart';

class SearchProvider extends ChangeNotifier {
  SearchProvider(this._auth) : _uid = _auth.uid {
    _auth.addListener(_onAuthChanged);
  }

  final AuthProvider _auth;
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
    notifyListeners();
  }

  void setSort(SearchSort sort) {
    if (_sort == sort) return;
    _sort = sort;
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
