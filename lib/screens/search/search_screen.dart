import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/experience.dart';
import '../../providers/experience_provider.dart';
import '../../providers/organization_provider.dart';
import '../../providers/search_provider.dart';
import '../../widgets/experience_card.dart';
import '../../widgets/state_views.dart';
import 'search_filters.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  /// Hosts Search and its routes under the same providers without starting Firebase.
  @visibleForTesting
  static Widget testApp({
    required ExperienceProvider provider,
    required OrganizationProvider organizationProvider,
    required SearchProvider searchProvider,
    required WidgetBuilder detailBuilder,
    Widget home = const SearchScreen(),
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ExperienceProvider>.value(value: provider),
        ChangeNotifierProvider<SearchProvider>.value(value: searchProvider),
        ChangeNotifierProvider<OrganizationProvider>.value(
          value: organizationProvider,
        ),
      ],
      child: MaterialApp(
        home: home,
        routes: {
          AppRoutes.search: (_) => const SearchScreen(),
          AppRoutes.experienceDetail: detailBuilder,
        },
      ),
    );
  }

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _queryController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _queryController.addListener(_onQueryChanged);
  }

  void _onQueryChanged() => setState(() {});

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _openFilters() async {
    await showModalBottomSheet<void>(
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
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _queryController,
              builder: (context, query, child) {
                final applied = context.watch<SearchProvider>();
                final session = applied.session;
                return SearchFilters(
                  key: ValueKey(session),
                  initialValues: applied.filters,
                  restoring: applied.isRestoring,
                  query: query.text,
                  onApply: (filters) {
                    Navigator.pop(sheetContext);
                    if (applied.session == session) {
                      applied.applyFilters(filters);
                    }
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExperienceProvider>();
    final organizations = context.watch<OrganizationProvider>();
    final applied = context.watch<SearchProvider>();
    final session = applied.session;
    final filters = applied.filters;
    final search = ExperienceSearch(
      experiences: provider.experiences,
      organizations: organizations.organizations,
      query: _queryController.text,
    );
    final error = provider.errorMessage;
    final ready = !provider.isLoading && error == null;
    search.reconcileFilters(
      filters,
      experiencesReady: ready,
      organizationsReady:
          !organizations.isLoading && organizations.errorMessage == null,
    );
    final results = ready
        ? search.results(filters, applied.sort)
        : const <Experience>[];
    final chips = buildSearchFilterChips(filters, (remove) {
      if (applied.session != session) return;
      remove();
      applied.applyFilters(filters);
    });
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
                              onPressed: _queryController.clear,
                            ),
                    ),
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
                        child: DropdownButton<SearchSort>(
                          key: ValueKey(session),
                          value: applied.sort,
                          isExpanded: true,
                          items: [
                            for (final option in SearchSort.values)
                              DropdownMenuItem(
                                value: option,
                                child: Text(
                                  option.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (option) {
                            if (option != null && applied.session == session) {
                              applied.setSort(option);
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
            else if (search.experiences.isEmpty)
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
