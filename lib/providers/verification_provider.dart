import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models/verification_request.dart';
import '../services/verification_service.dart';
import '../services/write_result.dart';

class VerificationProvider extends ChangeNotifier {
  final VerificationService _service = VerificationService();

  StreamSubscription<String?>? _authSubscription;
  StreamSubscription<List<VerificationRequest>>? _mySubscription;
  StreamSubscription<List<VerificationRequest>>? _allSubscription;

  String? _userId;
  String? get userId => _userId;

  // Student side
  List<VerificationRequest> _myRequests = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Admin side
  List<VerificationRequest> _allRequests = [];
  bool _isAdminLoading = false;
  String? _adminErrorMessage;

  List<VerificationRequest> get myRequests => List.unmodifiable(_myRequests);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<VerificationRequest> get allRequests => List.unmodifiable(_allRequests);
  bool get isAdminLoading => _isAdminLoading;
  String? get adminErrorMessage => _adminErrorMessage;

  // Organizations the student is verified for (used by Add Experience).
  Set<String> get approvedOrganizationIds => _myRequests
      .where((request) => request.status == 'Approved')
      .map((request) => request.organizationId)
      .toSet();

  List<VerificationRequest> allRequestsWithStatus(String status) =>
      _allRequests.where((request) => request.status == status).toList();

  VerificationProvider() {
    _authSubscription = _service.watchUserId().listen((userId) {
      _mySubscription?.cancel();
      _allSubscription?.cancel();
      _userId = userId;
      _myRequests = [];
      _allRequests = [];
      _isAdminLoading = false;
      _errorMessage = null;
      _adminErrorMessage = null;

      if (userId == null) {
        _isLoading = false;
        notifyListeners();
      } else {
        loadMyRequests();
      }
    });
  }

  void loadMyRequests() {
    final userId = _userId;
    if (userId == null) return;
    _mySubscription?.cancel();
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _mySubscription = _service
        .watchMyRequests(userId)
        .listen(
          (requests) {
            _myRequests = requests;
            _isLoading = false;
            notifyListeners();
          },
          onError: (Object error) {
            _isLoading = false;
            _errorMessage = 'Unable to load your verification requests.';
            notifyListeners();
          },
        );
  }

  // Call from the Admin screen (initState). Only admins are allowed by the rules.
  void loadAllRequests() {
    if (_userId == null) return;
    _allSubscription?.cancel();
    _isAdminLoading = true;
    _adminErrorMessage = null;
    notifyListeners();

    _allSubscription = _service.watchAllRequests().listen(
      (requests) {
        _allRequests = requests;
        _isAdminLoading = false;
        notifyListeners();
      },
      onError: (Object error) {
        _isAdminLoading = false;
        _adminErrorMessage = 'Unable to load verification requests.';
        notifyListeners();
      },
    );
  }

  Future<WriteResult> submitRequest(VerificationRequest request) =>
      _service.submitRequest(request);

  Future<WriteResult> approve(String id) => _service.updateStatus(id, 'Approved');

  Future<WriteResult> reject(String id, String reason) =>
      _service.updateStatus(id, 'Rejected', rejectReason: reason);

  @override
  void dispose() {
    _authSubscription?.cancel();
    _mySubscription?.cancel();
    _allSubscription?.cancel();
    super.dispose();
  }
}
