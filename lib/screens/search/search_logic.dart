import '../../data/models/experience.dart';
import '../../data/models/organization.dart';

String _cityOf(Experience experience) =>
    experience.location.split(',').first.trim();

String _countryOf(Experience experience) {
  // A single location component gives us a city, but no country.
  final separator = experience.location.lastIndexOf(',');
  return separator < 0
      ? ''
      : experience.location.substring(separator + 1).trim();
}

String _typeOf(Organization organization) {
  final type = organization.type.trim();
  return type == 'Research Institute' ? 'Research' : type;
}

Map<String, Organization> organizationsById(
  List<Organization> organizations,
) => {
  for (final organization in organizations)
    if (organization.id.trim().isNotEmpty) organization.id.trim(): organization,
};

Set<String> _choices(Iterable<String> values) => values
    .map((value) => value.trim())
    .where((value) => value.isNotEmpty)
    .toSet();

class SearchFilterValues {
  static const defaultRating = (start: 3.0, end: 5.0);
  static const workTypes = ['On-site', 'Hybrid', 'Remote'];

  final List<String> organizationTypes;
  final List<String> industries;
  final List<String> technologies;
  String country;
  String city;
  String workType;
  ({double start, double end}) rating;
  bool verifiedOnly;

  SearchFilterValues({
    List<String> organizationTypes = const [],
    List<String> industries = const [],
    List<String> technologies = const [],
    this.country = '',
    this.city = '',
    this.workType = '',
    this.rating = defaultRating,
    this.verifiedOnly = false,
  }) : organizationTypes = List.of(organizationTypes),
       industries = List.of(industries),
       technologies = List.of(technologies);

  SearchFilterValues.copy(SearchFilterValues other)
    : this(
        organizationTypes: other.organizationTypes,
        industries: other.industries,
        technologies: other.technologies,
        country: other.country,
        city: other.city,
        workType: other.workType,
        rating: other.rating,
        verifiedOnly: other.verifiedOnly,
      );

  bool get usesOrganization =>
      organizationTypes.isNotEmpty || industries.isNotEmpty;

  bool matches(Experience experience, Map<String, Organization> organizations) {
    if ((verifiedOnly && !experience.isVerified) ||
        (country.isNotEmpty && country != _countryOf(experience)) ||
        (city.isNotEmpty && city != _cityOf(experience)) ||
        (workType.isNotEmpty && workType != experience.workType.trim()) ||
        (technologies.isNotEmpty &&
            !experience.technologies.any(
              (value) => technologies.contains(value.trim()),
            )) ||
        (rating != defaultRating &&
            (experience.rating < rating.start ||
                experience.rating > rating.end))) {
      return false;
    }

    if (!usesOrganization) return true;
    final organization = organizations[experience.organizationId.trim()];
    return organization != null &&
        (organizationTypes.isEmpty ||
            organizationTypes.contains(_typeOf(organization))) &&
        (industries.isEmpty ||
            industries.contains(organization.industry.trim()));
  }
}

enum SearchSort {
  mostRelevant('Most relevant'),
  latest('Latest'),
  topRated('Top rated');

  const SearchSort(this.label);
  final String label;
}

/// One provider snapshot. Only the list needs to sort the matches.
class ExperienceSearch {
  ExperienceSearch({
    required this.experiences,
    required List<Organization> organizations,
    required String query,
  }) : organizations = organizationsById(organizations),
       _query = query.trim().toLowerCase();

  final List<Experience> experiences;
  final Map<String, Organization> organizations;
  final String _query;

  Set<String> get countries => _choices(experiences.map(_countryOf));
  Set<String> get technologies =>
      _choices(experiences.expand((item) => item.technologies));
  Set<String> get types => _choices(organizations.values.map(_typeOf));
  Set<String> get industries =>
      _choices(organizations.values.map((org) => org.industry));

  Set<String> citiesFor(String country) => _choices(
    experiences
        .where((item) => country.isEmpty || _countryOf(item) == country)
        .map(_cityOf),
  );

  void reconcileFilters(
    SearchFilterValues filters, {
    required bool experiencesReady,
    required bool organizationsReady,
  }) {
    if (experiencesReady) {
      if (filters.country.isNotEmpty && !countries.contains(filters.country)) {
        filters.country = '';
        filters.city = '';
      }
      if (filters.city.isNotEmpty &&
          !citiesFor(filters.country).contains(filters.city)) {
        filters.city = '';
      }
      if (filters.technologies.isNotEmpty) {
        filters.technologies.retainWhere(technologies.contains);
      }
    }
    if (organizationsReady) {
      if (filters.organizationTypes.isNotEmpty) {
        filters.organizationTypes.retainWhere(types.contains);
      }
      if (filters.industries.isNotEmpty) {
        filters.industries.retainWhere(industries.contains);
      }
    }
  }

  int? _relevance(Experience experience) {
    if (_query.isEmpty) return 0;
    final company = experience.company.trim().toLowerCase();
    final position = experience.position.trim().toLowerCase();
    if (company == _query || position == _query) return 2;
    if (company.startsWith(_query) || position.startsWith(_query)) return 1;
    if (company.contains(_query) || position.contains(_query)) return 0;
    return null;
  }

  Iterable<({Experience item, int relevance})> _matches(
    SearchFilterValues filters,
  ) sync* {
    for (final item in experiences) {
      final relevance = _relevance(item);
      if (relevance != null && filters.matches(item, organizations)) {
        yield (item: item, relevance: relevance);
      }
    }
  }

  int count(SearchFilterValues filters) => _matches(filters).length;

  List<Experience> results(SearchFilterValues filters, SearchSort sort) {
    final matches = _matches(filters).toList();
    matches.sort((a, b) {
      final priority = switch (sort) {
        SearchSort.mostRelevant => b.relevance.compareTo(a.relevance),
        SearchSort.topRated => b.item.rating.compareTo(a.item.rating),
        SearchSort.latest => 0,
      };
      if (priority != 0) return priority;
      final newest = b.item.createdAt.compareTo(a.item.createdAt);
      return newest != 0 ? newest : a.item.id.compareTo(b.item.id);
    });
    return [for (final match in matches) match.item];
  }
}
