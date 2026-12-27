import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/organization_provider.dart';
import 'providers/user_collection_provider.dart';
import 'providers/admin_provider.dart';

import 'firebase_options.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';

import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/search/search_screen.dart';
import 'screens/organizations/organization_list_screen.dart';
import 'screens/organizations/organization_detail_screen.dart';
import 'screens/organizations/following_screen.dart';
import 'screens/experience/experience_detail_screen.dart';
import 'screens/experience/add_experience_screen.dart';
import 'screens/saved/saved_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/verification/verification_screen.dart';
import 'screens/admin/admin_screen.dart';
import 'screens/admin/review_screen.dart';
import 'screens/main_shell.dart';
import 'providers/experience_provider.dart';
import 'providers/search_provider.dart';
import 'providers/auth_provider.dart';
import 'services/firebase_auth_service.dart';
import 'screens/auth/auth_wrapper.dart';
import 'providers/verification_provider.dart';
import 'widgets/offline_banner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const InternInsightApp());
}

class InternInsightApp extends StatelessWidget {
  const InternInsightApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(FirebaseAuthService()),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => SearchProvider(context.read<AuthProvider>()),
        ),
        ChangeNotifierProvider(create: (_) => OrganizationProvider()),
        ChangeNotifierProvider(create: (_) => ExperienceProvider()),
        ChangeNotifierProvider(create: (_) => SavedExperiencesProvider()),
        ChangeNotifierProvider(create: (_) => FollowedOrganizationsProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
        ChangeNotifierProvider(create: (_) => VerificationProvider()),
      ],
      child: MaterialApp(
        title: 'InternInsight',
        debugShowCheckedModeBanner: false,
        home: const AuthWrapper(),
        theme: AppTheme.light,
        builder: (context, child) =>
            OfflineBanner(child: child ?? const SizedBox.shrink()),
        routes: {
          AppRoutes.login: (context) => const LoginScreen(),
          AppRoutes.register: (context) => const RegisterScreen(),
          AppRoutes.home: (context) => const MainShell(),
          AppRoutes.search: (context) => const SearchScreen(),
          AppRoutes.organizations: (context) => const OrganizationListScreen(),
          AppRoutes.organizationDetail: (context) =>
              const OrganizationDetailScreen(),
          AppRoutes.following: (context) => const FollowingScreen(),
          AppRoutes.experienceDetail: (context) =>
              const ExperienceDetailScreen(),
          AppRoutes.addExperience: (context) => const AddExperienceScreen(),
          AppRoutes.saved: (context) => const SavedScreen(),
          AppRoutes.profile: (context) => const ProfileScreen(),
          AppRoutes.verification: (context) => const VerificationScreen(),
          AppRoutes.admin: (context) => const AdminScreen(),
          AppRoutes.review: (context) => const ReviewScreen(),
        },
      ),
    );
  }
}
