import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models/experience.dart';
import '../services/experience_service.dart';
import '../services/write_result.dart';

class ExperienceProvider extends ChangeNotifier {
  final ExperienceService _service = ExperienceService();

  StreamSubscription<List<Experience>>? _subscription;
  StreamSubscription<String?>? _authSubscription;

  List<Experience> _experiences = [];

  bool _isLoading = true;
  String? _errorMessage;
  String? _userId;

  List<Experience> get experiences => List.unmodifiable(_experiences);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  String? get userId => _userId;

  List<Experience> get myExperiences {
    return _experiences
        .where((experience) => experience.authorId == _userId)
        .toList();
  }

  ExperienceProvider() {
    _authSubscription = _service.watchUserId().listen(
      _onUserChanged,
      onError: (Object error) {
        _subscription?.cancel();
        _userId = null;
        _experiences = [];
        _isLoading = false;
        _errorMessage = 'Unable to load user information.';
        notifyListeners();
      },
    );
  }

  void _onUserChanged(String? userId) {
    _subscription?.cancel();

    _userId = userId;
    _experiences = [];
    _errorMessage = null;

    if (userId == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    loadExperiences();
  }

  void loadExperiences() {
    if (_userId == null) return;

    _subscription?.cancel();

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _service.watchExperiences().listen(
      (experiences) {
        _experiences = experiences;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = 'Unable to load experiences.';
        notifyListeners();
      },
    );
  }

  Experience? getExperienceById(String id) {
    for (final experience in _experiences) {
      if (experience.id == id) {
        return experience;
      }
    }

    return null;
  }

  List<Experience> getExperiencesByOrganization(String organizationId) {
    return _experiences
        .where((experience) => experience.organizationId == organizationId)
        .toList();
  }

  Future<WriteResult> addExperience(Experience experience) {
    return _service.addExperience(experience);
  }

  Future<WriteResult> updateExperience(Experience experience) {
    return _service.updateExperience(experience);
  }

  Future<WriteResult> deleteExperience(Experience experience) {
    return _service.deleteExperience(experience);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }
}
