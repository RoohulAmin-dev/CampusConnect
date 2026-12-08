import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../data/projectmates_service.dart';
import '../models/project.dart';
import '../models/project_application.dart';
import 'projectmates_helpers.dart';

class ProjectApplicationsPage extends StatefulWidget {
  const ProjectApplicationsPage({
    required this.projectMatesService,
    required this.projectId,
    super.key,
  });

  final ProjectMatesService projectMatesService;
  final int? projectId;

  @override
  State<ProjectApplicationsPage> createState() =>
      _ProjectApplicationsPageState();
}

class _ProjectApplicationsPageState extends State<ProjectApplicationsPage> {
  CampusProject? _project;
  List<ProjectApplicant> _incomingApplications = const [];
  List<ProjectApplication> _myApplications = const [];
  bool _isLoading = true;
  int? _processingApplicationId;
  String? _errorMessage;
  String? _decisionError;

  @override
  void initState() {
    super.initState();
    _loadApplications();
  }

  Future<void> _loadApplications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _decisionError = null;
    });
    try {
      CampusProject? project;
      List<ProjectApplicant> incoming = const [];
      final projectId = widget.projectId;
      if (projectId != null) {
        if (projectId <= 0) {
          throw const ApiException(message: 'The project ID is invalid.');
        }
        project = await widget.projectMatesService.getProject(projectId);
        incoming = await widget.projectMatesService.getProjectApplications(
          projectId,
        );
      }
      final myApplications = await widget.projectMatesService.getMyApplications();
      if (!mounted) return;
      setState(() {
        _project = project;
        _incomingApplications = incoming;
        _myApplications = myApplications;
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

  Future<void> _decideApplication(
    ProjectApplicant application, {
    required bool accept,
  }) async {
    final projectId = widget.projectId;
    if (projectId == null) return;
    final confirmed = await showCcConfirmationDialog(
      context,
      title: accept ? 'Accept applicant?' : 'Reject applicant?',
      message: accept
          ? 'Accept ${application.fullName} into ${_project?.title ?? 'this project'}?'
          : 'Reject the application from ${application.fullName}?',
      confirmLabel: accept ? 'Accept' : 'Reject',
      isDestructive: !accept,
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _processingApplicationId = application.id;
      _decisionError = null;
    });
    try {
      if (accept) {
        await widget.projectMatesService.acceptApplication(
          projectId: projectId,
          applicationId: application.id,
        );
      } else {
        await widget.projectMatesService.rejectApplication(
          projectId: projectId,
          applicationId: application.id,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? 'Applicant accepted into the project.'
                : 'Application rejected.',
          ),
        ),
      );
      await _loadApplications();
    } on ApiException catch (exception) {
      if (mounted) setState(() => _decisionError = exception.message);
    } finally {
      if (mounted) setState(() => _processingApplicationId = null);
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
        Text(
          'Project Applications',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          widget.projectId == null
              ? 'Track the applications you have submitted to campus projects.'
              : 'Review applications for ${_project?.title ?? 'your project'} and track your own requests.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        if (_decisionError != null) ...[
          const SizedBox(height: 16),
          CcInlineError(message: _decisionError!),
        ],
        const SizedBox(height: 20),
        if (_isLoading)
          const SizedBox(
            height: 240,
            child: CcLoadingIndicator(message: 'Loading applications…'),
          )
        else if (_errorMessage != null)
          CcErrorState(message: _errorMessage!, onRetry: _loadApplications)
        else
          _buildSections(context),
      ],
    );
  }

  Widget _buildSections(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.projectId != null) ...[
          _buildIncomingApplications(context),
          const SizedBox(height: 28),
        ],
        _buildMyApplications(context),
      ],
    );
  }

  Widget _buildIncomingApplications(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Incoming Applications',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          _project?.title ?? '',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        if (_incomingApplications.isEmpty)
          const CcEmptyState(
            title: 'No applications yet',
            message: 'New applications for this project will appear here.',
            icon: Icons.inbox_outlined,
          )
        else
          for (var index = 0; index < _incomingApplications.length; index++) ...[
            if (index > 0) const SizedBox(height: 14),
            _ApplicantCard(
              applicant: _incomingApplications[index],
              isProcessing:
                  _processingApplicationId == _incomingApplications[index].id,
              onDecision: (accept) => _decideApplication(
                _incomingApplications[index],
                accept: accept,
              ),
            ),
          ],
      ],
    );
  }

  Widget _buildMyApplications(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'My Applications',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        if (_myApplications.isEmpty)
          CcEmptyState(
            title: 'No applications submitted',
            message: 'When you apply to join a project, its status will appear here.',
            icon: Icons.assignment_outlined,
            actionLabel: 'Browse Projects',
            onAction: () => context.go('/projectmates'),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900 ? 2 : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * 16) / columns;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final application in _myApplications)
                    SizedBox(
                      width: width,
                      child: _MyApplicationCard(application: application),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _ApplicantCard extends StatelessWidget {
  const _ApplicantCard({
    required this.applicant,
    required this.isProcessing,
    required this.onDecision,
  });

  final ProjectApplicant applicant;
  final bool isProcessing;
  final ValueChanged<bool> onDecision;

  @override
  Widget build(BuildContext context) {
    final canDecide = applicant.status == 'Pending';
    return CcCard(
      padding: const EdgeInsets.all(20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final applicantInfo = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          applicant.fullName,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        CcStatusChip(
                          label: applicant.status,
                          tone: applicationStatusTone(applicant.status),
                        ),
                      ],
                    ),
                    if (applicant.departmentName != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        applicant.departmentName!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 7),
                    Text(
                      'Applied ${formatProjectDate(applicant.appliedAt)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (applicant.message?.isNotEmpty == true) ...[
                      const SizedBox(height: 12),
                      Text(
                        applicant.message!,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(height: 1.4),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
          final actions = Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              CcButton(
                label: 'Reject',
                icon: Icons.close,
                style: CcButtonStyle.secondary,
                isLoading: isProcessing,
                onPressed: canDecide && !isProcessing
                    ? () => onDecision(false)
                    : null,
              ),
              CcButton(
                label: 'Accept',
                icon: Icons.check,
                isLoading: isProcessing,
                onPressed: canDecide && !isProcessing
                    ? () => onDecision(true)
                    : null,
              ),
            ],
          );
          if (constraints.maxWidth >= 720) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: applicantInfo),
                if (canDecide) ...[
                  const SizedBox(width: 16),
                  actions,
                ],
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              applicantInfo,
              if (canDecide) ...[const SizedBox(height: 16), actions],
            ],
          );
        },
      ),
    );
  }
}

class _MyApplicationCard extends StatelessWidget {
  const _MyApplicationCard({required this.application});

  final ProjectApplication application;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      padding: const EdgeInsets.all(18),
      onTap: () => context.go(
        '/projectmates/projects/${application.projectId}',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  application.projectTitle,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              CcStatusChip(
                label: application.status,
                tone: applicationStatusTone(application.status),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Applied ${formatProjectDate(application.appliedAt)} · Owner: ${application.projectCreatorName}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (application.message?.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text(
              application.message!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
