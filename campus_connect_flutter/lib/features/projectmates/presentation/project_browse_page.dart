import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../../../core/widgets/cc_text_field.dart';
import '../data/projectmates_service.dart';
import '../models/project.dart';
import '../models/project_skill.dart';
import 'projectmates_helpers.dart';

class ProjectBrowsePage extends StatefulWidget {
  const ProjectBrowsePage({
    required this.projectMatesService,
    required this.canManageProjects,
    super.key,
  });

  final ProjectMatesService projectMatesService;
  final bool canManageProjects;

  @override
  State<ProjectBrowsePage> createState() => _ProjectBrowsePageState();
}

class _ProjectBrowsePageState extends State<ProjectBrowsePage> {
  final _searchController = TextEditingController();
  List<ProjectSkill> _skills = const [];
  List<CampusProject> _projects = const [];
  int? _selectedSkillId;
  Timer? _searchTimer;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final skills = await widget.projectMatesService.getSkills();
      final projects = await widget.projectMatesService.getProjects();
      if (!mounted) return;
      setState(() {
        _skills = skills;
        _projects = projects;
        _isLoading = false;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadProjects() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final projects = await widget.projectMatesService.getProjects(
        search: _searchController.text,
        skillId: _selectedSkillId,
      );
      if (!mounted) return;
      setState(() {
        _projects = projects;
        _isLoading = false;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    _searchTimer?.cancel();
    _searchTimer = Timer(
      const Duration(milliseconds: 350),
      _loadProjects,
    );
  }

  void _onSkillChanged(int? skillId) {
    setState(() => _selectedSkillId = skillId);
    _loadProjects();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() => _selectedSkillId = null);
    _loadProjects();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(context),
        const SizedBox(height: 20),
        _buildFilters(context),
        const SizedBox(height: 20),
        if (_isLoading)
          const SizedBox(
            height: 240,
            child: CcLoadingIndicator(message: 'Loading campus projects…'),
          )
        else if (_errorMessage != null)
          CcErrorState(
            message: _errorMessage!,
            onRetry: _skills.isEmpty ? _loadInitialData : _loadProjects,
          )
        else
          _buildProjects(context),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final actions = Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (widget.canManageProjects)
              CcButton(
                label: 'My Applications',
                icon: Icons.assignment_outlined,
                style: CcButtonStyle.secondary,
                onPressed: () => context.go('/projectmates/applications'),
              ),
            if (widget.canManageProjects)
              CcButton(
                label: 'My Teams',
                icon: Icons.groups_outlined,
                style: CcButtonStyle.secondary,
                onPressed: () => context.go('/projectmates/my-teams'),
              ),
            if (widget.canManageProjects)
              CcButton(
                label: 'Create Project',
                icon: Icons.add,
                onPressed: () => context.go('/projectmates/create'),
              ),
          ],
        );
        final intro = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Project Discovery',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Find collaborators and projects across your university.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
        if (constraints.maxWidth >= 940) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [Expanded(child: intro), actions],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            intro,
            if (widget.canManageProjects) ...[
              const SizedBox(height: 16),
              actions,
            ],
          ],
        );
      },
    );
  }

  Widget _buildFilters(BuildContext context) {
    return CcCard(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final skillWidth = constraints.maxWidth < 520
              ? constraints.maxWidth
              : (constraints.maxWidth * 0.34).clamp(210.0, 320.0).toDouble();
          final searchWidth = constraints.maxWidth < 520
              ? constraints.maxWidth
              : constraints.maxWidth - skillWidth - 14;
          return Wrap(
            spacing: 14,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: searchWidth,
                child: CcTextField(
                  key: const Key('project-search'),
                  controller: _searchController,
                  label: 'Search projects',
                  hint: 'Search project titles and descriptions',
                  maxLength: 100,
                  prefixIcon: Icons.search,
                  textInputAction: TextInputAction.search,
                  onChanged: _onSearchChanged,
                  onFieldSubmitted: (_) => _loadProjects(),
                ),
              ),
              SizedBox(
                width: skillWidth,
                child: DropdownButtonFormField<int?>(
                  key: const Key('project-skill-filter'),
                  initialValue: _selectedSkillId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Required skill'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All skills'),
                    ),
                    for (final skill in _skills)
                      DropdownMenuItem<int?>(
                        value: skill.id,
                        child: Text(
                          skill.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _onSkillChanged,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProjects(BuildContext context) {
    if (_projects.isEmpty) {
      final noFilters =
          _searchController.text.trim().isEmpty && _selectedSkillId == null;
      return CcEmptyState(
        title: noFilters ? 'No projects available' : 'No matching projects',
        message: noFilters
            ? 'There are no open campus projects to show right now.'
            : 'Try a different search or required skill.',
        icon: Icons.groups_outlined,
        actionLabel: noFilters ? null : 'Clear filters',
        onAction: noFilters ? null : _clearFilters,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000 ? 2 : 1;
        final cardWidth =
            ((constraints.maxWidth - (columns - 1) * 20) / columns)
                .clamp(0.0, double.infinity)
                .toDouble();
        return Wrap(
          spacing: 20,
          runSpacing: 20,
          children: [
            for (final project in _projects)
              SizedBox(
                width: cardWidth,
                child: _ProjectCard(
                  project: project,
                  onTap: () => context.go('/projectmates/projects/${project.id}'),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.onTap});

  final CampusProject project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      onTap: onTap,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              CcStatusChip(label: project.projectType, tone: CcStatusTone.info),
              CcStatusChip(
                label: project.status,
                tone: projectStatusTone(project.status),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            project.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            project.description,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          if (project.requiredSkills.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Required Skills',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final skill in project.requiredSkills)
                  CcStatusChip(label: skill.name),
              ],
            ),
          ],
          const SizedBox(height: 18),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.person_outline, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  project.creatorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              Text(
                'Capacity ${project.teamCapacity}',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
