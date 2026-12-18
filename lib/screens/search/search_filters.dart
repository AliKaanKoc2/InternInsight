import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/experience_provider.dart';
import '../../providers/organization_provider.dart';
import '../../widgets/state_views.dart';
import 'search_logic.dart';

export 'search_logic.dart';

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
    required this.restoring,
    required this.query,
    required this.onApply,
  });

  final SearchFilterValues initialValues;
  final bool restoring;
  final String query;
  final ValueChanged<SearchFilterValues> onApply;

  @override
  State<SearchFilters> createState() => _SearchFiltersState();
}

class _SearchFiltersState extends State<SearchFilters> {
  late SearchFilterValues _draft;
  bool _edited = false;
  final _technologyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _draft = SearchFilterValues.copy(widget.initialValues);
  }

  @override
  void didUpdateWidget(covariant SearchFilters oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restoring && !widget.restoring && !_edited) {
      _draft = SearchFilterValues.copy(widget.initialValues);
    }
  }

  void _edit(VoidCallback change) {
    setState(() {
      _edited = true;
      change();
    });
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
            onSelected: (_) => _edit(selected.clear),
          ),
        for (final option in options)
          FilterChip(
            showCheckmark: false,
            label: Text(option),
            selected: selected.contains(option),
            onSelected: (enabled) {
              _edit(() {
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
          value: value,
          isDense: true,
          isExpanded: true,
          items: [
            const DropdownMenuItem(value: '', child: Text('Any')),
            if (value.isNotEmpty && !options.contains(value))
              DropdownMenuItem(value: value, child: Text(value)),
            for (final option in options)
              DropdownMenuItem(
                value: option,
                child: Text(option, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (choice) {
            if (choice != null) {
              _edit(() => onChanged(choice));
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
    final search = ExperienceSearch(
      experiences: experienceProvider.experiences,
      organizations: organizationProvider.organizations,
      query: widget.query,
    );
    final experiences = search.experiences;
    final organizations = search.organizations;
    final experienceError = experienceProvider.errorMessage;
    final organizationError = organizationProvider.errorMessage;
    final experiencesReady =
        !experienceProvider.isLoading && experienceError == null;
    final organizationsReady =
        !organizationProvider.isLoading && organizationError == null;

    // Only a successful snapshot can tell us that a choice has disappeared.
    search.reconcileFilters(
      _draft,
      experiencesReady: experiencesReady,
      organizationsReady: organizationsReady,
    );
    final countries = search.countries;
    final technologies = search.technologies;
    final types = search.types;
    final industries = search.industries;
    final cities = search.citiesFor(_draft.country);

    final count =
        experiencesReady && (organizationsReady || !_draft.usesOrganization)
        ? search.count(_draft)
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
          for (final option in ['', ...SearchFilterValues.workTypes])
            ChoiceChip(
              showCheckmark: false,
              label: Text(option.isEmpty ? 'Any' : option),
              selected: _draft.workType == option,
              onSelected: (selected) {
                if (selected) {
                  _edit(() => _draft.workType = option);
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
        values: RangeValues(_draft.rating.start, _draft.rating.end),
        min: SearchFilterValues.defaultRating.start,
        max: SearchFilterValues.defaultRating.end,
        divisions: 20,
        labels: RangeLabels(
          _draft.rating.start.toStringAsFixed(1),
          _draft.rating.end.toStringAsFixed(1),
        ),
        onChanged: (value) {
          _edit(() {
            _draft.rating = (start: value.start, end: value.end);
          });
        },
      ),
      Row(
        children: [
          const Expanded(child: Text('Verified only')),
          Switch(
            value: _draft.verifiedOnly,
            onChanged: (value) {
              _edit(() => _draft.verifiedOnly = value);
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
            _edit(() {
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
                : () => widget.onApply(SearchFilterValues.copy(_draft)),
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
