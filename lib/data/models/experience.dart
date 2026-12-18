import 'package:cloud_firestore/cloud_firestore.dart';

class Experience {
  final String id;
  final String authorId;
  final String company;
  final String position;
  final String department;
  final String location;
  final String workType;
  final String duration;

  final double rating;
  final bool isVerified;
  final bool recommends;
  final DateTime createdAt;

  final String review;
  final List<String> pros;
  final List<String> cons;

  final String applicationChannel;
  final int interviewRounds;
  final String interviewDifficulty;
  final String interviewDescription;
  final String organizationId;

  final List<String> technologies;

  // Optional details from the Add Experience form.
  final String projectDescription;
  final String interviewType;
  final String salary;
  final String currency;
  final bool isAnonymous;

  const Experience({
    required this.id,
    required this.authorId,
    required this.company,
    required this.position,
    required this.department,
    required this.location,
    required this.workType,
    required this.duration,
    required this.rating,
    required this.isVerified,
    required this.recommends,
    required this.createdAt,
    required this.review,
    required this.pros,
    required this.cons,
    required this.applicationChannel,
    required this.interviewRounds,
    required this.interviewDifficulty,
    required this.interviewDescription,
    required this.technologies,
    required this.organizationId,
    this.projectDescription = '',
    this.interviewType = '',
    this.salary = '',
    this.currency = '',
    this.isAnonymous = false,
  });
  factory Experience.fromMap(String id, Map<String, dynamic> data) {
    final createdAt = data['createdAt'];

    return Experience(
      id: id,
      authorId: data['authorId'] as String? ?? '',
      company: data['company'] as String? ?? '',
      position: data['position'] as String? ?? '',
      department: data['department'] as String? ?? '',
      location: data['location'] as String? ?? '',
      workType: data['workType'] as String? ?? '',
      duration: data['duration'] as String? ?? '',

      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      isVerified: data['isVerified'] as bool? ?? false,
      recommends: data['recommends'] as bool? ?? false,

      createdAt: createdAt is Timestamp
          ? createdAt.toDate()
          : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),

      review: data['review'] as String? ?? '',

      pros: (data['pros'] as List?)?.whereType<String>().toList() ?? [],

      cons: (data['cons'] as List?)?.whereType<String>().toList() ?? [],

      applicationChannel: data['applicationChannel'] as String? ?? '',
      interviewRounds: (data['interviewRounds'] as num?)?.toInt() ?? 0,
      interviewDifficulty: data['interviewDifficulty'] as String? ?? '',
      interviewDescription: data['interviewDescription'] as String? ?? '',
      organizationId: data['organizationId'] as String? ?? '',

      technologies:
      (data['technologies'] as List?)?.whereType<String>().toList() ?? [],

      projectDescription: data['projectDescription'] as String? ?? '',
      interviewType: data['interviewType'] as String? ?? '',
      salary: data['salary'] as String? ?? '',
      currency: data['currency'] as String? ?? '',
      isAnonymous: data['isAnonymous'] as bool? ?? false,
    );
  }
  Map<String, dynamic> toMap() {
    return {
      'authorId': authorId,
      'company': company,
      'position': position,
      'department': department,
      'location': location,
      'workType': workType,
      'duration': duration,
      'rating': rating,
      'isVerified': isVerified,
      'recommends': recommends,
      'createdAt': Timestamp.fromDate(createdAt),
      'review': review,
      'pros': pros,
      'cons': cons,
      'applicationChannel': applicationChannel,
      'interviewRounds': interviewRounds,
      'interviewDifficulty': interviewDifficulty,
      'interviewDescription': interviewDescription,
      'organizationId': organizationId,
      'technologies': technologies,
      'projectDescription': projectDescription,
      'interviewType': interviewType,
      'salary': salary,
      'currency': currency,
      'isAnonymous': isAnonymous,
    };
  }
}