import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/cc_authenticated_avatar.dart';
import '../../core/widgets/cc_feedback.dart';
import '../auth/presentation/session_controller.dart';
import '../notifications/data/notification_service.dart';
import 'navigation_sidebar.dart';

class CampusShell extends StatefulWidget {
  const CampusShell({
    required this.session,
    required this.themeController,
    required this.notificationService,
    required this.path,
    required this.isAdministrator,
    required this.child,
    super.key,
  });

  final SessionController session;
  final ThemeController themeController;
  final NotificationService notificationService;
  final String path;
  final bool isAdministrator;
  final Widget child;

  @override
  State<CampusShell> createState() => _CampusShellState();
}

class _CampusShellState extends State<CampusShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
  }

  @override
  void didUpdateWidget(covariant CampusShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path ||
        oldWidget.session.notificationVersion !=
            widget.session.notificationVersion) {
      _loadUnreadCount();
    }
  }

  Future<void> _loadUnreadCount() async {
    try {
      final count = await widget.notificationService.getUnreadCount();
      if (mounted) setState(() => _unreadCount = count);
    } on ApiException {
      //
    } on FormatException {
      //
    }
  }

  String get _pageTitle {
    return switch (widget.path) {
      '/admin' => 'Administrator Console',
      '/overview' => 'Overview',
      '/community' => 'Community',
      '/complaints' => 'Complaints',
      '/complaints/submit' => 'Submit Complaint',
      '/complaints/department' => 'Department Complaints',
      _ when widget.path.startsWith('/complaints/') => 'Complaint Details',
      '/marketplace' => 'Marketplace',
      '/marketplace/create' => 'Create Listing',
      '/marketplace/my-listings' => 'My Listings',
      _ when widget.path.startsWith('/marketplace/listings/') =>
        'Listing Details',
      '/projectmates' => 'ProjectMates',
      '/projectmates/create' => 'Create Project',
      '/projectmates/my-teams' => 'My Teams',
      '/projectmates/applications' => 'Project Applications',
      _ when widget.path.startsWith('/projectmates/applications/') =>
        'Project Applications',
      _ when widget.path.startsWith('/projectmates/projects/') =>
        'Project Details',
      '/profile' => 'My Profile',
      '/profile/edit' => 'Edit Profile',
      '/messages' => 'Messages',
      _ when widget.path.startsWith('/messages/') => 'Messages',
      '/notifications' => 'Notifications',
      _ when widget.path.startsWith('/users/') => 'Student Profile',
      '/settings' => 'Settings',
      '/admin/registrations' => 'Pending Registrations',
      '/admin/representatives' => 'Manage Representatives',
      _ => 'CampusConnect',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final user = widget.session.user;
    if (user == null) {
      return const Scaffold(body: CcLoadingIndicator());
    }

    return Scaffold(
      key: _scaffoldKey,
      drawer: isDesktop
          ? null
          : Drawer(
              width: 280,
              backgroundColor: AppColors.midnightBlue,
              child: NavigationSidebar(
                path: widget.path,
                isDepartmentRepresentative: user.isDepartmentRepresentative,
                isAdministrator: widget.isAdministrator,
                userName: user.fullName,
                userEmail: user.email,
                profileImageUrl: user.profileImageUrl,
                apiClient: widget.session.apiClient,
                profileImageVersion: widget.session.profileImageVersion,
                onNavigate: _navigate,
              ),
            ),
      body: Row(
        children: [
          if (isDesktop)
            SizedBox(
              width: 256,
              child: NavigationSidebar(
                path: widget.path,
                isDepartmentRepresentative: user.isDepartmentRepresentative,
                isAdministrator: widget.isAdministrator,
                userName: user.fullName,
                userEmail: user.email,
                profileImageUrl: user.profileImageUrl,
                apiClient: widget.session.apiClient,
                profileImageVersion: widget.session.profileImageVersion,
                onNavigate: _navigate,
              ),
            ),
          Expanded(
            child: Column(
              children: [
                _WorkspaceHeader(
                  title: _pageTitle,
                  userName: user.fullName,
                  userEmail: user.email,
                  profileImageUrl: user.profileImageUrl,
                  apiClient: widget.session.apiClient,
                  profileImageVersion: widget.session.profileImageVersion,
                  isMobile: !isDesktop,
                  isDark: widget.themeController.isDark,
                  unreadCount: _unreadCount,
                  onNotificationsPressed: () => _navigate('/notifications'),
                  onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  onNavigate: _navigate,
                  onToggleTheme: widget.themeController.toggle,
                  onSignOut: _confirmSignOut,
                ),
                Expanded(
                  child: ColoredBox(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(isDesktop ? 32 : 20),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1440),
                          child: widget.child,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _navigate(String path) {
    context.go(path);
    _scaffoldKey.currentState?.closeDrawer();
  }

  Future<void> _confirmSignOut() async {
    final shouldSignOut = await showCcConfirmationDialog(
      context,
      title: 'Sign out?',
      message: 'You can sign back in with your university account at any time.',
      confirmLabel: 'Sign out',
      isDestructive: true,
    );
    if (!shouldSignOut || !mounted) return;
    await widget.session.signOut();
    if (mounted) context.go('/auth/login');
  }
}

class _WorkspaceHeader extends StatelessWidget {
  const _WorkspaceHeader({
    required this.title,
    required this.userName,
    required this.userEmail,
    required this.profileImageUrl,
    required this.apiClient,
    required this.profileImageVersion,
    required this.isMobile,
    required this.isDark,
    required this.unreadCount,
    required this.onNotificationsPressed,
    required this.onMenuPressed,
    required this.onNavigate,
    required this.onToggleTheme,
    required this.onSignOut,
  });

  final String title;
  final String userName;
  final String userEmail;
  final String? profileImageUrl;
  final ApiClient apiClient;
  final int profileImageVersion;
  final bool isMobile;
  final bool isDark;
  final int unreadCount;
  final VoidCallback onNotificationsPressed;
  final VoidCallback onMenuPressed;
  final ValueChanged<String> onNavigate;
  final VoidCallback onToggleTheme;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 32),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          if (isMobile) ...[
            IconButton(
              key: const Key('navigation-menu-button'),
              tooltip: 'Open navigation menu',
              onPressed: onMenuPressed,
              icon: const Icon(Icons.menu),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: onNotificationsPressed,
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
              child: const Icon(Icons.notifications_none_outlined),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            tooltip: 'Profile menu',
            onSelected: (value) {
              switch (value) {
                case 'profile':
                  onNavigate('/profile');
                case 'settings':
                  onNavigate('/settings');
                case 'theme':
                  onToggleTheme();
                case 'signout':
                  onSignOut();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      userEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'profile',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.person_outline),
                  title: Text('My Profile'),
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.settings_outlined),
                  title: Text('Settings'),
                ),
              ),
              PopupMenuItem(
                value: 'theme',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                  title: Text(isDark ? 'Light mode' : 'Dark mode'),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'signout',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.logout),
                  title: Text('Sign out'),
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CcAuthenticatedAvatar(
                    name: userName,
                    imageUrl: profileImageUrl,
                    apiClient: apiClient,
                    refreshToken: profileImageVersion,
                    size: 38,
                  ),
                  if (!isMobile) ...[
                    const SizedBox(width: 10),
                    Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.keyboard_arrow_down, size: 20),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
