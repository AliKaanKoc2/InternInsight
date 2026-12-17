import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../providers/admin_provider.dart';
import '../../providers/verification_provider.dart';
import '../../widgets/state_views.dart';
import 'review_screen.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final adminProvider = context.watch<AdminProvider>();

    if (adminProvider.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Verification requests')),
        body: const LoadingView(),
      );
    }

    if (adminProvider.errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Verification requests')),
        body: ErrorView(
          message: adminProvider.errorMessage!,
          onRetry: adminProvider.loadAdminStatus,
        ),
      );
    }

    if (!adminProvider.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Verification requests')),
        body: const EmptyView(
          icon: Icons.lock_outline,
          message: 'You do not have permission to access this page.',
        ),
      );
    }

    final userId = context.select<VerificationProvider, String?>(
      (provider) => provider.userId,
    );

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Verification requests')),
        body: const LoadingView(),
      );
    }

    return _AdminRequestsView(key: ValueKey(userId));
  }
}

class _AdminRequestsView extends StatefulWidget {
  const _AdminRequestsView({super.key});

  @override
  State<_AdminRequestsView> createState() => _AdminRequestsViewState();
}

class _AdminRequestsViewState extends State<_AdminRequestsView> {
  static const List<String> _statuses = ['Pending', 'Approved', 'Rejected'];

  bool _started = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<VerificationProvider>().loadAllRequests();

      setState(() {
        _started = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final verificationProvider = context.watch<VerificationProvider>();

    return DefaultTabController(
      length: _statuses.length,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Verification requests'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Pending'),
              Tab(text: 'Approved'),
              Tab(text: 'Rejected'),
            ],
          ),
        ),
        body: SafeArea(
          child: Builder(
            builder: (context) {
              if (!_started || verificationProvider.isAdminLoading) {
                return const LoadingView();
              }

              if (verificationProvider.adminErrorMessage != null) {
                return ErrorView(
                  message: verificationProvider.adminErrorMessage!,
                  onRetry: verificationProvider.loadAllRequests,
                );
              }

              return TabBarView(
                children: _statuses.map((status) {
                  final requests = verificationProvider.allRequestsWithStatus(
                    status,
                  );

                  if (requests.isEmpty) {
                    return EmptyView(
                      icon: Icons.inbox_outlined,
                      message: 'No ${status.toLowerCase()} requests.',
                    );
                  }

                  return ListView.separated(
                    padding: AppSpacing.screen,
                    itemCount: requests.length,
                    separatorBuilder: (context, index) {
                      return const SizedBox(height: AppSpacing.sm);
                    },
                    itemBuilder: (context, index) {
                      final request = requests[index];

                      return Card(
                        key: ValueKey(request.id),
                        child: ListTile(
                          titleAlignment: ListTileTitleAlignment.center,
                          leading: const CircleAvatar(
                            child: Icon(Icons.person),
                          ),
                          title: Text(request.studentName),
                          subtitle: Text(
                            '${request.organizationName} · '
                            '${request.role}\n'
                            'Submitted ${request.submittedAt}',
                          ),
                          isThreeLine: true,
                          trailing: const Text(
                            'Review ›',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (context) =>
                                    ReviewScreen(request: request),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  );
                }).toList(),
              );
            },
          ),
        ),
      ),
    );
  }
}
