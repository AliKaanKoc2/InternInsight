import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/organization.dart';
import '../../providers/experience_provider.dart';
import '../../providers/organization_provider.dart';
import '../../providers/user_collection_provider.dart';
import '../../services/write_result.dart';
import '../../widgets/state_views.dart';

class FollowingScreen extends StatelessWidget {
  const FollowingScreen({super.key});

  Future<void> _unfollow(BuildContext context, String organizationId) async {
    try {
      final result = await context
          .read<FollowedOrganizationsProvider>()
          .remove(organizationId);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result == WriteResult.queued
                ? offlineSaveMessage
                : 'Organization unfollowed.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to unfollow organization.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final followingProvider = context.watch<FollowedOrganizationsProvider>();

    final organizationProvider = context.watch<OrganizationProvider>();

    final experienceProvider = context.watch<ExperienceProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Following', style: AppTextStyles.title),
      ),
      body: SafeArea(
        child: Builder(
          builder: (context) {
            if (followingProvider.isLoading || organizationProvider.isLoading) {
              return const LoadingView();
            }

            if (followingProvider.errorMessage != null) {
              return ErrorView(
                message: followingProvider.errorMessage!,
                onRetry: followingProvider.loadItems,
              );
            }

            if (organizationProvider.errorMessage != null) {
              return ErrorView(
                message: organizationProvider.errorMessage!,
                onRetry: organizationProvider.loadOrganizations,
              );
            }

            final organizations = followingProvider.ids
                .map(organizationProvider.getOrganizationById)
                .whereType<Organization>()
                .toList();

            if (organizations.isEmpty) {
              return const EmptyView(
                icon: Icons.business_outlined,
                message:
                    'No organizations followed yet.\n'
                    'Follow organizations to find them here.',
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: AppSpacing.screen,
                  child: Text(
                    'Following ${organizations.length} '
                    '${organizations.length == 1 ? 'organization' : 'organizations'}',
                    style: AppTextStyles.body,
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: AppSpacing.screen,
                    itemCount: organizations.length,
                    separatorBuilder: (context, index) {
                      return const SizedBox(height: AppSpacing.sm);
                    },
                    itemBuilder: (context, index) {
                      final organization = organizations[index];

                      final organizationExperiences = experienceProvider
                          .getExperiencesByOrganization(organization.id);

                      final experienceCount = organizationExperiences.length;

                      final averageRating = organizationExperiences.isEmpty
                          ? null
                          : organizationExperiences.fold<double>(
                                  0,
                                  (sum, experience) => sum + experience.rating,
                                ) /
                                experienceCount;

                      final ratingText = averageRating == null
                          ? 'No ratings yet'
                          : '★ ${averageRating.toStringAsFixed(1)}';

                      return Card(
                        key: ValueKey(organization.id),
                        child: InkWell(
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              AppRoutes.organizationDetail,
                              arguments: organization,
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.business,
                                  size: 32,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        organization.name,
                                        style: AppTextStyles.label,
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        '${organization.industry} • '
                                        '${organization.location}',
                                        style: AppTextStyles.caption,
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        experienceProvider.isLoading
                                            ? 'Loading ratings...'
                                            : experienceProvider.errorMessage !=
                                                  null
                                            ? 'Ratings unavailable'
                                            : '$ratingText • '
                                                  '$experienceCount '
                                                  '${experienceCount == 1 ? 'experience' : 'experiences'}',
                                        style: AppTextStyles.caption,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 36),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                    ),
                                  ),
                                  onPressed: () {
                                    _unfollow(context, organization.id);
                                  },
                                  child: const Text('Unfollow'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
