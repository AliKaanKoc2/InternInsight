import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/experience.dart';
import '../../data/models/organization.dart';
import '../../providers/experience_provider.dart';
import '../../providers/organization_provider.dart';
import '../../providers/verification_provider.dart';
import '../../services/write_result.dart';
import '../../widgets/state_views.dart';

/// Create a new experience, or edit one when an [Experience] is passed
/// as the route argument (Profile -> Edit).
class AddExperienceScreen extends StatefulWidget {
  const AddExperienceScreen({super.key});

  @override
  State<AddExperienceScreen> createState() => _AddExperienceScreenState();
}

class _AddExperienceScreenState extends State<AddExperienceScreen> {
  final _stepOneKey = GlobalKey<FormState>();
  final _stepTwoKey = GlobalKey<FormState>();

  // Text fields
  final _roleController = TextEditingController();
  final _startController = TextEditingController();
  final _endController = TextEditingController();
  final _salaryController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _commentController = TextEditingController();
  final _prosController = TextEditingController();
  final _consController = TextEditingController();
  final _roundsController = TextEditingController();
  final _techController = TextEditingController();

  // Dropdowns and other inputs
  String? _organizationId;
  String? _department;
  String _country = 'Turkey';
  String? _city;
  String _workType = 'On-site';
  String? _currency;
  String? _channel;
  String? _interviewType;
  String? _difficulty;
  bool _anonymous = false;
  int _rating = 0;
  final List<String> _technologies = [];

  int _step = 0;
  bool _showRatingError = false;
  bool _isSaving = false;

  // Set when editing an existing experience.
  Experience? _editing;
  bool _initialized = false;

  final List<String> _departments = [
    'Software',
    'Data',
    'R&D',
    'Hardware',
    'Product',
    'Marketing',
    'HR',
    'Other',
  ];
  final List<String> _countries = ['Turkey', 'Other'];
  final List<String> _cities = ['Istanbul', 'Ankara', 'Izmir', 'Kocaeli', 'Other'];
  final List<String> _workTypes = ['On-site', 'Hybrid', 'Remote'];
  final List<String> _currencies = ['TRY', 'USD', 'EUR'];
  final List<String> _channels = [
    'Career site',
    'LinkedIn',
    'Referral',
    'University',
    'Other',
  ];
  final List<String> _interviewTypes = ['Technical', 'HR', 'Case study', 'Mixed'];
  final List<String> _difficulties = ['1/5', '2/5', '3/5', '4/5', '5/5'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is Experience) {
      _fillFrom(argument);
    }
  }

  @override
  void dispose() {
    _roleController.dispose();
    _startController.dispose();
    _endController.dispose();
    _salaryController.dispose();
    _descriptionController.dispose();
    _commentController.dispose();
    _prosController.dispose();
    _consController.dispose();
    _roundsController.dispose();
    _techController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // Edit mode: fill the form from an existing experience.
  // ---------------------------------------------------------------------
  void _fillFrom(Experience experience) {
    _editing = experience;
    _organizationId = experience.organizationId;
    _roleController.text = experience.position;
    _department = _pick(experience.department, _departments);

    final dates = experience.duration.split(' – ');
    if (dates.length == 2) {
      _startController.text = dates[0];
      _endController.text = dates[1];
    }

    final place = experience.location.split(', ');
    if (place.isNotEmpty) _city = _pick(place.first, _cities);
    if (place.length > 1) _country = _pick(place[1], _countries) ?? 'Turkey';

    _workType = _pick(experience.workType, _workTypes) ?? 'On-site';
    _salaryController.text = experience.salary;
    _currency = _pick(experience.currency, _currencies);
    _descriptionController.text = experience.projectDescription;
    _anonymous = experience.isAnonymous;

    _rating = experience.rating.round().clamp(0, 5).toInt();
    _commentController.text = experience.review;
    _prosController.text = experience.pros.join('\n');
    _consController.text = experience.cons.join('\n');

    _channel = _pick(experience.applicationChannel, _channels);
    _roundsController.text =
    experience.interviewRounds > 0 ? '${experience.interviewRounds}' : '';
    _interviewType = _pick(experience.interviewType, _interviewTypes);
    _difficulty = _difficultyValue(experience.interviewDifficulty);

    _technologies
      ..clear()
      ..addAll(experience.technologies);
  }

  // Returns [value] if it is one of [items]; 'Other' or null otherwise,
  // so a dropdown never gets a value that is not in its list.
  String? _pick(String value, List<String> items) {
    if (items.contains(value)) return value;
    if (value.isNotEmpty && items.contains('Other')) return 'Other';
    return null;
  }

  // The detail screen understands Easy / Medium / Challenging.
  String _difficultyLabel(String value) {
    final number = int.tryParse(value.split('/').first) ?? 3;
    if (number <= 2) return 'Easy';
    if (number == 3) return 'Medium';
    return 'Challenging';
  }

  String? _difficultyValue(String label) {
    if (label == 'Easy') return '2/5';
    if (label == 'Medium') return '3/5';
    if (label == 'Challenging') return '4/5';
    return null;
  }

  List<String> _lines(String text) {
    return text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  // ---------------------------------------------------------------------
  // Validators
  // ---------------------------------------------------------------------
  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required.';
    }
    return null;
  }

  String? _date(String? value) {
    final parts = (value ?? '').trim().split('/');
    if (parts.length != 3) {
      return 'Use dd/mm/yyyy.';
    }
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null || parts[2].length != 4) {
      return 'Use dd/mm/yyyy.';
    }
    if (month < 1 || month > 12) {
      return 'Month must be 1-12.';
    }
    if (day < 1 || day > 31) {
      return 'Day must be 1-31.';
    }
    if (year < 2000 || year > 2030) {
      return 'Year: 2000-2030.';
    }
    return null;
  }

  String? _select(Object? value) {
    return value == null ? 'Select one.' : null;
  }

  // ---------------------------------------------------------------------
  // Small widgets
  // ---------------------------------------------------------------------
  Widget _stepLabel(String text, bool active) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.md),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: active ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _dropdown(
      String label,
      List<String> items,
      String? value,
      ValueChanged<String?> onChanged, {
        bool required = true,
      }) {
    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      hint: const Text('Select'),
      items: [
        for (final item in items)
          DropdownMenuItem(
            value: item,
            child: Text(item, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
      validator: required ? _select : null,
    );
  }

  void _addTechnology() {
    _techController.clear();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add technology'),
          content: TextField(
            controller: _techController,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'e.g. Flutter'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final tech = _techController.text.trim();
                if (tech.isNotEmpty && !_technologies.contains(tech)) {
                  setState(() {
                    _technologies.add(tech);
                  });
                }
                Navigator.pop(dialogContext);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  // ---------------------------------------------------------------------
  // Save
  // ---------------------------------------------------------------------
  Future<void> _submit(List<Organization> organizations) async {
    final formValid = _stepTwoKey.currentState!.validate();
    setState(() {
      _showRatingError = _rating == 0;
    });
    if (!formValid || _rating == 0) return;

    Organization? organization;
    for (final item in organizations) {
      if (item.id == _organizationId) organization = item;
    }
    if (organization == null) {
      setState(() => _step = 0);
      return;
    }

    final editing = _editing;
    final experience = Experience(
      id: editing?.id ?? '',
      authorId: editing?.authorId ?? '', // set by the service on create
      company: organization.name,
      position: _roleController.text.trim(),
      department: _department!,
      location: '${_city!}, $_country',
      workType: _workType,
      duration: '${_startController.text.trim()} – ${_endController.text.trim()}',
      rating: _rating.toDouble(),
      isVerified: editing?.isVerified ?? false,
      recommends: _rating >= 4,
      createdAt: editing?.createdAt ?? DateTime.now(),
      review: _commentController.text.trim(),
      pros: _lines(_prosController.text),
      cons: _lines(_consController.text),
      applicationChannel: _channel!,
      interviewRounds: int.parse(_roundsController.text.trim()),
      interviewDifficulty: _difficultyLabel(_difficulty!),
      interviewDescription:
      '${_interviewType!} interview, ${_roundsController.text.trim()} round(s)',
      technologies: List.of(_technologies),
      organizationId: organization.id,
      projectDescription: _descriptionController.text.trim(),
      interviewType: _interviewType!,
      salary: _salaryController.text.trim(),
      currency: _currency ?? '',
      isAnonymous: _anonymous,
    );

    setState(() => _isSaving = true);
    try {
      final provider = context.read<ExperienceProvider>();
      final result = editing == null
          ? await provider.addExperience(experience)
          : await provider.updateExperience(experience);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result == WriteResult.queued
                ? offlineSaveMessage
                : editing == null
                ? 'Experience shared'
                : 'Experience updated',
          ),
        ),
      );

      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      } else {
        _resetForm(); // opened as the "Add" tab
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _resetForm() {
    _stepOneKey.currentState?.reset();
    _stepTwoKey.currentState?.reset();
    for (final controller in [
      _roleController,
      _startController,
      _endController,
      _salaryController,
      _descriptionController,
      _commentController,
      _prosController,
      _consController,
      _roundsController,
    ]) {
      controller.clear();
    }
    setState(() {
      _step = 0;
      _organizationId = null;
      _department = null;
      _city = null;
      _currency = null;
      _channel = null;
      _interviewType = null;
      _difficulty = null;
      _rating = 0;
      _anonymous = false;
      _technologies.clear();
    });
  }

  // ---------------------------------------------------------------------
  // Step 1: internship
  // ---------------------------------------------------------------------
  Widget _organizationField(List<Organization> choices) {
    return DropdownButtonFormField<String>(
      // Rebuild when the list changes (e.g. after a new approval).
      key: ValueKey(choices.length),
      isExpanded: true,
      initialValue: choices.any((o) => o.id == _organizationId)
          ? _organizationId
          : null,
      decoration: const InputDecoration(labelText: 'Organization'),
      hint: const Text('Select organization'),
      items: [
        for (final organization in choices)
          DropdownMenuItem(
            value: organization.id,
            child: Text(organization.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      // The organization of an existing post cannot be changed.
      onChanged: _editing == null
          ? (value) => setState(() => _organizationId = value)
          : null,
      validator: _select,
    );
  }

  Widget _buildStepOne(List<Organization> choices) {
    return Form(
      key: _stepOneKey,
      child: Column(
        children: [
          _organizationField(choices),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _dropdown(
                  'Department',
                  _departments,
                  _department,
                      (value) => _department = value,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextFormField(
                  controller: _roleController,
                  decoration: const InputDecoration(
                    labelText: 'Role title',
                    hintText: 'e.g. SW Intern',
                  ),
                  validator: _required,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _startController,
                  keyboardType: TextInputType.datetime,
                  decoration: const InputDecoration(
                    labelText: 'Start date',
                    hintText: 'dd/mm/yyyy',
                  ),
                  validator: _date,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextFormField(
                  controller: _endController,
                  keyboardType: TextInputType.datetime,
                  decoration: const InputDecoration(
                    labelText: 'End date',
                    hintText: 'dd/mm/yyyy',
                  ),
                  validator: _date,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _dropdown(
                  'Country',
                  _countries,
                  _country,
                      (value) => _country = value ?? 'Turkey',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _dropdown('City', _cities, _city, (value) => _city = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _dropdown(
                  'Working type',
                  _workTypes,
                  _workType,
                      (value) => _workType = value ?? 'On-site',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextFormField(
                  controller: _salaryController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Salary (optional)',
                    hintText: 'Amount',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _dropdown(
            'Currency',
            _currencies,
            _currency,
                (value) => _currency = value,
            required: false,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _descriptionController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Project description',
              hintText: 'Your tasks and what was expected from you',
              alignLabelWithHint: true,
            ),
            validator: _required,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Expanded(
                child: Text('Post anonymously', style: AppTextStyles.body),
              ),
              Switch(
                value: _anonymous,
                onChanged: (value) => setState(() => _anonymous = value),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Step 2: review, interview, technologies
  // ---------------------------------------------------------------------
  Widget _buildStepTwo() {
    return Form(
      key: _stepTwoKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Review', style: AppTextStyles.heading),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Expanded(
                child: Text('Overall rating', style: AppTextStyles.body),
              ),
              for (int i = 1; i <= 5; i++)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    setState(() {
                      _rating = i;
                      _showRatingError = false;
                    });
                  },
                  icon: Icon(
                    i <= _rating ? Icons.star : Icons.star_border,
                    color: AppColors.warning,
                  ),
                ),
            ],
          ),
          if (_showRatingError)
            const Text(
              'Give a rating.',
              style: TextStyle(fontSize: 12, color: AppColors.error),
            ),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _commentController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Comment',
              hintText: 'How was your internship?',
              alignLabelWithHint: true,
            ),
            validator: _required,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _prosController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Pros (optional)',
                    hintText: 'One per line',
                    alignLabelWithHint: true,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextFormField(
                  controller: _consController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Cons (optional)',
                    hintText: 'One per line',
                    alignLabelWithHint: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text('Interview process', style: AppTextStyles.heading),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _dropdown(
                  'Applied via',
                  _channels,
                  _channel,
                      (value) => _channel = value,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextFormField(
                  controller: _roundsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Rounds',
                    hintText: 'e.g. 2',
                  ),
                  validator: (value) {
                    final rounds = int.tryParse(value?.trim() ?? '');
                    if (rounds == null || rounds < 1 || rounds > 10) {
                      return 'Enter 1-10.';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _dropdown(
                  'Interview type',
                  _interviewTypes,
                  _interviewType,
                      (value) => _interviewType = value,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _dropdown(
                  'Difficulty',
                  _difficulties,
                  _difficulty,
                      (value) => _difficulty = value,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text('Technologies', style: AppTextStyles.heading),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (final tech in _technologies)
                Chip(
                  label: Text(tech),
                  onDeleted: () => setState(() => _technologies.remove(tech)),
                ),
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
                onPressed: _addTechnology,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Shown when the student has no approved verification yet.
  Widget _needsVerification() {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        children: [
          const EmptyView(
            message: 'You can share an experience after your internship '
                'is verified. Send a verification request first.',
            icon: Icons.verified_user_outlined,
          ),
          OutlinedButton(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.verification),
            child: const Text('Go to verification'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final organizationProvider = context.watch<OrganizationProvider>();
    final verification = context.watch<VerificationProvider>();
    final isEditing = _editing != null;

    // Only verified organizations can be chosen. When editing, the
    // organization of the existing post is always available.
    final approvedIds = verification.approvedOrganizationIds;
    final choices = organizationProvider.organizations
        .where((o) =>
    approvedIds.contains(o.id) ||
        (isEditing && o.id == _editing!.organizationId))
        .toList();

    Widget body;
    if (organizationProvider.isLoading || verification.isLoading) {
      body = const Padding(
        padding: EdgeInsets.only(top: AppSpacing.xl),
        child: LoadingView(),
      );
    } else if (organizationProvider.errorMessage != null ||
        verification.errorMessage != null) {
      body = ErrorView(
        message: organizationProvider.errorMessage ??
            verification.errorMessage!,
        onRetry: () {
          organizationProvider.loadOrganizations();
          verification.loadMyRequests();
        },
      );
    } else if (choices.isEmpty) {
      body = _needsVerification();
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _stepLabel('1. Internship', _step == 0),
                _stepLabel('2. Review', _step == 1),
                _stepLabel('3. Interview', _step == 1),
                _stepLabel('4. Tech', _step == 1),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Offstage(offstage: _step != 0, child: _buildStepOne(choices)),
          Offstage(offstage: _step != 1, child: _buildStepTwo()),
          const SizedBox(height: AppSpacing.lg),
          if (_step == 0)
            ElevatedButton(
              onPressed: () {
                if (_stepOneKey.currentState!.validate()) {
                  setState(() => _step = 1);
                }
              },
              child: const Text('Next'),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                    _isSaving ? null : () => setState(() => _step = 0),
                    child: const Text('Back'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving
                        ? null
                        : () => _submit(organizationProvider.organizations),
                    child: _isSaving
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : Text(isEditing ? 'Save changes' : 'Submit'),
                  ),
                ),
              ],
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit experience' : 'Share an internship'),
      ),
      body: ListView(
        padding: AppSpacing.screen,
        children: [body],
      ),
    );
  }
}