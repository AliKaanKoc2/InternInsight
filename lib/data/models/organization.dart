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
      name: data['name'] as String? ?? '',
      type: data['type'] as String? ?? '',
      industry: data['industry'] as String? ?? '',
      location: data['location'] as String? ?? '',
      logoUrl: data['logoUrl'] as String? ?? '',
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      experienceCount: data['experienceCount'] as int? ?? 0,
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
