import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cc_avatar.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../../auth/models/session_user.dart';
import '../../community/data/community_service.dart';
import '../../community/models/community_post.dart';
import '../../complaints/data/complaint_service.dart';
import '../../complaints/models/complaint.dart';
import '../../complaints/models/department_complaint.dart';
import '../../complaints/presentation/complaint_presentation_helpers.dart';
import '../../marketplace/data/marketplace_service.dart';
import '../../marketplace/models/marketplace_listing.dart';
import '../../projectmates/data/projectmates_service.dart';
import '../../projectmates/models/project.dart';

class OverviewPage extends StatefulWidget {
  const OverviewPage({
    required this.user,
    required this.communityService,
    required this.complaintService,
    required this.marketplaceService,
    required this.projectMatesService,
    super.key,
  });

  final SessionUser user;
  final CommunityService communityService;
  final ComplaintService complaintService;
  final MarketplaceService marketplaceService;
  final ProjectMatesService projectMatesService;

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  late Future<List<CommunityPost>> _posts;
  late Future<List<CampusProject>> _projects;
  late Future<List<MarketplaceListing>> _listings;
  late Future<List<_ComplaintSummary>> _complaints;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    _posts = widget.communityService.getPosts();
    _projects = widget.projectMatesService.getProjects();
    _listings = widget.marketplaceService.getListings();
    _complaints = _loadComplaints();
  }

  Future<List<_ComplaintSummary>> _loadComplaints() async {
    if (widget.user.isDepartmentRepresentative) {
      final complaints = await widget.complaintService
          .getDepartmentComplaints();
      return complaints.map(_ComplaintSummary.fromDepartment).toList();
    }
    if (widget.user.isStudent) {
      final complaints = await widget.complaintService.getMyComplaints();
      return complaints.map(_ComplaintSummary.fromStudent).toList();
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final timeOfDay = _timeOfDay(DateTime.now().hour);
    final firstName = widget.user.fullName.trim().split(RegExp(r'\s+')).first;
    final greetingName = firstName.isEmpty ? 'there' : firstName;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Good $timeOfDay, $greetingName!',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Here's what's happening in your "
                      '${widget.user.universityCode} campus workspace.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (MediaQuery.sizeOf(context).width >= 640)
                const _WorkspacePill(),
            ],
          ),
          const SizedBox(height: 28),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 1120;
              final mainContent = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _QuickActions(
                    isStudent: widget.user.isStudent,
                    isDepartmentRepresentative:
                        widget.user.isDepartmentRepresentative,
                  ),
                  const SizedBox(height: 28),
                  _Statistics(
                    posts: _posts,
                    projects: _projects,
                    listings: _listings,
                    complaints: _complaints,
                    isDepartmentRepresentative:
                        widget.user.isDepartmentRepresentative,
                  ),
                  const SizedBox(height: 28),
                  _RecentCommunityActivity(
                    posts: _posts,
                    onViewAll: () => context.go('/community'),
                  ),
                  const SizedBox(height: 28),
                  const _UnavailablePanel(
                    title: 'Important Campus Announcements',
                    icon: Icons.campaign_outlined,
                    message: 'Official campus announcements will appear here when available.',
                    label: 'Official notices',
                  ),
                ],
              );
              final sideContent = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _UnavailablePanel(
                    title: 'Upcoming Campus Events',
                    icon: Icons.event_outlined,
                    message: 'There are no campus events to show yet.',
                    label: 'Campus calendar',
                  ),
                  const SizedBox(height: 20),
                  _RecentComplaints(
                    complaints: _complaints,
                    isDepartmentRepresentative:
                        widget.user.isDepartmentRepresentative,
                  ),
                  const SizedBox(height: 20),
                  const _UnavailablePanel(
                    title: 'Trending Community Topics',
                    icon: Icons.local_fire_department_outlined,
                    message: 'Topics will appear here when they are available in the community feed.',
                    label: 'Community insights',
                  ),
                ],
              );

              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 8, child: mainContent),
                    const SizedBox(width: 24),
                    Expanded(flex: 4, child: sideContent),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  mainContent,
                  const SizedBox(height: 24),
                  sideContent,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  String _timeOfDay(int hour) {
    if (hour < 12) return 'morning';
    if (hour < 17) return 'afternoon';
    return 'evening';
  }
}

class _WorkspacePill extends StatelessWidget {
  const _WorkspacePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.circle, size: 9, color: AppColors.teal),
          const SizedBox(width: 8),
          Text(
            'Campus workspace',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.isStudent,
    required this.isDepartmentRepresentative,
  });

  final bool isStudent;
  final bool isDepartmentRepresentative;

  @override
  Widget build(BuildContext context) {
    final actions = isStudent
        ? const [
            _QuickActionData(
              title: 'Create a Post',
              description: 'Share an update or question',
              icon: Icons.edit_square,
              tint: AppColors.indigoContainer,
              foreground: AppColors.indigo,
              route: '/community',
            ),
            _QuickActionData(
              title: 'Submit a Complaint',
              description: 'Report a campus issue',
              icon: Icons.assignment_late_outlined,
              tint: AppColors.warningContainer,
              foreground: Color(0xFF904D00),
              route: '/complaints/submit',
            ),
            _QuickActionData(
              title: 'Sell an Item',
              description: 'List a book or other item',
              icon: Icons.sell_outlined,
              tint: AppColors.successContainer,
              foreground: AppColors.tealInk,
              route: '/marketplace/create',
            ),
            _QuickActionData(
              title: 'Find Project Teammates',
              description: 'Explore projects and teams',
              icon: Icons.group_add_outlined,
              tint: AppColors.successContainer,
              foreground: AppColors.tealInk,
              route: '/projectmates',
            ),
          ]
        : [
            _QuickActionData(
              title: isDepartmentRepresentative
                  ? 'Review Complaints'
                  : 'Community Feed',
              description: isDepartmentRepresentative
                  ? 'Open your department queue'
                  : 'See campus conversations',
              icon: isDepartmentRepresentative
                  ? Icons.fact_check_outlined
                  : Icons.forum_outlined,
              tint: AppColors.indigoContainer,
              foreground: AppColors.indigo,
              route: isDepartmentRepresentative
                  ? '/complaints/department'
                  : '/community',
            ),
            const _QuickActionData(
              title: 'Community Feed',
              description: 'Read campus updates',
              icon: Icons.forum_outlined,
              tint: AppColors.indigoContainer,
              foreground: AppColors.indigo,
              route: '/community',
            ),
            const _QuickActionData(
              title: 'Marketplace',
              description: 'Browse campus listings',
              icon: Icons.storefront_outlined,
              tint: AppColors.successContainer,
              foreground: AppColors.tealInk,
              route: '/marketplace',
            ),
            const _QuickActionData(
              title: 'ProjectMates',
              description: 'Discover campus projects',
              icon: Icons.groups_outlined,
              tint: AppColors.successContainer,
              foreground: AppColors.tealInk,
              route: '/projectmates',
            ),
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick Actions', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1040
                ? 4
                : constraints.maxWidth >= 560
                ? 2
                : 1;
            const spacing = 14.0;
            final width =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final action in actions)
                  SizedBox(
                    width: width,
                    child: _QuickActionCard(action: action),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _QuickActionData {
  const _QuickActionData({
    required this.title,
    required this.description,
    required this.icon,
    required this.tint,
    required this.foreground,
    required this.route,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color tint;
  final Color foreground;
  final String route;
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({required this.action});

  final _QuickActionData action;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      onTap: () => context.go(action.route),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: action.tint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(action.icon, color: action.foreground, size: 21),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  action.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 3),
                Text(
                  action.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Statistics extends StatelessWidget {
  const _Statistics({
    required this.posts,
    required this.projects,
    required this.listings,
    required this.complaints,
    required this.isDepartmentRepresentative,
  });

  final Future<List<CommunityPost>> posts;
  final Future<List<CampusProject>> projects;
  final Future<List<MarketplaceListing>> listings;
  final Future<List<_ComplaintSummary>> complaints;
  final bool isDepartmentRepresentative;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1040
            ? 4
            : constraints.maxWidth >= 560
            ? 2
            : 1;
        const spacing = 14.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(
              width: width,
              child: _MetricCard<List<CommunityPost>>(
                title: 'Community Posts',
                icon: Icons.forum_outlined,
                color: AppColors.indigo,
                future: posts,
                value: (data) => '${data.length}',
                detail: (data) => 'Posts on your campus feed',
              ),
            ),
            SizedBox(
              width: width,
              child: _MetricCard<List<CampusProject>>(
                title: 'Active Projects',
                icon: Icons.rocket_launch_outlined,
                color: AppColors.tealInk,
                future: projects,
                value: (data) =>
                    '${data.where((item) => item.status == 'Open' || item.status == 'InProgress').length}',
                detail: (data) =>
                    '${data.where((item) => item.status == 'Open').length} open · '
                    '${data.where((item) => item.status == 'InProgress').length} in progress',
              ),
            ),
            SizedBox(
              width: width,
              child: _MetricCard<List<MarketplaceListing>>(
                title: 'Marketplace Listings',
                icon: Icons.storefront_outlined,
                color: AppColors.indigo,
                future: listings,
                value: (data) => '${data.length}',
                detail: (data) => 'Available to browse',
              ),
            ),
            SizedBox(
              width: width,
              child: _MetricCard<List<_ComplaintSummary>>(
                title: isDepartmentRepresentative
                    ? 'Department Complaints'
                    : 'My Complaints',
                icon: Icons.fact_check_outlined,
                color: const Color(0xFF904D00),
                future: complaints,
                value: (data) => '${data.length}',
                detail: (data) {
                  final active = data
                      .where(
                        (item) =>
                            item.status != 'Resolved' &&
                            item.status != 'Closed',
                      )
                      .length;
                  return '$active active · ${data.length - active} resolved';
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MetricCard<T> extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.future,
    required this.value,
    required this.detail,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Future<T> future;
  final String Function(T data) value;
  final String Function(T data) detail;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      padding: const EdgeInsets.all(18),
      child: SizedBox(
        height: 116,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(icon, size: 19, color: color),
              ],
            ),
            const Spacer(),
            FutureBuilder<T>(
              future: future,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Unavailable',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                      ),
                      Text(
                        _errorMessage(snapshot.error!),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  );
                }
                if (!snapshot.hasData) {
                  return const LinearProgressIndicator(minHeight: 3);
                }
                final data = snapshot.requireData;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value(data),
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      detail(data),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentCommunityActivity extends StatelessWidget {
  const _RecentCommunityActivity({
    required this.posts,
    required this.onViewAll,
  });

  final Future<List<CommunityPost>> posts;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeading(
          title: 'Recent Community Activity',
          actionLabel: 'View all posts',
          onAction: onViewAll,
        ),
        const SizedBox(height: 14),
        FutureBuilder<List<CommunityPost>>(
          future: posts,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return CcErrorState(message: _errorMessage(snapshot.error!));
            }
            if (!snapshot.hasData) {
              return const _PanelLoading();
            }
            final items = snapshot.requireData.toList()
              ..sort(
                (first, second) => second.createdAt.compareTo(first.createdAt),
              );
            if (items.isEmpty) {
              return CcEmptyState(
                title: 'No community posts yet',
                message: 'When students share updates or questions, they will show up here.',
                icon: Icons.forum_outlined,
                actionLabel: 'Open community',
                onAction: onViewAll,
              );
            }
            return Column(
              children: [
                for (final post in items.take(3)) ...[
                  _CommunityActivityCard(post: post, onTap: onViewAll),
                  if (post != items.take(3).last) const SizedBox(height: 14),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CommunityActivityCard extends StatelessWidget {
  const _CommunityActivityCard({required this.post, required this.onTap});

  final CommunityPost post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      onTap: onTap,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CcAvatar(name: post.authorName, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      _relativeTime(post.createdAt),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const CcStatusChip(label: 'Community', tone: CcStatusTone.info),
            ],
          ),
          if (post.title != null && post.title!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              post.title!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
          const SizedBox(height: 10),
          Text(
            post.content,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Open community feed',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentComplaints extends StatelessWidget {
  const _RecentComplaints({
    required this.complaints,
    required this.isDepartmentRepresentative,
  });

  final Future<List<_ComplaintSummary>> complaints;
  final bool isDepartmentRepresentative;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeading(
            title: isDepartmentRepresentative
                ? 'Department Complaint Updates'
                : 'Recent Complaint Updates',
            actionLabel: isDepartmentRepresentative
                ? 'Open queue'
                : 'Track all',
            onAction: () => context.go(
              isDepartmentRepresentative
                  ? '/complaints/department'
                  : '/complaints',
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<_ComplaintSummary>>(
            future: complaints,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _InlineFailure(message: _errorMessage(snapshot.error!));
              }
              if (!snapshot.hasData) {
                return const _PanelLoading(compact: true);
              }
              final items = snapshot.requireData.toList()
                ..sort(
                  (first, second) =>
                      second.createdAt.compareTo(first.createdAt),
                );
              if (items.isEmpty) {
                return Text(
                  isDepartmentRepresentative
                      ? 'There are no department complaints to show.'
                      : 'You have not submitted any complaints.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                );
              }
              return Column(
                children: [
                  for (final item in items.take(3)) ...[
                    _ComplaintUpdate(
                      complaint: item,
                      isDepartmentRepresentative: isDepartmentRepresentative,
                    ),
                    if (item != items.take(3).last) const Divider(height: 24),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ComplaintUpdate extends StatelessWidget {
  const _ComplaintUpdate({
    required this.complaint,
    required this.isDepartmentRepresentative,
  });

  final _ComplaintSummary complaint;
  final bool isDepartmentRepresentative;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.go(
        isDepartmentRepresentative
            ? '/complaints/department'
            : '/complaints/${complaint.id}',
      ),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '#CMP-${complaint.id}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                CcStatusChip(
                  label: complaint.status,
                  tone: complaintStatusTone(complaint.status),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              complaint.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Updated ${_relativeTime(complaint.createdAt)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComplaintSummary {
  const _ComplaintSummary({
    required this.id,
    required this.title,
    required this.status,
    required this.createdAt,
  });

  final int id;
  final String title;
  final String status;
  final DateTime createdAt;

  factory _ComplaintSummary.fromStudent(Complaint complaint) {
    return _ComplaintSummary(
      id: complaint.id,
      title: complaint.title,
      status: complaint.status,
      createdAt: complaint.createdAt,
    );
  }

  factory _ComplaintSummary.fromDepartment(DepartmentComplaint complaint) {
    return _ComplaintSummary(
      id: complaint.id,
      title: complaint.title,
      status: complaint.status,
      createdAt: complaint.createdAt,
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}

class _UnavailablePanel extends StatelessWidget {
  const _UnavailablePanel({
    required this.title,
    required this.icon,
    required this.message,
    required this.label,
  });

  final String title;
  final IconData icon;
  final String message;
  final String label;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: Theme.of(context).colorScheme.primary),
          ),
        ],
      ),
    );
  }
}

class _PanelLoading extends StatelessWidget {
  const _PanelLoading({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      padding: EdgeInsets.all(compact ? 18 : 28),
      child: const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.2),
        ),
      ),
    );
  }
}

class _InlineFailure extends StatelessWidget {
  const _InlineFailure({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.error_outline,
          size: 18,
          color: Theme.of(context).colorScheme.error,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
    );
  }
}

String _relativeTime(DateTime timestamp) {
  final difference = DateTime.now().difference(timestamp.toLocal());
  if (difference.isNegative || difference.inMinutes < 1) return 'just now';
  if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
  if (difference.inHours < 24) return '${difference.inHours}h ago';
  if (difference.inDays < 7) return '${difference.inDays}d ago';
  return formatComplaintDate(timestamp);
}

String _errorMessage(Object error) {
  if (error is ApiException) return error.message;
  return error.toString();
}
