import 'field_readers.dart';

class Organization {
  final String id;
  final String name;
  final String type;
  final String industry;
  final String location;
  final String logoUrl;
  final double rating;
  final int experienceCount;

  const Organization({
    required this.id,
    required this.name,
    required this.type,
    required this.industry,
    required this.location,
    required this.logoUrl,
    required this.rating,
    required this.experienceCount,
  });

  factory Organization.fromMap(String id, Map<String, dynamic> data) {
    final embeddedId = data['id'];
    return Organization(
      id: embeddedId is String && embeddedId.trim().isNotEmpty
          ? embeddedId
          : id,
      name: readText(data['name']),
      type: readText(data['type']),
      industry: readText(data['industry']),
      location: readText(data['location']),
      logoUrl: readText(data['logoUrl']),
      rating: readDouble(data['rating']),
      experienceCount: readInt(data['experienceCount']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'type': type,
      'industry': industry,
      'location': location,
      'logoUrl': logoUrl,
      'rating': rating,
      'experienceCount': experienceCount,
    };
  }
}
