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
import '../models/project_application.dart';
import '../models/project_team.dart';
import 'projectmates_helpers.dart';

class ProjectDetailsPage extends StatefulWidget {
  const ProjectDetailsPage({
    required this.projectMatesService,
    required this.projectId,
    required this.currentUserId,
    required this.canApply,
    super.key,
  });

  final ProjectMatesService projectMatesService;
  final int projectId;
  final int currentUserId;
  final bool canApply;

  @override
  State<ProjectDetailsPage> createState() => _ProjectDetailsPageState();
}

class _ProjectDetailsPageState extends State<ProjectDetailsPage> {
  final _applicationFormKey = GlobalKey<FormState>();
  final _applicationMessageController = TextEditingController();
  CampusProject? _project;
  List<ProjectTeamMember> _members = const [];
  List<ProjectApplication> _myApplications = const [];
  bool _isLoading = true;
  bool _isSubmittingApplication = false;
  String? _errorMessage;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _loadProject();
  }

  @override
  void dispose() {
    _applicationMessageController.dispose();
    super.dispose();
  }

  Future<void> _loadProject() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _actionError = null;
    });
    try {
      if (widget.projectId <= 0) {
        throw const ApiException(message: 'The project ID is invalid.');
      }
      final project = await widget.projectMatesService.getProject(
        widget.projectId,
      );
      final members = await widget.projectMatesService.getProjectMembers(
        widget.projectId,
      );
      final applications = widget.canApply
          ? await widget.projectMatesService.getMyApplications()
          : const <ProjectApplication>[];
      if (!mounted) return;
      setState(() {
        _project = project;
        _members = members;
        _myApplications = applications;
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

  Future<void> _submitApplication() async {
    if (!_applicationFormKey.currentState!.validate()) return;
    setState(() {
      _isSubmittingApplication = true;
      _actionError = null;
    });
    try {
      await widget.projectMatesService.submitApplication(
        projectId: widget.projectId,
        message: _applicationMessageController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your application has been submitted.')),
      );
      _applicationMessageController.clear();
      await _loadProject();
    } on ApiException catch (exception) {
      if (mounted) setState(() => _actionError = exception.message);
    } finally {
      if (mounted) setState(() => _isSubmittingApplication = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: CcButton(
            label: 'Back to ProjectMates',
            icon: Icons.arrow_back,
            style: CcButtonStyle.quiet,
            onPressed: () => context.go('/projectmates'),
          ),
        ),
        const SizedBox(height: 12),
        if (_isLoading)
          const SizedBox(
            height: 240,
            child: CcLoadingIndicator(message: 'Loading project…'),
          )
        else if (_errorMessage != null)
          CcErrorState(message: _errorMessage!, onRetry: _loadProject)
        else if (_project != null)
          _buildDetails(context, _project!),
      ],
    );
  }

  Widget _buildDetails(BuildContext context, CampusProject project) {
    final isOwner = _members.any(
      (member) =>
          member.userId == widget.currentUserId && member.isProjectCreator,
    );
    final isMember = _members.any(
      (member) => member.userId == widget.currentUserId,
    );
    final availablePositions =
        (project.teamCapacity - _members.length)
            .clamp(0, project.teamCapacity)
            .toInt();
    ProjectApplication? myApplication;
    for (final application in _myApplications) {
      if (application.projectId == project.id) {
        myApplication = application;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final projectInformation = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildProjectCard(context, project),
                const SizedBox(height: 20),
                _buildMembersCard(context, project),
              ],
            );
            final applicationPanel = _buildApplicationPanel(
              context,
              project,
              isOwner: isOwner,
              isMember: isMember,
              myApplication: myApplication,
              availablePositions: availablePositions,
            );
            if (constraints.maxWidth >= 1000) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 8, child: projectInformation),
                  const SizedBox(width: 20),
                  Expanded(flex: 4, child: applicationPanel),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                projectInformation,
                const SizedBox(height: 20),
                applicationPanel,
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildProjectCard(BuildContext context, CampusProject project) {
    return CcCard(
      padding: const EdgeInsets.all(24),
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
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Text(
            project.description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
          const SizedBox(height: 20),
          Text(
            'Required Skills',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          if (project.requiredSkills.isEmpty)
            Text(
              'No specific skills were listed.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final skill in project.requiredSkills)
                  CcStatusChip(label: skill.name),
              ],
            ),
          const SizedBox(height: 20),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          const SizedBox(height: 14),
          Wrap(
            spacing: 20,
            runSpacing: 10,
            children: [
              _ProjectMetadata(
                icon: Icons.person_outline,
                label: 'Project owner',
                value: project.creatorName,
              ),
              _ProjectMetadata(
                icon: Icons.groups_outlined,
                label: 'Team capacity',
                value: '${_members.length} / ${project.teamCapacity} members',
              ),
              _ProjectMetadata(
                icon: Icons.calendar_today_outlined,
                label: 'Published',
                value: formatProjectDate(project.createdAt),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMembersCard(BuildContext context, CampusProject project) {
    return CcCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Current Team Members',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '${_members.length} / ${project.teamCapacity}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_members.isEmpty)
            const Text('No team members are listed yet.')
          else
            for (var index = 0; index < _members.length; index++) ...[
              if (index > 0) const SizedBox(height: 10),
              _MemberRow(member: _members[index]),
            ],
        ],
      ),
    );
  }

  Widget _buildApplicationPanel(
    BuildContext context,
    CampusProject project, {
    required bool isOwner,
    required bool isMember,
    required ProjectApplication? myApplication,
    required int availablePositions,
  }) {
    if (isOwner) {
      return CcCard(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Your Project',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text('You own this project and can review applications.'),
            const SizedBox(height: 16),
            CcButton(
              label: 'View Applications',
              icon: Icons.assignment_outlined,
              onPressed: () =>
                  context.go('/projectmates/applications/${project.id}'),
            ),
          ],
        ),
      );
    }
    if (isMember) {
      return _applicationNotice(
        context,
        title: 'You are on this team',
        message: 'Your membership is already recorded for this project.',
        icon: Icons.verified_outlined,
      );
    }
    if (myApplication != null) {
      return CcCard(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Your Application',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            CcStatusChip(
              label: myApplication.status,
              tone: applicationStatusTone(myApplication.status),
            ),
            const SizedBox(height: 10),
            Text('Submitted ${formatProjectDate(myApplication.appliedAt)}'),
            if (myApplication.message?.isNotEmpty == true) ...[
              const SizedBox(height: 10),
              Text(myApplication.message!),
            ],
          ],
        ),
      );
    }
    if (!widget.canApply) {
      return _applicationNotice(
        context,
        title: 'Student applications',
        message: 'Only approved student accounts can apply to projects.',
        icon: Icons.lock_outline,
      );
    }
    if (project.status != 'Open' && project.status != 'InProgress') {
      return _applicationNotice(
        context,
        title: 'Applications closed',
        message: 'This project is not accepting applications.',
        icon: Icons.event_busy_outlined,
      );
    }
    if (availablePositions <= 0) {
      return _applicationNotice(
        context,
        title: 'Team is full',
        message: 'There are no available positions for this project.',
        icon: Icons.groups_outlined,
      );
    }
    return CcCard(
      padding: const EdgeInsets.all(22),
      child: Form(
        key: _applicationFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Apply to Join',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              '$availablePositions ${availablePositions == 1 ? 'position' : 'positions'} available. Share how you could contribute.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            CcTextField(
              key: const Key('project-application-message'),
              controller: _applicationMessageController,
              label: 'Application Note (Optional)',
              hint: 'Mention relevant coursework or experience.',
              minLines: 4,
              maxLines: 6,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              validator: (value) => (value?.length ?? 0) > 1000
                  ? 'The note must be 1,000 characters or fewer.'
                  : null,
            ),
            if (_actionError != null) ...[
              const SizedBox(height: 12),
              CcInlineError(message: _actionError!),
            ],
            const SizedBox(height: 14),
            CcButton(
              key: const Key('submit-project-application'),
              label: 'Submit Application',
              icon: Icons.send_outlined,
              expand: true,
              isLoading: _isSubmittingApplication,
              onPressed: _isSubmittingApplication
                  ? null
                  : _submitApplication,
            ),
          ],
        ),
      ),
    );
  }

  Widget _applicationNotice(
    BuildContext context, {
    required String title,
    required String message,
    required IconData icon,
  }) {
    return CcCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 10),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(message, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member});

  final ProjectTeamMember member;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.go('/users/${member.userId}'),
      child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            foregroundColor: Theme.of(context).colorScheme.primary,
            child: const Icon(Icons.person_outline),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.fullName, style: Theme.of(context).textTheme.titleSmall),
                if (member.departmentName != null)
                  Text(
                    member.departmentName!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          CcStatusChip(
            label: member.isProjectCreator ? 'Owner' : 'Member',
            tone: member.isProjectCreator
                ? CcStatusTone.info
                : CcStatusTone.neutral,
          ),
        ],
      ),
      ),
    );
  }
}

class _ProjectMetadata extends StatelessWidget {
  const _ProjectMetadata({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 18,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 7),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Text(value, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ],
    );
  }
}
