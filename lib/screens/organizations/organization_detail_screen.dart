import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/user_collection_provider.dart';
import '../../services/write_result.dart';

import 'package:provider/provider.dart';

import '../../providers/experience_provider.dart';
import '../../widgets/state_views.dart';
import '../../data/models/experience.dart';
import '../../data/models/organization.dart';
import '../../widgets/experience_card.dart';

class OrganizationDetailScreen extends StatefulWidget {
  const OrganizationDetailScreen({super.key});

  @override
  State<OrganizationDetailScreen> createState() =>
      _OrganizationDetailScreenState();
}

class _OrganizationDetailScreenState extends State<OrganizationDetailScreen> {
  String? _selectedDepartment;

  String _websiteOf(Organization organization) {
    final slug = organization.name
        .toLowerCase()
        .replaceAll(' ', '')
        .replaceAll('.', '');
    return '$slug.com';
  }

  int _difficultyOf(String difficulty) {
    if (difficulty == 'Easy') return 2;
    if (difficulty == 'Challenging') return 4;
    return 3;
  }

  bool _isUpdatingFollow = false;

  Future<void> _toggleFollow(String organizationId) async {
    if (_isUpdatingFollow) return;

    final provider = context.read<FollowedOrganizationsProvider>();

    final wasFollowing = provider.contains(organizationId);

    setState(() {
      _isUpdatingFollow = true;
    });

    try {
      final result = await provider.toggle(organizationId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result == WriteResult.queued
                ? offlineSaveMessage
                : wasFollowing
                ? 'Organization unfollowed.'
                : 'Organization followed.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to update following status.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingFollow = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final experienceProvider = context.watch<ExperienceProvider>();
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is! Organization) {
      return const Scaffold(body: EmptyView(message: 'Organization not found'));
    }
    final organization = arguments;
    final List<Experience> experiences = experienceProvider
        .getExperiencesByOrganization(organization.id);
    final Map<String, int> departments = {};

    for (final experience in experiences) {
      departments[experience.department] =
          (departments[experience.department] ?? 0) + 1;
    }

    final List<Experience> shown = [];
    for (final experience in experiences) {
      if (_selectedDepartment == null ||
          experience.department == _selectedDepartment) {
        shown.add(experience);
      }
    }
    return Scaffold(
      appBar: AppBar(title: Text(organization.name)),
      body: ListView(
        padding: AppSpacing.screen,
        children: [
          Row(
            children: [
              Image.network(organization.logoUrl, width: 64, height: 64),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(organization.name, style: AppTextStyles.title),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${organization.industry} · ${organization.location}',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _websiteOf(organization),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          Consumer<FollowedOrganizationsProvider>(
            builder: (context, provider, child) {
              if (provider.isLoading || _isUpdatingFollow) {
                return const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }

              if (provider.errorMessage != null) {
                return OutlinedButton(
                  onPressed: provider.loadItems,
                  child: const Text('Try again'),
                );
              }

              final isFollowing = provider.contains(organization.id);

              if (isFollowing) {
                return OutlinedButton(
                  onPressed: () {
                    _toggleFollow(organization.id);
                  },
                  child: const Text('Following'),
                );
              }

              return ElevatedButton(
                onPressed: () {
                  _toggleFollow(organization.id);
                },
                child: const Text('Follow'),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: experienceProvider.isLoading
                  ? const LoadingView()
                  : experienceProvider.errorMessage != null
                  ? Text(
                      experienceProvider.errorMessage!,
                      style: AppTextStyles.caption,
                    )
                  : experiences.isEmpty
                  ? const Text(
                      'No reviews yet for this organization.',
                      style: AppTextStyles.caption,
                    )
                  : _buildOverview(organization, experiences),
            ),
          ),

          if (departments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            const Text('Departments', style: AppTextStyles.heading),
            const SizedBox(height: AppSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final department in departments.keys)
                    _buildDepartmentCard(department, departments[department]!),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final experience in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ExperienceCard(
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
        ],
      ),
    );
  }

  Widget _buildOverview(
    Organization organization,
    List<Experience> experiences,
  ) {
    final List<String> topTech = [];
    for (final experience in experiences) {
      for (final tech in experience.technologies) {
        if (!topTech.contains(tech) && topTech.length < 3) {
          topTech.add(tech);
        }
      }
    }

    final first = experiences.first;
    final difficulty = _difficultyOf(first.interviewDifficulty);
    double total = 0;
    for (final experience in experiences) {
      total += experience.rating;
    }
    final averageRating = total / experiences.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: Text('Overview', style: AppTextStyles.label)),
            const Icon(Icons.star, size: 16, color: AppColors.warning),
            Text(
              ' ${averageRating.toStringAsFixed(1)}',
              style: AppTextStyles.label,
            ),
            Text(
              '  avg. of ${experiences.length} reviews',
              style: AppTextStyles.caption,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            const Text('Top tech', style: AppTextStyles.caption),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [for (final tech in topTech) Chip(label: Text(tech))],
              ),
            ),
          ],
        ),
        const Divider(height: AppSpacing.lg),
        const Text('Interview summary', style: AppTextStyles.label),
        const SizedBox(height: AppSpacing.sm),
        _summaryRow('Usually applied via', first.applicationChannel),
        _summaryRow('Common interviews', '~${first.interviewRounds} rounds'),
        Row(
          children: [
            const Expanded(
              child: Text('Avg. difficulty', style: AppTextStyles.caption),
            ),
            for (int i = 1; i <= 5; i++)
              Container(
                width: 16,
                height: 6,
                margin: const EdgeInsets.only(left: 3),
                color: i <= difficulty ? AppColors.primary : AppColors.border,
              ),
            const SizedBox(width: AppSpacing.sm),
            Text('$difficulty/5', style: AppTextStyles.label),
          ],
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.caption)),
          Text(value, style: AppTextStyles.label),
        ],
      ),
    );
  }

  Widget _buildDepartmentCard(String department, int reviewCount) {
    final isSelected = _selectedDepartment == department;
    return SizedBox(
      width: 150,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          side: BorderSide(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        margin: const EdgeInsets.only(right: AppSpacing.sm),
        child: ListTile(
          title: Text(department, style: AppTextStyles.label),
          subtitle: Text('$reviewCount reviews', style: AppTextStyles.caption),
          onTap: () {
            setState(() {
              _selectedDepartment = isSelected ? null : department;
            });
          },
        ),
      ),
    );
  }
}
