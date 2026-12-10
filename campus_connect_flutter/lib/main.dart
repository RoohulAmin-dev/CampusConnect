import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app/campus_connect_app.dart';
import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/storage/credential_store.dart';
import 'features/admin/data/admin_approval_service.dart';
import 'features/auth/data/auth_service.dart';
import 'features/community/data/community_service.dart';
import 'features/complaints/data/complaint_service.dart';
import 'features/marketplace/data/marketplace_service.dart';
import 'features/projectmates/data/projectmates_service.dart';
import 'features/auth/presentation/session_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  GoogleFonts.config.allowRuntimeFetching = false;

  final credentialStore = SecureCredentialStore(const FlutterSecureStorage());
  final apiClient = ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    credentialStore: credentialStore,
  );
  final session = SessionController(
    authService: AuthService(
      apiClient: apiClient,
      credentialStore: credentialStore,
    ),
    apiClient: apiClient,
    credentialStore: credentialStore,
  );
  await session.restore();

  runApp(
    CampusConnectApp(
      session: session,
      adminApprovalService: AdminApprovalService(apiClient: apiClient),
      communityService: CommunityService(apiClient: apiClient),
      complaintService: ComplaintService(apiClient: apiClient),
      marketplaceService: MarketplaceService(apiClient: apiClient),
      projectMatesService: ProjectMatesService(apiClient: apiClient),
    ),
  );
}
