import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/data/admin_approval_service.dart';
import '../features/admin/presentation/admin_dashboard_page.dart';
import '../features/admin/presentation/assign_representative_page.dart';
import '../features/admin/presentation/pending_registrations_page.dart';
import '../core/theme/theme_controller.dart';
import '../core/widgets/cc_feedback.dart';
import '../features/community/data/community_service.dart';
import '../features/complaints/data/complaint_service.dart';
import '../features/overview/presentation/overview_page.dart';
import '../features/marketplace/data/marketplace_service.dart';
import '../features/marketplace/presentation/create_listing_page.dart';
import '../features/marketplace/presentation/listing_details_page.dart';
import '../features/marketplace/presentation/marketplace_browse_page.dart';
import '../features/marketplace/presentation/my_listings_page.dart';
import '../features/messaging/data/messaging_service.dart';
import '../features/messaging/presentation/conversation_page.dart';
import '../features/messaging/presentation/inbox_page.dart';
import '../features/projectmates/data/projectmates_service.dart';
import '../features/projectmates/presentation/create_project_page.dart';
import '../features/projectmates/presentation/my_teams_page.dart';
import '../features/projectmates/presentation/project_applications_page.dart';
import '../features/projectmates/presentation/project_browse_page.dart';
import '../features/projectmates/presentation/project_details_page.dart';
import '../features/complaints/presentation/complaint_details_page.dart';
import '../features/complaints/presentation/department_complaints_page.dart';
import '../features/complaints/presentation/my_complaints_page.dart';
import '../features/complaints/presentation/submit_complaint_page.dart';
import '../features/community/presentation/community_feed_page.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/session_controller.dart';
import '../features/notifications/data/notification_service.dart';
import '../features/notifications/presentation/notifications_page.dart';
import '../features/profile/data/user_profile_service.dart';
import '../features/profile/presentation/edit_profile_page.dart';
import '../features/profile/presentation/profile_page.dart';
import '../features/profile/presentation/public_profile_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/shell/campus_shell.dart';

GoRouter createAppRouter({
  required SessionController session,
  required ThemeController themeController,
  required AdminApprovalService adminApprovalService,
  required CommunityService communityService,
  required ComplaintService complaintService,
  required MarketplaceService marketplaceService,
  required ProjectMatesService projectMatesService,
}) {
  final userProfileService = UserProfileService(session.apiClient);
  final notificationService = NotificationService(session.apiClient);
  final messagingService = MessagingService(session.apiClient);
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: session,
    redirect: (context, state) {
      final path = state.uri.path;
      final isAuthRoute = path == '/auth/login' || path == '/auth/register';
      if (session.isLoading) {
        return path == '/splash' ? null : '/splash';
      }
      if (path == '/splash') {
        return session.isSignedIn
            ? (session.user?.isAdministrator == true ? '/admin' : '/overview')
            : '/auth/login';
      }
      if (!session.isSignedIn && !isAuthRoute) return '/auth/login';
      if (session.isSignedIn && isAuthRoute) {
        return session.user?.isAdministrator == true ? '/admin' : '/overview';
      }
      if ((path == '/admin' || path.startsWith('/admin/')) &&
          session.user?.isAdministrator != true) {
        return '/overview';
      }
      if (path == '/overview' && session.user?.isAdministrator == true) {
        return '/admin';
      }
      if ((path == '/marketplace/create' ||
              path == '/marketplace/my-listings') &&
          session.user?.isStudent != true) {
        return '/marketplace';
      }
      if ((path == '/projectmates/create' ||
              path == '/projectmates/my-teams' ||
              path == '/projectmates/applications' ||
              path.startsWith('/projectmates/applications/')) &&
          session.user?.isStudent != true) {
        return '/projectmates';
      }
      if (path == '/complaints/department') {
        if (session.user?.isDepartmentRepresentative != true) {
          return session.user?.isStudent == true ? '/complaints' : '/overview';
        }
      } else if (path == '/complaints' || path.startsWith('/complaints/')) {
        if (session.user?.isDepartmentRepresentative == true) {
          return '/complaints/department';
        }
        if (session.user?.isStudent != true) return '/overview';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        redirect: (context, state) => session.isSignedIn
            ? (session.user?.isAdministrator == true ? '/admin' : '/overview')
            : '/auth/login',
      ),
      GoRoute(
        path: '/splash',
        builder: (context, state) => const Scaffold(
          body: CcLoadingIndicator(message: 'Loading your workspace…'),
        ),
      ),
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => LoginScreen(session: session),
      ),
      GoRoute(
        path: '/auth/register',
        builder: (context, state) => RegisterScreen(session: session),
      ),
      ShellRoute(
        builder: (context, state, child) => CampusShell(
          session: session,
          themeController: themeController,
          notificationService: notificationService,
          path: state.uri.path,
          isAdministrator: session.user?.isAdministrator == true,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/admin',
            builder: (context, state) =>
                AdminDashboardPage(approvalService: adminApprovalService),
          ),
          GoRoute(
            path: '/overview',
            builder: (context, state) {
              final user = session.user;
              if (user == null) {
                return const Scaffold(body: CcLoadingIndicator());
              }
              return OverviewPage(
                user: user,
                communityService: communityService,
                complaintService: complaintService,
                marketplaceService: marketplaceService,
                projectMatesService: projectMatesService,
              );
            },
          ),
          GoRoute(
            path: '/community',
            builder: (context, state) {
              final user = session.user;
              if (user == null) {
                return const Scaffold(body: CcLoadingIndicator());
              }
              return CommunityFeedPage(
                communityService: communityService,
                universityCode: user.universityCode,
                canCreatePost: user.isStudent,
                messagingService: messagingService,
                currentUserId: user.userId,
              );
            },
          ),
          GoRoute(
            path: '/complaints',
            builder: (context, state) =>
                MyComplaintsPage(complaintService: complaintService),
          ),
          GoRoute(
            path: '/complaints/submit',
            builder: (context, state) => SubmitComplaintPage(
              complaintService: complaintService,
              sessionController: session,
            ),
          ),
          GoRoute(
            path: '/complaints/department',
            builder: (context, state) =>
                DepartmentComplaintsPage(complaintService: complaintService),
          ),
          GoRoute(
            path: '/complaints/:complaintId',
            builder: (context, state) => ComplaintDetailsPage(
              complaintService: complaintService,
              complaintId:
                  int.tryParse(state.pathParameters['complaintId'] ?? '') ?? 0,
            ),
          ),
          GoRoute(
            path: '/marketplace',
            builder: (context, state) => MarketplaceBrowsePage(
              marketplaceService: marketplaceService,
              canManageListings: session.user?.isStudent == true,
              messagingService: messagingService,
              currentUserId: session.user?.userId,
            ),
          ),
          GoRoute(
            path: '/marketplace/create',
            builder: (context, state) =>
                CreateListingPage(marketplaceService: marketplaceService),
          ),
          GoRoute(
            path: '/marketplace/my-listings',
            builder: (context, state) =>
                MyListingsPage(marketplaceService: marketplaceService),
          ),
          GoRoute(
            path: '/marketplace/listings/:listingId',
            builder: (context, state) => ListingDetailsPage(
              marketplaceService: marketplaceService,
              listingId:
                  int.tryParse(state.pathParameters['listingId'] ?? '') ?? 0,
              messagingService: messagingService,
              currentUserId: session.user?.userId,
            ),
          ),
          GoRoute(
            path: '/projectmates',
            builder: (context, state) => ProjectBrowsePage(
              projectMatesService: projectMatesService,
              canManageProjects: session.user?.isStudent == true,
            ),
          ),
          GoRoute(
            path: '/projectmates/projects/:projectId',
            builder: (context, state) {
              final user = session.user;
              if (user == null) {
                return const Scaffold(body: CcLoadingIndicator());
              }
              return ProjectDetailsPage(
                projectMatesService: projectMatesService,
                projectId:
                    int.tryParse(state.pathParameters['projectId'] ?? '') ?? 0,
                currentUserId: user.userId,
                canApply: user.isStudent,
              );
            },
          ),
          GoRoute(
            path: '/projectmates/create',
            builder: (context, state) =>
                CreateProjectPage(projectMatesService: projectMatesService),
          ),
          GoRoute(
            path: '/projectmates/applications',
            builder: (context, state) => ProjectApplicationsPage(
              projectMatesService: projectMatesService,
              projectId: null,
            ),
          ),
          GoRoute(
            path: '/projectmates/applications/:projectId',
            builder: (context, state) => ProjectApplicationsPage(
              projectMatesService: projectMatesService,
              projectId:
                  int.tryParse(state.pathParameters['projectId'] ?? '') ?? 0,
            ),
          ),
          GoRoute(
            path: '/projectmates/my-teams',
            builder: (context, state) {
              final user = session.user;
              if (user == null) {
                return const Scaffold(body: CcLoadingIndicator());
              }
              return MyTeamsPage(
                projectMatesService: projectMatesService,
                currentUserId: user.userId,
              );
            },
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) {
              final user = session.user;
              if (user == null) {
                return const Scaffold(body: CcLoadingIndicator());
              }
              return ProfilePage(
                session: session,
                userProfileService: userProfileService,
              );
            },
          ),
          GoRoute(
            path: '/profile/edit',
            builder: (context, state) {
              if (session.user == null) {
                return const Scaffold(body: CcLoadingIndicator());
              }
              return EditProfilePage(
                session: session,
                userProfileService: userProfileService,
              );
            },
          ),
          GoRoute(
            path: '/users/:userId',
            builder: (context, state) {
              final userId = int.tryParse(state.pathParameters['userId'] ?? '');
              if (userId == null || session.user == null) {
                return const Scaffold(body: CcLoadingIndicator());
              }
              return PublicProfilePage(
                session: session,
                userProfileService: userProfileService,
                messagingService: messagingService,
                userId: userId,
              );
            },
          ),
          GoRoute(
            path: '/messages',
            builder: (context, state) {
              if (session.user == null) {
                return const Scaffold(body: CcLoadingIndicator());
              }
              return InboxPage(
                messagingService: messagingService,
                session: session,
              );
            },
          ),
          GoRoute(
            path: '/messages/:conversationId',
            builder: (context, state) {
              if (session.user == null) {
                return const Scaffold(body: CcLoadingIndicator());
              }
              return ConversationPage(
                messagingService: messagingService,
                session: session,
                conversationId:
                    int.tryParse(
                      state.pathParameters['conversationId'] ?? '',
                    ) ??
                    0,
              );
            },
          ),
          GoRoute(
            path: '/notifications',
            builder: (context, state) {
              if (session.user == null) {
                return const Scaffold(body: CcLoadingIndicator());
              }
              return NotificationsPage(
                session: session,
                notificationService: notificationService,
              );
            },
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => SettingsPage(
              session: session,
              themeController: themeController,
            ),
          ),
          GoRoute(
            path: '/admin/registrations',
            builder: (context, state) =>
                PendingRegistrationsPage(approvalService: adminApprovalService),
          ),
          GoRoute(
            path: '/admin/representatives',
            builder: (context, state) => DepartmentRepresentativeAssignmentPage(
              approvalService: adminApprovalService,
              sessionController: session,
            ),
          ),
        ],
      ),
    ],
  );
}
