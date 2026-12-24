import 'package:cloud_firestore/cloud_firestore.dart';

import 'field_readers.dart';

class VerificationRequest {
  final String id;
  final String userId;
  final String organizationId;
  final String studentName;
  final String studentInfo;
  final String organizationName;
  final String department;
  final String role;
  final String period;
  final String submittedAt; // display label, e.g. "17 Dec 2026"
  final String documentName;
  final String status; // 'Pending', 'Approved' or 'Rejected'
  final String? rejectReason;

  const VerificationRequest({
    required this.id,
    this.userId = '',
    this.organizationId = '',
    required this.studentName,
    required this.studentInfo,
    required this.organizationName,
    required this.department,
    required this.role,
    required this.period,
    required this.submittedAt,
    required this.documentName,
    required this.status,
    this.rejectReason,
  });

  factory VerificationRequest.fromMap(String id, Map<String, dynamic> data) {
    return VerificationRequest(
      id: id,
      userId: readText(data['userId']),
      organizationId: readText(data['organizationId']),
      studentName: readText(data['studentName']),
      studentInfo: readText(data['studentInfo']),
      organizationName: readText(data['organizationName']),
      department: readText(data['department']),
      role: readText(data['role']),
      period: readText(data['period']),
      submittedAt: _formatDate(data['submittedAt']),
      documentName: readText(data['documentName']),
      status: _readStatus(data['status']),
      rejectReason: data['rejectReason'] is String
          ? data['rejectReason'] as String
          : null,
    );
  }

  // submittedAt and status are set by the service, not here.
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'organizationId': organizationId,
      'studentName': studentName,
      'studentInfo': studentInfo,
      'organizationName': organizationName,
      'department': department,
      'role': role,
      'period': period,
      'documentName': documentName,
    };
  }

  static String _readStatus(Object? value) {
    return value == 'Approved' || value == 'Rejected'
        ? value as String
        : 'Pending';
  }

  static String _formatDate(Object? value) {
    if (value is! Timestamp) return '';
    final date = value.toDate();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
