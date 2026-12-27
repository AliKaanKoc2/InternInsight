import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/experience.dart';
import '../../providers/experience_provider.dart';
import '../../providers/user_collection_provider.dart';
import '../../services/write_result.dart';
import '../../widgets/experience_card.dart';
import '../../widgets/state_views.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  Future<void> _removeExperience(
    BuildContext context,
    String experienceId,
  ) async {
    try {
      final result = await context.read<SavedExperiencesProvider>().remove(
        experienceId,
      );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result == WriteResult.queued
                ? offlineSaveMessage
                : 'Experience removed from saved.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to remove experience.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedProvider = context.watch<SavedExperiencesProvider>();

    final experienceProvider = context.watch<ExperienceProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Saved experiences', style: AppTextStyles.title),
      ),
      body: SafeArea(
        child: Builder(
          builder: (context) {
            if (savedProvider.isLoading || experienceProvider.isLoading) {
              return const LoadingView();
            }

            if (savedProvider.errorMessage != null) {
              return ErrorView(
                message: savedProvider.errorMessage!,
                onRetry: savedProvider.loadItems,
              );
            }

            if (experienceProvider.errorMessage != null) {
              return ErrorView(
                message: experienceProvider.errorMessage!,
                onRetry: experienceProvider.loadExperiences,
              );
            }

            final experiences = savedProvider.ids
                .map(experienceProvider.getExperienceById)
                .whereType<Experience>()
                .toList();

            if (experiences.isEmpty) {
              return const EmptyView(
                icon: Icons.bookmark_outline,
                message:
                    'No saved experiences yet.\n'
                    'Bookmark an experience to find it here later.',
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: AppSpacing.screen,
                  child: Text(
                    '${experiences.length} saved '
                    '${experiences.length == 1 ? 'experience' : 'experiences'}',
                    style: AppTextStyles.body,
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: AppSpacing.screen,
                    itemCount: experiences.length,
                    separatorBuilder: (context, index) {
                      return const SizedBox(height: AppSpacing.sm);
                    },
                    itemBuilder: (context, index) {
                      final experience = experiences[index];

                      return ExperienceCard(
                        key: ValueKey(experience.id),
                        experience: experience,
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            AppRoutes.experienceDetail,
                            arguments: experience,
                          );
                        },
                        onRemove: () {
                          _removeExperience(context, experience.id);
                        },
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
