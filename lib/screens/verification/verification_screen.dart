import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/verification_request.dart';
import '../../providers/auth_provider.dart';
import '../../providers/organization_provider.dart';
import '../../providers/verification_provider.dart';
import '../../services/write_result.dart';
import '../../widgets/state_views.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _roleController = TextEditingController();
  final _departmentController = TextEditingController();
  final _periodController = TextEditingController();

  // The ID, not the object: the list is rebuilt with new objects whenever
  // Firestore sends an update.
  String? _organizationId;
  String? _fileName;
  bool _showFileError = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _roleController.dispose();
    _departmentController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  Color _statusColor(String status) {
    if (status == 'Approved') return AppColors.success;
    if (status == 'Rejected') return AppColors.error;
    return AppColors.warning;
  }

  // No file storage on the free plan: we only keep the document name.
  void _pickFile() {
    setState(() {
      _fileName = 'internship_certificate.pdf';
      _showFileError = false;
    });
  }

  Future<void> _submit() async {
    final formValid = _formKey.currentState!.validate();
    setState(() {
      _showFileError = _fileName == null;
    });
    if (!formValid || _fileName == null) return;

    final profile = context.read<AuthProvider>().profile;
    final organization = context
        .read<OrganizationProvider>()
        .organizations
        .where((item) => item.id == _organizationId)
        .firstOrNull;
    if (organization == null) return;

    final request = VerificationRequest(
      id: '',
      organizationId: organization.id,
      organizationName: organization.name,
      studentName: profile?.fullName ?? '',
      studentInfo: profile == null
          ? ''
          : '${profile.major} · Class of ${profile.graduationYear ?? '-'}',
      department: _departmentController.text.trim(),
      role: _roleController.text.trim(),
      period: _periodController.text.trim(),
      submittedAt: '',
      documentName: _fileName!,
      status: 'Pending',
    );

    setState(() => _isSubmitting = true);
    try {
      final result = await context.read<VerificationProvider>().submitRequest(
        request,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result == WriteResult.queued
                ? offlineSaveMessage
                : 'Request submitted',
          ),
        ),
      );
      _formKey.currentState!.reset();
      _roleController.clear();
      _departmentController.clear();
      _periodController.clear();
      setState(() {
        _organizationId = null;
        _fileName = null;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not submit the request. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final organizations = context.watch<OrganizationProvider>().organizations;
    final verification = context.watch<VerificationProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Verify internship')),
      body: ListView(
        padding: AppSpacing.screen,
        children: [
          Form(
            key: _formKey,
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  // Start over if the available organizations change.
                  key: ValueKey(organizations.map((o) => o.id).join(',')),
                  isExpanded: true,
                  initialValue: organizations.any((o) => o.id == _organizationId)
                      ? _organizationId
                      : null,
                  decoration: const InputDecoration(labelText: 'Organization'),
                  hint: const Text('Select an organization'),
                  items: [
                    for (final organization in organizations)
                      DropdownMenuItem(
                        value: organization.id,
                        child: Text(
                          organization.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _organizationId = value),
                  validator: (value) =>
                  value == null ? 'Select the organization.' : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _roleController,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    hintText: 'e.g. Software Engineering Intern',
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Enter your role.'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _departmentController,
                  decoration: const InputDecoration(
                    labelText: 'Department',
                    hintText: 'e.g. Engineering',
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Enter the department.'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _periodController,
                  decoration: const InputDecoration(
                    labelText: 'Period',
                    hintText: 'e.g. Jul – Aug 2026',
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Enter the internship period.'
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // document box (name only)
          Card(
            child: ListTile(
              leading: Icon(
                _fileName == null
                    ? Icons.upload_file_outlined
                    : Icons.description_outlined,
                size: 40,
                color: AppColors.primary,
              ),
              title: Text(_fileName ?? 'Upload document'),
              subtitle: Text(
                _fileName == null ? 'PDF, JPG or PNG' : 'Press to change',
              ),
              onTap: _pickFile,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              _showFileError
                  ? 'Upload a document first.'
                  : 'e.g. internship certificate, acceptance email',
              style: _showFileError
                  ? const TextStyle(fontSize: 12, color: AppColors.error)
                  : AppTextStyles.caption,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Text('Submit request'),
          ),
          const SizedBox(height: AppSpacing.xl),

          // my requests
          Row(
            children: [
              const Expanded(
                child: Text('My requests', style: AppTextStyles.heading),
              ),
              Text(
                '${verification.myRequests.length} total',
                style: AppTextStyles.caption,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (verification.isLoading)
            const LoadingView()
          else if (verification.errorMessage != null)
            ErrorView(
              message: verification.errorMessage!,
              onRetry: verification.loadMyRequests,
            )
          else if (verification.myRequests.isEmpty)
              const EmptyView(message: 'No verification requests yet.')
            else
              for (final request in verification.myRequests)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Card(
                    child: ListTile(
                      titleAlignment: ListTileTitleAlignment.center,
                      title: Text(request.organizationName),
                      subtitle: Text(
                        request.submittedAt.isEmpty
                            ? '${request.role}\nWaiting to be sent'
                            : '${request.role}\n'
                                  'Submitted ${request.submittedAt}',
                      ),
                      isThreeLine: true,
                      trailing: Text(
                        request.status,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _statusColor(request.status),
                        ),
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}