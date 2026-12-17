import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/state_views.dart';
import '../main_shell.dart';
import 'login_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.status == SessionStatus.resolving) {
      return const Scaffold(body: LoadingView());
    }

    if (auth.status == SessionStatus.unavailable) {
      return Scaffold(
        body: ErrorView(
          message: 'Could not check your session.',
          onRetry: auth.retrySession,
        ),
      );
    }

    if (auth.status == SessionStatus.signedIn) {
      return const MainShell();
    }

    // Only signedOut is left.
    return const LoginScreen();
  }
}