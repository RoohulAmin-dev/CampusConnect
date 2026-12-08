import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../features/admin/data/admin_approval_service.dart';
import '../features/community/data/community_service.dart';
import '../features/complaints/data/complaint_service.dart';
import '../features/marketplace/data/marketplace_service.dart';
import '../features/projectmates/data/projectmates_service.dart';
import '../features/auth/presentation/session_controller.dart';
import 'app_router.dart';

class CampusConnectApp extends StatefulWidget {
  const CampusConnectApp({
    required this.session,
    required this.adminApprovalService,
    required this.communityService,
    required this.complaintService,
    required this.marketplaceService,
    required this.projectMatesService,
    super.key,
  });

  final SessionController session;
  final AdminApprovalService adminApprovalService;
  final CommunityService communityService;
  final ComplaintService complaintService;
  final MarketplaceService marketplaceService;
  final ProjectMatesService projectMatesService;

  @override
  State<CampusConnectApp> createState() => _CampusConnectAppState();
}

class _CampusConnectAppState extends State<CampusConnectApp> {
  late final ThemeController _themeController;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _themeController = ThemeController();
    _router = createAppRouter(
      session: widget.session,
      themeController: _themeController,
      adminApprovalService: widget.adminApprovalService,
      communityService: widget.communityService,
      complaintService: widget.complaintService,
      marketplaceService: widget.marketplaceService,
      projectMatesService: widget.projectMatesService,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _themeController,
      builder: (context, child) => MaterialApp.router(
        title: 'CampusConnect',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _themeController.themeMode,
        routerConfig: _router,
      ),
    );
  }
}
