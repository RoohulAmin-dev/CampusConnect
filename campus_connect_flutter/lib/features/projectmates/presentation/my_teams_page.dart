import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../data/projectmates_service.dart';
import '../models/project_team.dart';
import 'projectmates_helpers.dart';

class MyTeamsPage extends StatefulWidget {
  const MyTeamsPage({
    required this.projectMatesService,
    required this.currentUserId,
    super.key,
  });

  final ProjectMatesService projectMatesService;
  final int currentUserId;

  @override
  State<MyTeamsPage> createState() => _MyTeamsPageState();
}

class _MyTeamsPageState extends State<MyTeamsPage> {
  List<_ProjectTeamView> _teams = const [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTeams();
  }

  Future<void> _loadTeams() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final teams = await widget.projectMatesService.getMyTeams();
      final members = await Future.wait(
        teams.map(
          (team) => widget.projectMatesService.getProjectMembers(
            team.projectId,
          ),
        ),
      );
      if (!mounted) return;
      setState(() {
        _teams = [
          for (var index = 0; index < teams.length; index++)
            _ProjectTeamView(
              team: teams[index],
              members: members[index],
              isOwner: members[index].any(
                (member) =>
                    member.userId == widget.currentUserId &&
                    member.isProjectCreator,
              ),
            ),
        ];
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(context),
        const SizedBox(height: 20),
        if (_isLoading)
          const SizedBox(
            height: 240,
            child: CcLoadingIndicator(message: 'Loading your project teams…'),
          )
        else if (_errorMessage != null)
          CcErrorState(message: _errorMessage!, onRetry: _loadTeams)
        else if (_teams.isEmpty)
          CcEmptyState(
            title: 'No project teams yet',
            message: 'Projects you own or join will appear here.',
            icon: Icons.groups_outlined,
            actionLabel: 'Browse Projects',
            onAction: () => context.go('/projectmates'),
          )
        else
          _buildTeams(context),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final intro = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Teams',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Projects you lead as owner or collaborate on as a member.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
        final actions = Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            CcButton(
              label: 'Project Discovery',
              icon: Icons.arrow_back,
              style: CcButtonStyle.secondary,
              onPressed: () => context.go('/projectmates'),
            ),
            IconButton(
              key: const Key('refresh-my-project-teams'),
              tooltip: 'Refresh my teams',
              onPressed: _isLoading ? null : _loadTeams,
              icon: const Icon(Icons.refresh),
            ),
          ],
        );
        if (constraints.maxWidth >= 740) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [Expanded(child: intro), actions],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [intro, const SizedBox(height: 16), actions],
        );
      },
    );
  }

  Widget _buildTeams(BuildContext context) {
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
            for (final view in _teams)
              SizedBox(
                width: cardWidth,
                child: _TeamCard(view: view),
              ),
          ],
        );
      },
    );
  }
}

class _ProjectTeamView {
  const _ProjectTeamView({
    required this.team,
    required this.members,
    required this.isOwner,
  });

  final MyProjectTeam team;
  final List<ProjectTeamMember> members;
  final bool isOwner;
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({required this.view});

  final _ProjectTeamView view;

  @override
  Widget build(BuildContext context) {
    final team = view.team;
    return CcCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              CcStatusChip(
                label: view.isOwner ? 'Owner' : 'Member',
                tone: view.isOwner ? CcStatusTone.info : CcStatusTone.neutral,
              ),
              CcStatusChip(
                label: team.status,
                tone: projectStatusTone(team.status),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            team.title,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            team.description,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          const SizedBox(height: 14),
          Text(
            'Team Members (${team.currentMemberCount} / ${team.teamCapacity})',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final member in view.members)
                CcStatusChip(
                  label:
                      '${member.fullName}${member.isProjectCreator ? ' (Owner)' : ' (Member)'}',
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (team.joinedAt != null)
            Text(
              'Joined ${formatProjectDate(team.joinedAt!)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (view.isOwner)
                CcButton(
                  label: 'Applications',
                  icon: Icons.assignment_outlined,
                  style: CcButtonStyle.secondary,
                  onPressed: () => context.go(
                    '/projectmates/applications/${team.projectId}',
                  ),
                ),
              CcButton(
                label: 'Project Details',
                icon: Icons.arrow_forward,
                onPressed: () => context.go(
                  '/projectmates/projects/${team.projectId}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
