import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_text_field.dart';
import '../../auth/presentation/session_controller.dart';
import '../../projectmates/models/project_skill.dart';
import '../data/user_profile_service.dart';
import '../models/public_user_profile.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({
    required this.userProfileService,
    required this.session,
    super.key,
  });

  final UserProfileService userProfileService;
  final SessionController session;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _bioController = TextEditingController();
  final _degreeProgramController = TextEditingController();
  final _semesterController = TextEditingController();
  final _graduationYearController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;
  String? _saveError;

  List<ProjectSkill> _skillCatalog = const [];
  final Set<int> _selectedSkillIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _bioController.dispose();
    _degreeProgramController.dispose();
    _semesterController.dispose();
    _graduationYearController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final userId = widget.session.user?.userId;
    if (userId == null) {
      setState(() {
        _loadError = 'You must be signed in to edit your profile.';
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait<Object?>([
        widget.userProfileService.getPublicProfile(userId),
        widget.userProfileService.getSkillCatalog(),
      ]);
      if (!mounted) return;
      final profile = results[0] as PublicUserProfile;
      final catalog = results[1] as List<ProjectSkill>;
      setState(() {
        _bioController.text = profile.bio ?? '';
        _degreeProgramController.text = profile.degreeProgram ?? '';
        _semesterController.text = profile.semester?.toString() ?? '';
        _graduationYearController.text =
            profile.graduationYear?.toString() ?? '';
        _skillCatalog = catalog;
        final selectedNames = {
          for (final name in profile.skills) name.toLowerCase(),
        };
        _selectedSkillIds
          ..clear()
          ..addAll(
            catalog
                .where((skill) => selectedNames.contains(skill.name.toLowerCase()))
                .map((skill) => skill.id),
          );
        _isLoading = false;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _loadError = exception.message;
        _isLoading = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _loadError = exception.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      await widget.userProfileService.updateMyProfile(
        bio: _emptyToNull(_bioController.text),
        degreeProgram: _emptyToNull(_degreeProgramController.text),
        semester: _parseOptionalInt(_semesterController.text),
        graduationYear: _parseOptionalInt(_graduationYearController.text),
        skillIds: _selectedSkillIds.toList(),
      );
      if (!mounted) return;
      context.go('/profile');
    } on ApiException catch (exception) {
      if (mounted) {
        setState(() {
          _saveError = exception.message;
          _isSaving = false;
        });
      }
    } on FormatException catch (exception) {
      if (mounted) {
        setState(() {
          _saveError = exception.message;
          _isSaving = false;
        });
      }
    }
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  int? _parseOptionalInt(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return int.tryParse(trimmed);
  }

  String? _validateOptionalRange(
    String? value, {
    required int min,
    required int max,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < min || parsed > max) {
      return 'Enter a value between $min and $max, or leave it blank.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CcLoadingIndicator(message: 'Loading your profile…'),
      );
    }

    if (_loadError != null) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CcInlineError(message: _loadError!),
              const SizedBox(height: 12),
              CcButton(
                label: 'Retry',
                style: CcButtonStyle.secondary,
                icon: Icons.refresh,
                onPressed: _load,
              ),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: CcCard(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Edit profile',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'These details are visible to students at your university.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                CcTextField(
                  controller: _bioController,
                  label: 'Bio',
                  hint: 'A short introduction…',
                  maxLines: 4,
                  maxLength: 1000,
                  validator: (value) {
                    if ((value?.trim().length ?? 0) > 1000) {
                      return 'Bio must be 1000 characters or fewer.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CcTextField(
                  controller: _degreeProgramController,
                  label: 'Degree program',
                  hint: 'e.g., BS Computer Science',
                  maxLength: 120,
                  validator: (value) {
                    if ((value?.trim().length ?? 0) > 120) {
                      return 'Degree program must be 120 characters or fewer.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: CcTextField(
                        controller: _semesterController,
                        label: 'Semester',
                        hint: '1–12',
                        keyboardType: TextInputType.number,
                        validator: (value) => _validateOptionalRange(
                          value,
                          min: 1,
                          max: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: CcTextField(
                        controller: _graduationYearController,
                        label: 'Graduation year',
                        hint: 'e.g., 2028',
                        keyboardType: TextInputType.number,
                        validator: (value) => _validateOptionalRange(
                          value,
                          min: 2000,
                          max: 2100,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Skills',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                if (_skillCatalog.isEmpty)
                  Text(
                    'No skills are available to select yet.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final skill in _skillCatalog)
                        FilterChip(
                          label: Text(skill.name),
                          selected: _selectedSkillIds.contains(skill.id),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedSkillIds.add(skill.id);
                              } else {
                                _selectedSkillIds.remove(skill.id);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                if (_saveError != null) ...[
                  const SizedBox(height: 16),
                  CcInlineError(message: _saveError!),
                ],
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: CcButton(
                        label: 'Cancel',
                        style: CcButtonStyle.secondary,
                        onPressed: _isSaving
                            ? null
                            : () => context.go('/profile'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CcButton(
                        label: 'Save changes',
                        isLoading: _isSaving,
                        icon: Icons.save_outlined,
                        onPressed: _isSaving ? null : _save,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
