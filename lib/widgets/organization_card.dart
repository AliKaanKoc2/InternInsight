import 'package:flutter/material.dart';

import '../core/routes/app_routes.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../data/models/organization.dart';

import 'package:provider/provider.dart';

import '../providers/experience_provider.dart';
import 'organization_logo.dart';

class OrganizationCard extends StatelessWidget {
  final Organization organization;

  const OrganizationCard({super.key, required this.organization});

  @override
  Widget build(BuildContext context) {
    final experiences = context
        .watch<ExperienceProvider>()
        .getExperiencesByOrganization(organization.id);

    double total = 0;
    for (final experience in experiences) {
      total += experience.rating;
    }
    final ratingText = experiences.isEmpty
        ? '–'
        : (total / experiences.length).toStringAsFixed(1);
    final countText = experiences.length == 1
        ? '1 experience'
        : '${experiences.length} experiences';

    return Card(
      child: ListTile(
        leading: OrganizationLogo(url: organization.logoUrl),
        title: Text(organization.name, style: AppTextStyles.heading),
        subtitle: Text(
          '${organization.industry} · ${organization.location}',
          style: AppTextStyles.caption,
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, size: 16, color: AppColors.warning),
                Text(ratingText, style: AppTextStyles.label),
              ],
            ),
            Text(
              countText,
              style: AppTextStyles.caption,
            ),
          ],
        ),
        onTap: () {
          Navigator.pushNamed(
            context,
            AppRoutes.organizationDetail,
            arguments: organization,
          );
        },
      ),
    );
  }
}
