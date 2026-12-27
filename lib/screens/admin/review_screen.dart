import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/verification_request.dart';
import '../../providers/admin_provider.dart';
import '../../providers/verification_provider.dart';
import '../../services/write_result.dart';
import '../../widgets/state_views.dart';

class ReviewScreen extends StatefulWidget {
  final VerificationRequest? request;

  const ReviewScreen({super.key, this.request});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  bool _isSubmitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _reviewRequest(
    VerificationRequest request, {
    required bool approve,
  }) async {
    if (_isSubmitting) return;

    if (!approve && !_formKey.currentState!.validate()) {
      return;
    }

    final reason = _reasonController.text.trim();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(approve ? 'Approve request?' : 'Reject request?'),
          content: Text(
            approve
                ? 'Are you sure you want to approve this verification request?'
                : 'Are you sure you want to reject this verification request?\n\nReason: $reason',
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
              child: Text(approve ? 'Approve' : 'Reject'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true || _isSubmitting) {
      return;
    }

    final adminProvider = context.read<AdminProvider>();
    final verificationProvider = context.read<VerificationProvider>();

    final isPending = verificationProvider.allRequests.any(
      (item) => item.id == request.id && item.status == 'Pending',
    );

    if (!adminProvider.isAdmin || !isPending) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This request cannot be reviewed anymore.'),
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final result = approve
          ? await verificationProvider.approve(request.id)
          : await verificationProvider.reject(request.id, reason);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result == WriteResult.queued
                ? offlineSaveMessage
                : approve
                ? 'Verification request approved.'
                : 'Verification request rejected.',
          ),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update the request. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminProvider = context.watch<AdminProvider>();

    final verificationProvider = context.watch<VerificationProvider>();

    if (adminProvider.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Review request')),
        body: const LoadingView(),
      );
    }

    if (adminProvider.errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Review request')),
        body: ErrorView(
          message: adminProvider.errorMessage!,
          onRetry: adminProvider.loadAdminStatus,
        ),
      );
    }

    if (!adminProvider.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Review request')),
        body: const EmptyView(
          icon: Icons.lock_outline,
          message: 'You do not have permission to access this page.',
        ),
      );
    }

    if (verificationProvider.isAdminLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Review request')),
        body: const LoadingView(),
      );
    }

    if (verificationProvider.adminErrorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Review request')),
        body: ErrorView(
          message: verificationProvider.adminErrorMessage!,
          onRetry: verificationProvider.loadAllRequests,
        ),
      );
    }

    final arguments = ModalRoute.of(context)?.settings.arguments;

    final selectedRequest =
        widget.request ?? (arguments is VerificationRequest ? arguments : null);

    final current = verificationProvider.allRequests
        .where((item) => item.id == selectedRequest?.id)
        .firstOrNull;

    if (current == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Review request')),
        body: const EmptyView(
          icon: Icons.description_outlined,
          message: 'Verification request not found.',
        ),
      );
    }

    final isPending = current.status == 'Pending';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Review request', style: AppTextStyles.title),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Student information', style: AppTextStyles.heading),
              const SizedBox(height: AppSpacing.sm),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      const CircleAvatar(child: Icon(Icons.person)),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              current.studentName,
                              style: AppTextStyles.label,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              current.studentInfo,
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              const Text(
                'Internship information',
                style: AppTextStyles.heading,
              ),
              const SizedBox(height: AppSpacing.sm),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InfoRow(
                        label: 'Organization',
                        value: current.organizationName,
                      ),
                      _InfoRow(label: 'Department', value: current.department),
                      _InfoRow(label: 'Role', value: current.role),
                      _InfoRow(label: 'Period', value: current.period),
                      _InfoRow(label: 'Submitted', value: current.submittedAt),
                      _InfoRow(label: 'Status', value: current.status),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              const Text('Supporting document', style: AppTextStyles.heading),
              const SizedBox(height: AppSpacing.sm),

              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.description_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    current.documentName.trim().isEmpty
                        ? 'No document provided'
                        : current.documentName,
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              if (isPending) ...[
                const Text('Review decision', style: AppTextStyles.heading),
                const SizedBox(height: AppSpacing.sm),

                Form(
                  key: _formKey,
                  child: TextFormField(
                    controller: _reasonController,
                    enabled: !_isSubmitting,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      labelText: 'Rejection reason',
                      hintText: 'Required only when rejecting',
                      alignLabelWithHint: true,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Write a reason to reject this request.';
                      }

                      return null;
                    },
                  ),
                ),

                const SizedBox(height: AppSpacing.md),

                if (_isSubmitting)
                  const LoadingView()
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            _reviewRequest(current, approve: false);
                          },
                          icon: const Icon(Icons.close),
                          label: const Text('Reject'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            _reviewRequest(current, approve: true);
                          },
                          icon: const Icon(Icons.check),
                          label: const Text('Approve'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
              ] else ...[
                Text(
                  'This request was ${current.status.toLowerCase()}.',
                  style: AppTextStyles.heading,
                ),

                if (current.status == 'Rejected' &&
                    current.rejectReason != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  const Text('Rejection reason', style: AppTextStyles.label),
                  const SizedBox(height: AppSpacing.sm),
                  Text(current.rejectReason!, style: AppTextStyles.body),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.xs),
          Text(value.isEmpty ? '-' : value, style: AppTextStyles.body),
        ],
      ),
    );
  }
}
