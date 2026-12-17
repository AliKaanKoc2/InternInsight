import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models/organization.dart';
import '../services/organization_service.dart';

class OrganizationProvider extends ChangeNotifier {
  final OrganizationService _service = OrganizationService();

  StreamSubscription<String?>? _authSubscription;
  StreamSubscription<List<Organization>>? _subscription;

  List<Organization> _organizations = [];
  bool _isLoading = true;
  String? _errorMessage;

  List<Organization> get organizations => List.unmodifiable(_organizations);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  OrganizationProvider() {
    // Start loading when a user logs in, clear the list on logout.
    _authSubscription = _service.watchUserId().listen((userId) {
      _subscription?.cancel();
      _organizations = [];
      _errorMessage = null;

      if (userId == null) {
        _isLoading = false;
        notifyListeners();
      } else {
        loadOrganizations();
      }
    });
  }

  void loadOrganizations() {
    _subscription?.cancel();

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _service.watchOrganizations().listen(
          (organizations) {
        _organizations = organizations;
        _isLoading = false;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = 'Unable to load organizations.';
        notifyListeners();
      },
    );
  }

  Organization? getOrganizationById(String id) {
    for (final organization in _organizations) {
      if (organization.id == id) return organization;
    }
    return null;
  }

  Future<void> seedOrganizations(List<Organization> organizations) {
    return _service.seedOrganizations(organizations);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }
}