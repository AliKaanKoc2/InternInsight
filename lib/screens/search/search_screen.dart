import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/experience.dart';
import '../../data/models/organization.dart';
import '../../providers/experience_provider.dart';
import '../../providers/organization_provider.dart';
import '../../widgets/experience_card.dart';
import '../../widgets/state_views.dart';
import 'search_filters.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  /// Hosts Search and its modal routes under both providers without starting Firebase.
  @visibleForTesting
  static Widget testApp({
    required ExperienceProvider provider,
    required OrganizationProvider organizationProvider,
    required WidgetBuilder detailBuilder,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ExperienceProvider>.value(value: provider),
        ChangeNotifierProvider<OrganizationProvider>.value(
          value: organizationProvider,
        ),
      ],
      child: MaterialApp(
        home: const SearchScreen(),
        routes: {AppRoutes.experienceDetail: detailBuilder},
      ),
    );
  }

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _queryController = TextEditingController();
  String _sort = 'Most relevant';
  SearchFilterValues _filters = SearchFilterValues();

  String get _query => _queryController.text.trim().toLowerCase();

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Iterable<Experience> _matchingExperiences(
    List<Experience> experiences,
    Map<String, Organization> organizations,
    String query,
    SearchFilterValues filters,
  ) {
    return experiences.where((experience) {
      final matchesQuery =
          experience.company.toLowerCase().contains(query) ||
          experience.position.toLowerCase().contains(query);
      return matchesQuery && filters.matches(experience, organizations);
    });
  }

  List<Experience> _results(
    List<Experience> experiences,
    Map<String, Organization> organizations,
  ) {
    final query = _query;
    final results = _matchingExperiences(
      experiences,
      organizations,
      query,
      _filters,
    ).toList();

    results.sort((a, b) {
      if (_sort == 'Top rated') {
        final byRating = b.rating.compareTo(a.rating);
        if (byRating != 0) return byRating;
      }
      if (_sort == 'Most relevant' && query.isNotEmpty) {
        final byRelevance = _relevance(
          b,
          query,
        ).compareTo(_relevance(a, query));
        if (byRelevance != 0) return byRelevance;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return results;
  }

  int _relevance(Experience experience, String query) {
    final company = experience.company.toLowerCase();
    final position = experience.position.toLowerCase();
    if (company == query || position == query) return 2;
    if (company.startsWith(query) || position.startsWith(query)) return 1;
    return 0;
  }

  Future<void> _openFilters() async {
    final query = _query;
    final filters = await showModalBottomSheet<SearchFilterValues>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: FractionallySizedBox(
            heightFactor: 0.92,
            child: SearchFilters(
              initialValues: _filters,
              countMatches: (experiences, organizations, draft) =>
                  _matchingExperiences(
                    experiences,
                    organizations,
                    query,
                    draft,
                  ).length,
            ),
          ),
        );
      },
    );
    if (mounted && filters != null) {
      setState(() {
        _filters = filters;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExperienceProvider>();
    final organizations = context.watch<OrganizationProvider>();
    final experiences = provider.experiences;
    final error = provider.errorMessage;
    final ready = !provider.isLoading && error == null;
    final results = ready
        ? _results(experiences, organizationsById(organizations.organizations))
        : const <Experience>[];
    final chips = buildSearchFilterChips(_filters, setState);
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screen,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _queryController,
                    decoration: InputDecoration(
                      hintText: 'Organization or role',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _queryController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(_queryController.clear),
                            ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                TextButton(
                  onPressed: _openFilters,
                  child: Text(
                    chips.isEmpty ? 'Filters' : 'Filters ${chips.length}',
                  ),
                ),
              ],
            ),
            if (chips.isNotEmpty)
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: chips,
              ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.md,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (ready)
                  Text(
                    results.length == 1
                        ? '1 result'
                        : '${results.length} results',
                  ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 228),
                  child: Row(
                    children: [
                      const Text('Sort:'),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: DropdownButton<String>(
                          value: _sort,
                          isExpanded: true,
                          items: [
                            for (final option in [
                              'Most relevant',
                              'Latest',
                              'Top rated',
                            ])
                              DropdownMenuItem(
                                value: option,
                                child: Text(
                                  option,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (option) {
                            if (option != null) {
                              setState(() {
                                _sort = option;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (provider.isLoading)
              const LoadingView()
            else if (error != null)
              ErrorView(message: error, onRetry: provider.loadExperiences)
            else if (experiences.isEmpty)
              const EmptyView(
                icon: Icons.work_outline,
                message: 'No experiences available yet.',
              )
            else if (results.isEmpty)
              const EmptyView(
                icon: Icons.search_off,
                message: 'No matching experiences.',
              ),
            for (final experience in results)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ExperienceCard(
                  key: ValueKey(experience.id),
                  experience: experience,
                  onTap: () {
                    Navigator.pushNamed(
                      context,
                      AppRoutes.experienceDetail,
                      arguments: experience,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
