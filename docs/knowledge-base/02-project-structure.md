# 02. Project Structure

## Solution (VERIFIED)

`CampusConnect.slnx` contains two projects:

- `CampusConnect.API` (`CampusConnect.API/CampusConnect.API.csproj`)
- The Flutter app is a separate `campus_connect_flutter/` project (not a .NET project; `pubspec.yaml`).

## Backend: `CampusConnect.API/` (VERIFIED)

| Folder | Contents |
|---|---|
| `Controllers/` | `AuthController.cs`, `AdminController.cs`, `CommunityController.cs`, `ComplaintsController.cs`, `ComplaintRepresentativesController.cs`, `MarketplaceController.cs`, `ProjectsController.cs`, `UsersController.cs`, `NotificationsController.cs` (empty), `SkillsController.cs` (empty) |
| `DTOs/Auth/` | `RegisterRequest`, `LoginRequest`, `LoginResponse`, `RegistrationResponse` |
| `DTOs/Admin/` | `PendingRegistrationDto`, `RegistrationDecisionDto` |
| `DTOs/Community/` | `CreatePostRequest`, `CommunityPostResponse`, `CommunityPostCategories`, `CreateCommentRequest`, `CommunityCommentResponse`, `CommunityPostEngagementResponse`, `CreatePostReportRequest` |
| `DTOs/Complaints/` | `SubmitComplaintRequest`, `ComplaintResponseDto`, `ComplaintDetailsDto`, `ComplaintStatusHistoryDto`, `ComplaintStatusUpdateDto`, `UpdateComplaintStatusRequest`, `DepartmentComplaintDto`, `CreateOfficialComplaintResponseRequest`, `OfficialComplaintResponseDto` |
| `DTOs/Marketplace/` | `CreateMarketplaceListingRequest`, `MarketplaceCategoryDto`, `MarketplaceListingDto`, `MarketplaceListingImageDto`, `MarketplaceMyListingDto`, `UpdateMarketplaceListingRequest`, `UpdateMarketplaceListingStatusRequest`, `UploadMarketplaceImageRequest`, `MarketplaceListingStatusDto` |
| `DTOs/Projects/` | `CreateProjectRequest`, `ProjectResponseDto`, `ProjectSkillDto`, `SubmitProjectApplicationRequest`, `ProjectApplicationDto`, `ProjectApplicantDto`, `ProjectApplicationDecisionDto`, `ProjectTeamMemberDto`, `MyProjectTeamDto` |
| `DTOs/Users/` | `UserProfileResponse` |
| `DTOs/Notifications/` | empty (no DTOs) |
| `Data/` | `CampusConnectDbContext.cs`, `CampusConnectDbContext.Custom.cs` |
| `Entities/` | 26 entities: `User`, `Role`, `UserRole`, `University`, `Department`, `StudentProfile`, `Post`, `PostComment`, `PostLike`, `PostAttachment`, `ContentReport`, `Complaint`, `ComplaintHistory`, `ComplaintResponse`, `ComplaintAttachment`, `MarketplaceCategory`, `MarketplaceListing`, `ListingImage`, `Skill`, `StudentSkill`, `Project`, `ProjectRequiredSkill`, `ProjectApplication`, `ProjectMember`, `Notification`, `AuditLog` |
| `Services/` | `AuthService`, `UserService`, `CommunityService`, `ComplaintService`, `MarketplaceService`, `ProjectService`, `AdministratorApprovalService`, `NotificationService` (empty file), `Interfaces/` (empty folder) |
| `Helpers/` | `JwtSettings.cs`, `CurrentUser.cs` (empty), `AdministratorProvisioner.cs` |
| `Middleware/` | folder present (no custom middleware files found) |
| `Database/Scripts/` | `001_CommunityPostCategories.sql`, `001_CommunityPostCategories.rollback.sql` |
| `App_Data/` | runtime image storage for marketplace images (Git-ignored) |
| `Properties/launchSettings.json` | `CampusConnect.API` profile: `https://localhost:7250;http://localhost:5250`, `ASPNETCORE_ENVIRONMENT=Development` |
| `appsettings.json` | Logging + `Jwt` (Issuer, Audience, ExpirationMinutes=60). No `ConnectionStrings`; no `SigningKey`. |
| `Program.cs` | App composition: DI, DB, auth, CORS, Swagger, controllers |

## Frontend: `campus_connect_flutter/` (VERIFIED)

| Folder | Contents |
|---|---|
| `lib/main.dart` | Composition root |
| `lib/app/campus_connect_app.dart` | `CampusConnectApp`, theme, GoRouter |
| `lib/app/app_router.dart` | Route definitions + redirect guard logic |
| `lib/core/config/app_config.dart` | `AppConfig.apiBaseUrl` (`API_BASE_URL`, default `http://localhost:5000`) |
| `lib/core/network/api_client.dart` | `ApiClient`, `ApiException` |
| `lib/core/storage/credential_store.dart` | `CredentialStore`, `SecureCredentialStore`, `StoredCredentials` |
| `lib/core/theme/app_theme.dart` | `AppTheme.light`, `AppTheme.dark` |
| `lib/core/theme/app_colors.dart` | `AppColors` brand/semantic tokens |
| `lib/core/theme/theme_controller.dart` | `ThemeController` (in-memory light/dark) |
| `lib/core/widgets/` | `cc_avatar.dart`, `cc_button.dart`, `cc_card.dart`, `cc_feedback.dart`, `cc_status_chip.dart`, `cc_text_field.dart` |
| `lib/features/auth/{data,models,presentation}/` | login, register, session |
| `lib/features/admin/{data,models,presentation}/` | admin dashboard, pending registrations |
| `lib/features/community/{data,models,presentation}/` | feed, posts, likes, comments, reports |
| `lib/features/complaints/{data,models,presentation}/` | submit, my complaints, department queue, details |
| `lib/features/marketplace/{data,models,presentation}/` | browse, create, my listings, details, images |
| `lib/features/projectmates/{data,models,presentation}/` | browse, create, applications, teams |
| `lib/features/overview/presentation/` | overview dashboard |
| `lib/features/profile/presentation/` | profile page |
| `lib/features/settings/presentation/` | settings page |
| `lib/features/shell/` | `campus_shell.dart`, `navigation_sidebar.dart`, `feature_placeholder_page.dart` |
| `test/` | `widget_test.dart`, `marketplace_service_test.dart`, `projectmates_service_test.dart`, `complaint_representative_service_test.dart` |
| `pubspec.yaml` | Flutter 3.50.2 / Dart `^3.14.2`; deps: material_ui, go_router, flutter_secure_storage, google_fonts, http, file_picker, cupertino_icons |
| `README.md` | run + admin provisioning instructions |

## Cross-repository dependencies (VERIFIED/INFERRED)

- Flutter `ApiClient` base URL must match the running API origin (`API_BASE_URL` build define).
- Development CORS allows only `http://localhost:5001` (Flutter web port).
- Flutter web default port is 5001; API dev profile is 5250 (HTTP) / 7250 (HTTPS).
- Community `Post.Category` column requires the `001_CommunityPostCategories.sql` script to be applied before the API reads/writes categories (the script guards on `dbo.Posts` existence).
- Marketplace images are stored on the API host disk under `App_Data/MarketplaceImages/` (Git-ignored).
