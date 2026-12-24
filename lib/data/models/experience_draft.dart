/// The unfinished Add Experience form, saved so it survives an app restart.
class ExperienceDraft {
  const ExperienceDraft({
    this.fields = const {},
    this.rating = 0,
    this.isAnonymous = false,
    this.technologies = const [],
  });

  /// Text fields and dropdown values by name, e.g. {'role': 'SW Intern'}.
  final Map<String, String> fields;
  final int rating;
  final bool isAnonymous;
  final List<String> technologies;

  String field(String name) => fields[name] ?? '';

  /// Invalid parts are dropped, so old or damaged data cannot break the form.
  factory ExperienceDraft.fromMap(Map<String, dynamic> data) {
    final fields = data['fields'];
    final rating = data['rating'];
    final technologies = data['technologies'];

    return ExperienceDraft(
      fields: {
        if (fields is Map)
          for (final entry in fields.entries)
            if (entry.key is String && entry.value is String)
              entry.key as String: entry.value as String,
      },
      rating: rating is int && rating >= 0 && rating <= 5 ? rating : 0,
      isAnonymous: data['isAnonymous'] == true,
      technologies: technologies is List
          ? technologies.whereType<String>().toList()
          : const [],
    );
  }

  Map<String, dynamic> toMap() => {
    'fields': fields,
    'rating': rating,
    'isAnonymous': isAnonymous,
    'technologies': technologies,
  };
}
