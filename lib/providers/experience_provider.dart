import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models/experience.dart';
import '../services/experience_service.dart';
import '../services/sync_time_store.dart';
import '../services/write_result.dart';

class ExperienceProvider extends ChangeNotifier {
  final ExperienceService _service;
  final SyncTimeStore _syncTimes;
  final Duration _offlineDelay;

  StreamSubscription<ExperienceFeed>? _subscription;
  StreamSubscription<String?>? _authSubscription;

  List<Experience> _experiences = [];

  bool _isLoading = true;
  String? _errorMessage;
  String? _userId;

  bool _isOffline = false;
  DateTime? _lastSyncedAt;
  Timer? _offlineTimer;

  List<Experience> get experiences => List.unmodifiable(_experiences);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  String? get userId => _userId;

  /// True while the list on the screen is the copy saved on this device.
  bool get isOffline => _isOffline;

  /// When this user last received the list from the server.
  DateTime? get lastSyncedAt => _lastSyncedAt;

  List<Experience> get myExperiences {
    return _experiences
        .where((experience) => experience.authorId == _userId)
        .toList();
  }

  ExperienceProvider({
    ExperienceService? service,
    SyncTimeStore? syncTimes,
    this._offlineDelay = const Duration(seconds: 2),
  }) : _service = service ?? ExperienceService(),
       _syncTimes = syncTimes ?? SyncTimeStore() {
    _authSubscription = _service.watchUserId().listen(
      _onUserChanged,
      onError: (Object error) {
        _subscription?.cancel();
        _clearSyncState();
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
    _clearSyncState();

    _userId = userId;
    _experiences = [];
    _errorMessage = null;

    if (userId == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    unawaited(_loadSyncTime(userId));
    loadExperiences();
  }

  void _clearSyncState() {
    _offlineTimer?.cancel();
    _isOffline = false;
    _lastSyncedAt = null;
  }

  Future<void> _loadSyncTime(String userId) async {
    final saved = await _syncTimes.load(userId);
    // Ignore it after a logout or when live data has already arrived.
    if (saved == null || _userId != userId || _lastSyncedAt != null) return;
    _lastSyncedAt = saved;
    notifyListeners();
  }

  void _updateSyncState(String userId, {required bool fromCache}) {
    if (!fromCache) {
      final now = DateTime.now();
      _offlineTimer?.cancel();
      _isOffline = false;
      _lastSyncedAt = now;
      unawaited(_syncTimes.save(userId, now));
      return;
    }

    // Firestore shows the saved copy first on every start, so wait a moment
    // before telling the user that they are offline.
    if (_isOffline || (_offlineTimer?.isActive ?? false)) return;
    _offlineTimer = Timer(_offlineDelay, () {
      _isOffline = true;
      notifyListeners();
    });
  }

  void loadExperiences() {
    final userId = _userId;
    if (userId == null) return;

    _subscription?.cancel();

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _service.watchExperiences().listen(
      (feed) {
        _experiences = feed.experiences;
        _updateSyncState(userId, fromCache: feed.fromCache);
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
    _userId = null;
    _offlineTimer?.cancel();
    _subscription?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }
}
