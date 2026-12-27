import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/routes/app_routes.dart';
import '../../data/models/student_profile.dart';
import '../../widgets/experience_card.dart';
import '../../providers/user_collection_provider.dart';

import 'package:provider/provider.dart';

import '../../providers/experience_provider.dart';
import '../../providers/admin_provider.dart';
import '../../data/models/experience.dart';
import '../../widgets/state_views.dart';
import '../../providers/auth_provider.dart';
import '../../services/write_result.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));

    return words
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word[0].toUpperCase())
        .join();
  }

  Future<void> _editProfile(StudentProfile profile) async {
    final formKey = GlobalKey<FormState>();

    String editedName = profile.fullName;
    String editedMajor = profile.major;
    int? editedYear = profile.graduationYear;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit profile'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Full name', style: AppTextStyles.label),
                  const SizedBox(height: 2),

                  TextFormField(
                    initialValue: profile.fullName,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter your name.';
                      }
                      return null;
                    },
                    onSaved: (value) {
                      editedName = value!.trim();
                    },
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const Text('Major', style: AppTextStyles.label),
                  const SizedBox(height: 2),

                  TextFormField(
                    initialValue: profile.major,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter your major.';
                      }
                      return null;
                    },
                    onSaved: (value) {
                      editedMajor = value!.trim();
                    },
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const Text('Graduation Year', style: AppTextStyles.label),
                  const SizedBox(height: 2),

                  TextFormField(
                    initialValue: profile.graduationYear?.toString() ?? '',
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    validator: (value) {
                      final year = int.tryParse(value?.trim() ?? '');

                      if (year == null || year < 2000 || year > 2100) {
                        return 'Enter a year between 2000 and 2100.';
                      }
                      return null;
                    },
                    onSaved: (value) {
                      editedYear = int.parse(value!.trim());
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  formKey.currentState!.save();
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    final authProvider = context.read<AuthProvider>();

    if (authProvider.uid != profile.uid || authProvider.isBusy) {
      return;
    }

    final updatedProfile = StudentProfile(
      uid: profile.uid,
      email: profile.email,
      fullName: editedName,
      major: editedMajor,
      graduationYear: editedYear,
    );

    await authProvider.saveProfile(updatedProfile);

    if (!mounted || authProvider.uid != profile.uid) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          authProvider.profileStatus == ProfileStatus.ready
              ? 'Profile updated successfully.'
              : authProvider.profileError ??
                    'Unable to confirm profile update.',
        ),
      ),
    );
  }

  Future<void> _deleteExperience(Experience experience) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete experience?'),
          content: Text(
            'Are you sure you want to delete your experience '
            'at ${experience.company}? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: AppColors.error),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      final result = await context.read<ExperienceProvider>().deleteExperience(
        experience,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result == WriteResult.queued
                ? offlineSaveMessage
                : 'Experience deleted successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to delete experience. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isAdmin = context.watch<AdminProvider>().isAdmin;
    final profile = authProvider.profile;

    if (authProvider.profileStatus == ProfileStatus.loading ||
        authProvider.profileStatus == ProfileStatus.idle) {
      return const Scaffold(body: SafeArea(child: LoadingView()));
    }

    if (authProvider.profileStatus == ProfileStatus.loadFailed ||
        profile == null) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ErrorView(
                message:
                    authProvider.profileError ??
                    'Your profile could not be found.',
                onRetry: authProvider.reloadProfile,
              ),
              TextButton(
                onPressed: authProvider.signOut,
                child: const Text('Log out'),
              ),
            ],
          ),
        ),
      );
    }

    final experienceProvider = context.watch<ExperienceProvider>();

    final savedProvider = context.watch<SavedExperiencesProvider>();

    final followingProvider = context.watch<FollowedOrganizationsProvider>();

    final savedCount = savedProvider.ids
        .where((id) => experienceProvider.getExperienceById(id) != null)
        .length;

    final myExperiences = experienceProvider.myExperiences;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Profile', style: AppTextStyles.title),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      _initials(profile.fullName),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.surface,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.fullName, style: AppTextStyles.heading),
                        SizedBox(height: AppSpacing.xs),
                        Text(
                          '${profile.major} • Class of ${profile.graduationYear ?? '-'}',
                          style: AppTextStyles.caption,
                        ),
                        SizedBox(height: AppSpacing.xs),
                        Text(profile.email, style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: authProvider.isBusy
                      ? null
                      : () => _editProfile(profile),
                  child: const Text('Edit profile'),
                ),
              ),

              if (authProvider.profileStatus == ProfileStatus.saving)
                const LinearProgressIndicator(),

              if (authProvider.profileStatus == ProfileStatus.saveFailed)
                ErrorView(
                  message:
                      authProvider.profileError ??
                      'Unable to save your profile.',
                  onRetry: authProvider.retryProfileSave,
                ),

              const Divider(color: AppColors.border),

              ListTile(
                leading: const Icon(
                  Icons.bookmark_outline,
                  color: AppColors.primary,
                ),
                title: const Text(
                  'Saved experiences',
                  style: AppTextStyles.body,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      savedProvider.isLoading ||
                              savedProvider.errorMessage != null ||
                              experienceProvider.isLoading ||
                              experienceProvider.errorMessage != null
                          ? '—'
                          : '$savedCount',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.saved);
                },
              ),

              ListTile(
                leading: const Icon(
                  Icons.business_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Following', style: AppTextStyles.body),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      followingProvider.isLoading ||
                              followingProvider.errorMessage != null
                          ? '—'
                          : '${followingProvider.count}',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.following);
                },
              ),

              ListTile(
                leading: const Icon(
                  Icons.verified_user_outlined,
                  color: AppColors.primary,
                ),
                title: const Text(
                  'Internship verification',
                  style: AppTextStyles.body,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.verification);
                },
              ),

              if (isAdmin)
                ListTile(
                  leading: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text(
                    'Admin verification',
                    style: AppTextStyles.body,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pushNamed(context, AppRoutes.admin);
                  },
                ),

              const SizedBox(height: AppSpacing.lg),
              const Divider(color: AppColors.border),
              const SizedBox(height: AppSpacing.md),

              const Text('My experiences', style: AppTextStyles.heading),
              const SizedBox(height: AppSpacing.sm),

              if (experienceProvider.isLoading)
                const LoadingView()
              else if (experienceProvider.errorMessage != null)
                ErrorView(
                  message: experienceProvider.errorMessage!,
                  onRetry: experienceProvider.loadExperiences,
                )
              else if (myExperiences.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'No experiences shared yet',
                          style: AppTextStyles.body,
                        ),
                        SizedBox(height: AppSpacing.sm),
                        Text(
                          'Share your internship experience to help other students.',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...myExperiences.map((experience) {
                  return Padding(
                    key: ValueKey(experience.id),
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Column(
                      children: [
                        ExperienceCard(
                          experience: experience,
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              AppRoutes.experienceDetail,
                              arguments: experience,
                            );
                          },
                        ),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.addExperience,
                                  arguments: experience,
                                );
                              },
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Edit'),
                            ),

                            TextButton.icon(
                              onPressed: () {
                                _deleteExperience(experience);
                              },
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: AppColors.error,
                              ),
                              label: const Text(
                                'Delete',
                                style: TextStyle(color: AppColors.error),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),

              const SizedBox(height: AppSpacing.sm),

              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, AppRoutes.addExperience);
                },
                icon: const Icon(Icons.add),
                label: const Text('Share an experience'),
              ),

              const SizedBox(height: AppSpacing.lg),
              const Divider(color: AppColors.border),

              ListTile(
                leading: const Icon(Icons.logout, color: AppColors.error),
                title: const Text('Log out', style: AppTextStyles.body),
                onTap: () async {
                  final bool? confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) {
                      return AlertDialog(
                        title: const Text('Log out?'),
                        content: const Text(
                          'Are you sure you want to log out?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(dialogContext, false);
                            },
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(dialogContext, true);
                            },
                            child: const Text('Log out'),
                          ),
                        ],
                      );
                    },
                  );

                  if (!context.mounted) return;

                  if (confirmed == true) {
                    await context.read<AuthProvider>().signOut();
                    if (!context.mounted) return;
                    // Go back to the first screen (AuthWrapper), which now shows Login.
                    Navigator.popUntil(context, (route) => route.isFirst);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
