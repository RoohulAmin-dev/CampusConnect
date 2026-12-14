import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/cc_authenticated_avatar.dart';

class NavigationSidebar extends StatelessWidget {
  const NavigationSidebar({
    required this.path,
    required this.isDepartmentRepresentative,
    required this.isAdministrator,
    required this.userName,
    required this.userEmail,
    required this.onNavigate,
    this.profileImageUrl,
    this.apiClient,
    this.profileImageVersion = 0,
    super.key,
  });

  final String path;
  final bool isDepartmentRepresentative;
  final bool isAdministrator;
  final String userName;
  final String userEmail;
  final String? profileImageUrl;
  final ApiClient? apiClient;
  final int profileImageVersion;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final complaintsPath = isDepartmentRepresentative
        ? '/complaints/department'
        : '/complaints';
    final destinations = isAdministrator
        ? const <_Destination>[
            _Destination(
              'Admin Dashboard',
              Icons.admin_panel_settings_outlined,
              '/admin',
            ),
            _Destination(
              'Pending Registrations',
              Icons.how_to_reg_outlined,
              '/admin/registrations',
            ),
            _Destination(
              'Manage Representatives',
              Icons.assignment_ind_outlined,
              '/admin/representatives',
            ),
            _Destination('Messages', Icons.chat_bubble_outline, '/messages'),
            _Destination('My Profile', Icons.person_outline, '/profile'),
            _Destination('Settings', Icons.settings_outlined, '/settings'),
          ]
        : <_Destination>[
            const _Destination(
              'Overview',
              Icons.space_dashboard_outlined,
              '/overview',
            ),
            const _Destination('Community', Icons.forum_outlined, '/community'),
            _Destination(
              'Complaints',
              Icons.support_agent_outlined,
              complaintsPath,
            ),
            const _Destination(
              'Marketplace',
              Icons.storefront_outlined,
              '/marketplace',
            ),
            const _Destination(
              'ProjectMates',
              Icons.groups_outlined,
              '/projectmates',
            ),
            const _Destination(
              'Messages',
              Icons.chat_bubble_outline,
              '/messages',
            ),
            const _Destination('My Profile', Icons.person_outline, '/profile'),
            const _Destination(
              'Settings',
              Icons.settings_outlined,
              '/settings',
            ),
          ];

    return ColoredBox(
      color: AppColors.midnightBlue,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 23, 16, 24),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.electricIndigo,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.hub_outlined,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Flexible(
                    child: Text(
                      'CampusConnect',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFFF4F6FA),
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 10),
              child: Text(
                'WORKSPACE',
                style: TextStyle(
                  color: AppColors.sidebarMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final destination in destinations)
                    _NavigationItem(
                      destination: destination,
                      selected: _isSelected(destination.path),
                      onTap: () => onNavigate(destination.path),
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.sidebarDivider),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CcAuthenticatedAvatar(
                    name: userName,
                    imageUrl: profileImageUrl,
                    apiClient: apiClient,
                    refreshToken: profileImageVersion,
                    size: 38,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFF4F6FA),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          userEmail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.sidebarMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isSelected(String destinationPath) {
    if (destinationPath == '/complaints') {
      return path == '/complaints' || path == '/complaints/department';
    }
    if (destinationPath == '/marketplace') {
      return path == '/marketplace' || path.startsWith('/marketplace/');
    }
    if (destinationPath == '/projectmates') {
      return path == '/projectmates' || path.startsWith('/projectmates/');
    }
    return path == destinationPath;
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: selected ? AppColors.sidebarDivider : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: selected
                ? const BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: AppColors.electricIndigo,
                        width: 3,
                      ),
                    ),
                  )
                : null,
            child: Row(
              children: [
                Icon(
                  destination.icon,
                  size: 20,
                  color: selected ? Colors.white : AppColors.sidebarMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? Colors.white : AppColors.sidebarMuted,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Destination {
  const _Destination(this.label, this.icon, this.path);

  final String label;
  final IconData icon;
  final String path;
}
