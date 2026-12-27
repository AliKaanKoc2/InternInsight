import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/user_collection_service.dart';
import '../services/write_result.dart';

class UserCollectionProvider extends ChangeNotifier {
  final UserCollectionService _service = UserCollectionService();

  final String collectionName;
  final String timestampField;

  StreamSubscription<List<String>>? _subscription;
  StreamSubscription<String?>? _authSubscription;

  List<String> _ids = [];
  String? _userId;
  bool _isLoading = true;
  String? _errorMessage;

  List<String> get ids => List.unmodifiable(_ids);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  int get count => _ids.length;

  UserCollectionProvider({
    required this.collectionName,
    required this.timestampField,
  }) {
    _authSubscription = _service.watchUserId().listen(
      _onUserChanged,
      onError: (Object error) {
        _subscription?.cancel();
        _userId = null;
        _ids = [];
        _isLoading = false;
        _errorMessage = 'Unable to load user information.';
        notifyListeners();
      },
    );
  }

  void _onUserChanged(String? userId) {
    _subscription?.cancel();

    _userId = userId;
    _ids = [];
    _errorMessage = null;

    if (userId == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    loadItems();
  }

  void loadItems() {
    final userId = _userId;

    if (userId == null) return;

    _subscription?.cancel();

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _service
        .watchIds(userId, collectionName, timestampField)
        .listen(
          (ids) {
            _ids = ids;
            _isLoading = false;
            _errorMessage = null;
            notifyListeners();
          },
          onError: (Object error) {
            _isLoading = false;
            _errorMessage = 'Unable to load data. Please try again.';
            notifyListeners();
          },
        );
  }

  bool contains(String id) {
    return _ids.contains(id);
  }

  Future<WriteResult> toggle(String id) async {
    final userId = _userId;

    if (userId == null) {
      throw StateError('You must be logged in.');
    }

    if (_isLoading || _errorMessage != null) {
      throw StateError('Data is not available yet.');
    }

    if (contains(id)) return remove(id);

    return _service.addItem(userId, collectionName, id, timestampField);
  }

  Future<WriteResult> remove(String id) async {
    final userId = _userId;

    if (userId == null) {
      throw StateError('You must be logged in.');
    }

    return _service.removeItem(userId, collectionName, id);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }
}

class SavedExperiencesProvider extends UserCollectionProvider {
  SavedExperiencesProvider()
    : super(collectionName: 'savedExperiences', timestampField: 'savedAt');
}

class FollowedOrganizationsProvider extends UserCollectionProvider {
  FollowedOrganizationsProvider()
    : super(
        collectionName: 'followedOrganizations',
        timestampField: 'followedAt',
      );
}
