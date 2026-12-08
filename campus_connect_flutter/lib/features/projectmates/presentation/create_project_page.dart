import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_text_field.dart';
import '../data/projectmates_service.dart';
import '../models/project_skill.dart';

class CreateProjectPage extends StatefulWidget {
  const CreateProjectPage({required this.projectMatesService, super.key});

  final ProjectMatesService projectMatesService;

  @override
  State<CreateProjectPage> createState() => _CreateProjectPageState();
}

class _CreateProjectPageState extends State<CreateProjectPage> {
  static const _projectTypes = ['Academic', 'Personal', 'Research', 'Startup'];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _capacityController = TextEditingController(text: '4');
  final Set<int> _selectedSkillIds = {};
  List<ProjectSkill> _skills = const [];
  String _projectType = _projectTypes.first;
  String? _skillsError;
  String? _submitError;
  bool _isLoadingSkills = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadSkills();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  Future<void> _loadSkills() async {
    setState(() {
      _isLoadingSkills = true;
      _skillsError = null;
    });
    try {
      final skills = await widget.projectMatesService.getSkills();
      if (!mounted) return;
      setState(() {
        _skills = skills;
        _isLoadingSkills = false;
        _selectedSkillIds.removeWhere(
          (id) => !skills.any((skill) => skill.id == id),
        );
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _skillsError = exception.message;
        _isLoadingSkills = false;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() ||
        _isLoadingSkills ||
        _skillsError != null) {
      return;
    }
    final capacity = int.tryParse(_capacityController.text.trim());
    if (capacity == null) return;
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });
    try {
      final project = await widget.projectMatesService.createProject(
        title: _titleController.text,
        description: _descriptionController.text,
        projectType: _projectType,
        teamCapacity: capacity,
        requiredSkillIds: _selectedSkillIds.toList()..sort(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your project has been published.')),
      );
      context.go('/projectmates/projects/${project.id}');
    } on ApiException catch (exception) {
      if (mounted) setState(() => _submitError = exception.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String? _validateCapacity(String? value) {
    final capacity = int.tryParse(value?.trim() ?? '');
    if (capacity == null || capacity < 1 || capacity > 30) {
      return 'Enter a whole number from 1 to 30.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: CcButton(
                label: 'Back to ProjectMates',
                icon: Icons.arrow_back,
                style: CcButtonStyle.quiet,
                onPressed: _isSubmitting
                    ? null
                    : () => context.go('/projectmates'),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Create Project',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Publish a project and invite collaborators from your university.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            _buildForm(context, constraints.maxWidth),
          ],
        );
      },
    );
  }

  Widget _buildForm(BuildContext context, double maxWidth) {
    return CcCard(
      padding: EdgeInsets.all(maxWidth < 520 ? 16 : 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CcTextField(
              key: const Key('project-title'),
              controller: _titleController,
              label: 'Project Title',
              hint: 'e.g., Smart Campus Bus Arrival Tracker',
              maxLength: 180,
              textCapitalization: TextCapitalization.sentences,
              validator: (value) {
                final title = value?.trim() ?? '';
                if (title.isEmpty) return 'Enter a project title.';
                if (title.length > 180) {
                  return 'The title must be 180 characters or fewer.';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final fields = [_buildProjectTypeField(), _buildCapacityField()];
                if (constraints.maxWidth >= 620) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: fields[0]),
                      const SizedBox(width: 16),
                      Expanded(child: fields[1]),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    fields[0],
                    const SizedBox(height: 16),
                    fields[1],
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            CcTextField(
              key: const Key('project-description'),
              controller: _descriptionController,
              label: 'Description',
              hint: 'Outline project goals, timeline, and what collaborators will work on...',
              minLines: 4,
              maxLines: 8,
              maxLength: 3000,
              textCapitalization: TextCapitalization.sentences,
              validator: (value) {
                final description = value?.trim() ?? '';
                if (description.isEmpty) return 'Enter a project description.';
                if (description.length > 3000) {
                  return 'The description must be 3,000 characters or fewer.';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            _buildSkills(context),
            if (_skillsError != null) ...[
              const SizedBox(height: 14),
              CcInlineError(message: _skillsError!),
              Align(
                alignment: Alignment.centerLeft,
                child: CcButton(
                  label: 'Retry skills',
                  style: CcButtonStyle.quiet,
                  onPressed: _isLoadingSkills ? null : _loadSkills,
                ),
              ),
            ],
            if (_submitError != null) ...[
              const SizedBox(height: 14),
              CcInlineError(message: _submitError!),
            ],
            const SizedBox(height: 20),
            Divider(height: 1, color: Theme.of(context).dividerColor),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 10,
              children: [
                CcButton(
                  label: 'Cancel',
                  style: CcButtonStyle.secondary,
                  onPressed: _isSubmitting
                      ? null
                      : () => context.go('/projectmates'),
                ),
                CcButton(
                  key: const Key('publish-project'),
                  label: 'Publish Project',
                  icon: Icons.publish_outlined,
                  isLoading: _isSubmitting,
                  onPressed: _isSubmitting ||
                          _isLoadingSkills ||
                          _skillsError != null
                      ? null
                      : _submit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectTypeField() {
    return DropdownButtonFormField<String>(
      key: const Key('project-type'),
      initialValue: _projectType,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Project Type'),
      items: [
        for (final type in _projectTypes)
          DropdownMenuItem(value: type, child: Text(type)),
      ],
      onChanged: _isSubmitting
          ? null
          : (value) {
              if (value != null) setState(() => _projectType = value);
            },
    );
  }

  Widget _buildCapacityField() {
    return CcTextField(
      key: const Key('team-capacity'),
      controller: _capacityController,
      label: 'Team Capacity',
      hint: 'Maximum team size, including the project owner',
      keyboardType: TextInputType.number,
      validator: _validateCapacity,
    );
  }

  Widget _buildSkills(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Select Required Skills (up to 50)',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 10),
        if (_isLoadingSkills)
          const CcLoadingIndicator(message: 'Loading available skills…')
        else if (_skillsError == null && _skills.isEmpty)
          Text(
            'No active skills are available. You can still publish without selecting skills.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final skill in _skills)
                FilterChip(
                  key: ValueKey('project-skill-${skill.id}'),
                  label: Text(skill.name),
                  selected: _selectedSkillIds.contains(skill.id),
                  onSelected: _isSubmitting
                      ? null
                      : (selected) {
                          if (selected && _selectedSkillIds.length >= 50) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'A project can list at most 50 required skills.',
                                ),
                              ),
                            );
                            return;
                          }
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
      ],
    );
  }
}
