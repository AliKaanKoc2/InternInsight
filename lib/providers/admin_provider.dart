import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/admin_service.dart';

class AdminProvider extends ChangeNotifier {
  final AdminService _service = AdminService();

  StreamSubscription<String?>? _authSubscription;
  StreamSubscription<bool>? _adminSubscription;

  bool _isAdmin = false;
  bool _isLoading = true;
  String? _errorMessage;

  String? _currentUid;
  int _generation = 0;

  bool get isAdmin => _isAdmin;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  AdminProvider() {
    _authSubscription = _service.watchUserId().listen(
      _onUserChanged,
      onError: (Object error) {
        _generation++;
        _adminSubscription?.cancel();
        _currentUid = null;
        _isAdmin = false;
        _isLoading = false;
        _errorMessage = 'Unable to load user information.';
        notifyListeners();
      },
    );
  }

  void _onUserChanged(String? uid) {
    _currentUid = uid;
    loadAdminStatus();
  }

  void loadAdminStatus() {
    final generation = ++_generation;

    _adminSubscription?.cancel();
    _adminSubscription = null;

    _isAdmin = false;
    _errorMessage = null;

    final uid = _currentUid;

    if (uid == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    _adminSubscription = _service
        .watchAdminStatus(uid)
        .listen(
          (isAdmin) {
            if (generation != _generation) return;

            _isAdmin = isAdmin;
            _isLoading = false;
            _errorMessage = null;

            notifyListeners();
          },
          onError: (Object error) {
            if (generation != _generation) return;

            _isAdmin = false;
            _isLoading = false;
            _errorMessage = 'Unable to check admin privileges.';

            notifyListeners();
          },
        );
  }

  @override
  void dispose() {
    _generation++;
    _authSubscription?.cancel();
    _adminSubscription?.cancel();
    super.dispose();
  }
}
