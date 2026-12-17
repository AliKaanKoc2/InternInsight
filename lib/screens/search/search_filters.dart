import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/experience.dart';
import '../../data/models/organization.dart';
import '../../providers/experience_provider.dart';
import '../../providers/organization_provider.dart';
import '../../widgets/state_views.dart';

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
  static const defaultRating = RangeValues(3, 5);

  final List<String> organizationTypes;
  final List<String> industries;
  final List<String> technologies;
  String country;
  String city;
  String workType;
  RangeValues rating;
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

List<Chip> buildSearchFilterChips(
  SearchFilterValues filters,
  void Function(VoidCallback) applyChange,
) {
  Chip removable(String label, VoidCallback remove) {
    return Chip(label: Text(label), onDeleted: () => applyChange(remove));
  }

  return [
    for (final type in filters.organizationTypes)
      removable(type, () => filters.organizationTypes.remove(type)),
    if (filters.country.isNotEmpty)
      removable(filters.country, () => filters.country = ''),
    if (filters.city.isNotEmpty)
      removable(filters.city, () => filters.city = ''),
    for (final industry in filters.industries)
      removable(industry, () => filters.industries.remove(industry)),
    for (final technology in filters.technologies)
      removable(technology, () => filters.technologies.remove(technology)),
    if (filters.workType.isNotEmpty)
      removable(filters.workType, () => filters.workType = ''),
    if (filters.rating != SearchFilterValues.defaultRating)
      removable(
        'Rating ${filters.rating.start.toStringAsFixed(1)}–${filters.rating.end.toStringAsFixed(1)}',
        () => filters.rating = SearchFilterValues.defaultRating,
      ),
    if (filters.verifiedOnly)
      removable('Verified only', () => filters.verifiedOnly = false),
  ];
}

class SearchFilters extends StatefulWidget {
  const SearchFilters({
    super.key,
    required this.initialValues,
    required this.countMatches,
  });

  final SearchFilterValues initialValues;
  final int Function(
    List<Experience> experiences,
    Map<String, Organization> organizations,
    SearchFilterValues filters,
  )
  countMatches;

  @override
  State<SearchFilters> createState() => _SearchFiltersState();
}

class _SearchFiltersState extends State<SearchFilters> {
  late SearchFilterValues _draft;
  final _technologyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _draft = SearchFilterValues.copy(widget.initialValues);
  }

  @override
  void dispose() {
    _technologyController.dispose();
    super.dispose();
  }

  Widget _sectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(label, style: AppTextStyles.label),
    );
  }

  Widget _multiSelectChips({
    required Iterable<String> options,
    required List<String> selected,
    String? clearLabel,
  }) {
    return Wrap(
      spacing: AppSpacing.sm,
      children: [
        if (clearLabel != null)
          ChoiceChip(
            showCheckmark: false,
            label: Text(clearLabel),
            selected: selected.isEmpty,
            onSelected: (_) => setState(selected.clear),
          ),
        for (final option in options)
          FilterChip(
            showCheckmark: false,
            label: Text(option),
            selected: selected.contains(option),
            onSelected: (enabled) {
              setState(() {
                if (enabled) {
                  selected.add(option);
                } else {
                  selected.remove(option);
                }
              });
            },
          ),
      ],
    );
  }

  Widget _locationDropdown(
    String label,
    String value,
    Iterable<String> options,
    ValueChanged<String> onChanged,
  ) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          key: ValueKey(label),
          value: options.contains(value) ? value : '',
          isDense: true,
          isExpanded: true,
          items: [
            const DropdownMenuItem(value: '', child: Text('Any')),
            for (final option in options)
              DropdownMenuItem(
                value: option,
                child: Text(option, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (choice) {
            if (choice != null) {
              setState(() {
                onChanged(choice);
              });
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final experienceProvider = context.watch<ExperienceProvider>();
    final organizationProvider = context.watch<OrganizationProvider>();
    final experiences = experienceProvider.experiences;
    final organizations = organizationsById(organizationProvider.organizations);
    final experienceError = experienceProvider.errorMessage;
    final organizationError = organizationProvider.errorMessage;
    final experiencesReady =
        !experienceProvider.isLoading && experienceError == null;
    final organizationsReady =
        !organizationProvider.isLoading && organizationError == null;

    final countries = _choices(experiences.map(_countryOf));
    final technologies = _choices(
      experiences.expand((item) => item.technologies),
    );
    final types = _choices(organizations.values.map(_typeOf));
    final industries = _choices(
      organizations.values.map((org) => org.industry),
    );

    // Only a successful snapshot can tell us that a choice has disappeared.
    if (experiencesReady &&
        _draft.country.isNotEmpty &&
        !countries.contains(_draft.country)) {
      _draft.country = '';
      _draft.city = '';
    }
    final cities = _choices(
      experiences
          .where(
            (item) =>
                _draft.country.isEmpty || _countryOf(item) == _draft.country,
          )
          .map(_cityOf),
    );
    if (experiencesReady) {
      if (!cities.contains(_draft.city)) _draft.city = '';
      _draft.technologies.retainWhere(technologies.contains);
    }
    if (organizationsReady) {
      _draft.organizationTypes.retainWhere(types.contains);
      _draft.industries.retainWhere(industries.contains);
    }

    final count =
        experiencesReady && (organizationsReady || !_draft.usesOrganization)
        ? widget.countMatches(experiences, organizations, _draft)
        : null;
    final technologyQuery = _technologyController.text.trim().toLowerCase();
    final matchingTechnologies = technologies.where(
      (technology) => technology.toLowerCase().contains(technologyQuery),
    );
    final heading = Row(
      children: [
        const Expanded(child: Text('Filters', style: AppTextStyles.heading)),
        IconButton(
          tooltip: 'Close filters',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close),
        ),
      ],
    );
    final fields = <Widget>[
      if (experienceProvider.isLoading)
        const LinearProgressIndicator(semanticsLabel: 'Loading experiences')
      else if (experienceError != null)
        ErrorView(
          message: experienceError,
          onRetry: experienceProvider.loadExperiences,
        )
      else if (experiences.isEmpty)
        const Text('No experiences available yet.'),
      _sectionLabel('Organization type'),
      if (organizationProvider.isLoading)
        const LinearProgressIndicator(semanticsLabel: 'Loading organizations')
      else if (organizationError != null)
        ErrorView(
          message: organizationError,
          onRetry: organizationProvider.loadOrganizations,
        )
      else if (organizations.isEmpty)
        const Text('No organizations available yet.'),
      _multiSelectChips(
        options: types,
        selected: _draft.organizationTypes,
        clearLabel: 'All',
      ),
      const SizedBox(height: AppSpacing.md),
      _sectionLabel('Location'),
      Row(
        children: [
          Expanded(
            child: _locationDropdown('Country', _draft.country, countries, (
              value,
            ) {
              if (value != _draft.country) {
                _draft.country = value;
                _draft.city = '';
              }
            }),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _locationDropdown('City', _draft.city, cities, (value) {
              _draft.city = value;
            }),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      _sectionLabel('Industry'),
      _multiSelectChips(
        options: industries,
        selected: _draft.industries,
        clearLabel: 'Any',
      ),
      const SizedBox(height: AppSpacing.md),
      _sectionLabel('Technologies'),
      TextField(
        controller: _technologyController,
        decoration: const InputDecoration(
          hintText: 'Search technologies',
          prefixIcon: Icon(Icons.search),
        ),
        onChanged: (_) => setState(() {}),
      ),
      if (matchingTechnologies.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: AppSpacing.sm),
          child: Text('No matching technologies.'),
        )
      else
        _multiSelectChips(
          options: matchingTechnologies,
          selected: _draft.technologies,
        ),
      const SizedBox(height: AppSpacing.md),
      _sectionLabel('Working type'),
      Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final option in ['', 'On-site', 'Hybrid', 'Remote'])
            ChoiceChip(
              showCheckmark: false,
              label: Text(option.isEmpty ? 'Any' : option),
              selected: _draft.workType == option,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _draft.workType = option;
                  });
                }
              },
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      _sectionLabel(
        'Rating ${_draft.rating.start.toStringAsFixed(1)}–${_draft.rating.end.toStringAsFixed(1)}',
      ),
      RangeSlider(
        values: _draft.rating,
        min: 3,
        max: 5,
        divisions: 20,
        labels: RangeLabels(
          _draft.rating.start.toStringAsFixed(1),
          _draft.rating.end.toStringAsFixed(1),
        ),
        onChanged: (value) {
          setState(() {
            _draft.rating = value;
          });
        },
      ),
      Row(
        children: [
          const Expanded(child: Text('Verified only')),
          Switch(
            value: _draft.verifiedOnly,
            onChanged: (value) {
              setState(() {
                _draft.verifiedOnly = value;
              });
            },
          ),
        ],
      ),
    ];
    final actions = Row(
      children: [
        TextButton(
          onPressed: () {
            _technologyController.clear();
            setState(() {
              _draft = SearchFilterValues();
            });
          },
          child: const Text('Reset'),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: ElevatedButton(
            onPressed: count == null
                ? null
                : () => Navigator.pop(context, SearchFilterValues.copy(_draft)),
            child: Text(switch (count) {
              null => 'Show results',
              1 => 'Show 1 result',
              _ => 'Show $count results',
            }),
          ),
        ),
      ],
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: AppSpacing.screen,
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxHeight < 160) {
              return ListView(children: [heading, ...fields, actions]);
            }
            return Column(
              children: [
                heading,
                Expanded(child: ListView(children: fields)),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}
