import 'package:cloud_firestore/cloud_firestore.dart';

import 'field_readers.dart';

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

  /// [isPending] is true for a change that is saved on this device but not
  /// confirmed by the server yet. The server sets createdAt, so until then a
  /// new experience has no date and counts as created now.
  factory Experience.fromMap(
    String id,
    Map<String, dynamic> data, {
    bool isPending = false,
  }) {
    final createdAt = data['createdAt'];

    return Experience(
      id: id,
      authorId: readText(data['authorId']),
      company: readText(data['company']),
      position: readText(data['position']),
      department: readText(data['department']),
      location: readText(data['location']),
      workType: readText(data['workType']),
      duration: readText(data['duration']),

      rating: readDouble(data['rating']),
      isVerified: readBool(data['isVerified']),
      recommends: readBool(data['recommends']),

      createdAt: createdAt is Timestamp
          ? createdAt.toDate()
          : isPending
          ? DateTime.now()
          : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),

      review: readText(data['review']),

      pros: readTextList(data['pros']),

      cons: readTextList(data['cons']),

      applicationChannel: readText(data['applicationChannel']),
      interviewRounds: readInt(data['interviewRounds']),
      interviewDifficulty: readText(data['interviewDifficulty']),
      interviewDescription: readText(data['interviewDescription']),
      organizationId: readText(data['organizationId']),

      technologies: readTextList(data['technologies']),

      projectDescription: readText(data['projectDescription']),
      interviewType: readText(data['interviewType']),
      salary: readText(data['salary']),
      currency: readText(data['currency']),
      isAnonymous: readBool(data['isAnonymous']),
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
