import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import 'auth_validators.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _majors = [
    'Computer Science and Engineering',
    'Electronics Engineering',
    'Industrial Engineering',
    'Management',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _major;
  int? _graduationYear;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  final _graduationYears = List.generate(
    7,
        (index) => DateTime.now().year + index,
  );

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    await auth.register(
      email: _emailController.text,
      password: _passwordController.text,
      fullName: _nameController.text,
      major: _major!,
      graduationYear: _graduationYear!,
    );

    // On success, close this screen; AuthWrapper underneath now shows home.
    if (mounted && auth.authError == null) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isLoading = auth.action == AuthAction.register;

    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: AppSpacing.screen,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  hintText: 'Name Surname',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter your full name.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'name@sabanciuniv.edu',
                ),
                validator: validateSabanciEmail,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
                validator: validateSignupPassword,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Major'),
                hint: const Text('Select major'),
                items: [
                  for (final major in _majors)
                    DropdownMenuItem(
                      value: major,
                      child: Text(major, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) => _major = value,
                validator: (value) =>
                value == null ? 'Select your major.' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<int>(
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Graduation year'),
                items: [
                  for (final year in _graduationYears)
                    DropdownMenuItem(value: year, child: Text('$year')),
                ],
                onChanged: (value) => _graduationYear = value,
                validator: (value) =>
                value == null ? 'Select your graduation year.' : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              if (auth.authError != null) ...[
                Text(
                  auth.authError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              ElevatedButton(
                onPressed: isLoading ? null : _submit,
                child: isLoading
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Text('Create account'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Already have an account? Log in'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}