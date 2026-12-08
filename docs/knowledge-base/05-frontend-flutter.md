# 05. Frontend (Flutter)

## Stack (VERIFIED from `pubspec.yaml`)

- Flutter Web, Flutter 3.50.2, Dart SDK `^3.14.2`.
- Packages: `material_ui ^1.1.0`, `go_router ^18.1.5`, `flutter_secure_storage ^11.2.0`, `google_fonts ^9.0.0`, `http ^1.6.0`, `file_picker ^13.5.0`, `cupertino_icons ^1.0.8`.
- Dev: `flutter_test`, `flutter_lints ^6.0.0`.

## Entry and composition (VERIFIED)

`lib/main.dart` creates, in order: `SecureCredentialStore` (FlutterSecureStorage), `ApiClient` (base URL from `AppConfig.apiBaseUrl`), `SessionController` (with `AuthService`), then `CampusConnectApp` with all feature services injected: `AdminApprovalService`, `CommunityService`, `ComplaintService`, `MarketplaceService`, `ProjectMatesService`. Calls `session.restore()` before `runApp`.

## Configuration (VERIFIED)

`lib/core/config/app_config.dart`:
- `AppConfig.apiBaseUrl` = `String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:5000')`.

Discrepancy (VERIFIED): API `launchSettings.json` binds `https://localhost:7250` / `http://localhost:5250`, but Flutter's default API base URL is `http://localhost:5000`. Run Flutter with `--dart-define=API_BASE_URL=https://localhost:7250` (or the actual API origin) to avoid mismatch. Development CORS allows only `http://localhost:5001`.

## Networking (VERIFIED)

`lib/core/network/api_client.dart` (`ApiClient`):
- Methods: `get`, `getList`, `getBytes`, `post`, `patch`, `put`, `delete`, `postMultipart`.
- Attaches `Authorization: Bearer <token>` when `authenticated: true`.
- Reads credentials from `CredentialStore`; clears and signals `onUnauthorized` if token missing/expired or on 401.
- 20-second request timeout. Connection failure and timeout produce `ApiException`.
- Decodes JSON object or list; non-2xx throws `ApiException` with message from body (`detail`/`message`/`title`) or status-based fallback.
- `postMultipart` sends field `File` with bytes + filename (used for marketplace image upload).

## Credential storage (VERIFIED)

`lib/core/storage/credential_store.dart`:
- `SecureCredentialStore` wraps `flutter_secure_storage`. Keys: `campus_connect_access_token`, `campus_connect_access_token_expiry`.
- Session restoration calls `GET /api/users/me`; expired or 401 sessions are cleared. No refresh token; re-login required after expiry.

## Theme (VERIFIED)

`lib/core/theme/app_theme.dart` / `app_colors.dart`:
- Palette: midnight blue `#101827`, electric indigo `#536DFE`, indigo `#314DDF`, teal `#18B6A4`, cloud `#F4F6FA`.
- Typography: Instrument Sans (body/labels) and Mulish (display/headings).
- `ThemeController` toggles light/dark `ThemeMode`; preference is **not persisted** (resets on restart).

## Routes (VERIFIED from `lib/app/app_router.dart`)

| Route | Page / notes |
|---|---|
| `/` | redirect: signed in -> admin if administrator else `/overview`; else `/auth/login` |
| `/splash` | session restore loader |
| `/auth/login` | `LoginScreen` |
| `/auth/register` | `RegisterScreen` |
| `/overview` | `OverviewPage` (role-appropriate data) |
| `/community` | `CommunityFeedPage` (feed, categories, posts, likes, comments, reports) |
| `/complaints` | `MyComplaintsPage` (student) |
| `/complaints/submit` | `SubmitComplaintPage` (student) |
| `/complaints/department` | `DepartmentComplaintsPage` (representative) |
| `/complaints/:complaintId` | `ComplaintDetailsPage` |
| `/marketplace` | `MarketplaceBrowsePage` |
| `/marketplace/create` | `CreateListingPage` (student) |
| `/marketplace/my-listings` | `MyListingsPage` (student) |
| `/marketplace/listings/:listingId` | `ListingDetailsPage` |
| `/projectmates` | `ProjectBrowsePage` |
| `/projectmates/projects/:projectId` | `ProjectDetailsPage` |
| `/projectmates/create` | `CreateProjectPage` (student) |
| `/projectmates/applications` | `ProjectApplicationsPage` (my applications, student) |
| `/projectmates/applications/:projectId` | `ProjectApplicationsPage` (creator view) |
| `/projectmates/my-teams` | `MyTeamsPage` (student) |
| `/profile` | `ProfilePage` (read-only) |
| `/settings` | `SettingsPage` (theme toggle, sign-out) |
| `/admin` | `AdminDashboardPage` (administrator) |
| `/admin/registrations` | `PendingRegistrationsPage` (administrator) |

Router redirects (VERIFIED):
- Unauthenticated -> `/auth/login` (except auth routes).
- Administrator on `/overview` -> `/admin`; non-administrator on `/admin*` -> `/overview`.
- Non-student on `/marketplace/create` or `/marketplace/my-listings` -> `/marketplace`.
- Non-student on projectmates create/my-teams/applications -> `/projectmates`.
- `/complaints/department` requires `DepartmentRepresentative`; representatives are redirected from student complaint routes to `/complaints/department`.

## Shell (VERIFIED)

`lib/features/shell/campus_shell.dart`: desktop (>=1024px) fixed 256px midnight-blue sidebar + fluid workspace; mobile drawer. Top header (72px) with page title, user avatar/email, notifications placeholder ("Notifications are not available yet"), theme toggle, sign-out. `navigation_sidebar.dart` builds role-appropriate destinations (administrator sees Admin Dashboard + Pending Registrations; others see Overview, Community, Complaints, Marketplace, ProjectMates, Profile, Settings). `feature_placeholder_page.dart` is a generic placeholder for unimplemented areas.

## Per-feature services (VERIFIED)

Each `features/<feature>/data/*_service.dart` wraps `ApiClient`:

- `auth_service.dart`: `login`, `register`, `getCurrentUser` (`/api/auth/login`, `/api/auth/register`, `/api/users/me`).
- `admin_approval_service.dart`: `getPendingRegistrations`, `approve`, `reject` (`/api/admin/registrations/pending`, `/approve`, `/reject`).
- `community_service.dart`: `getPosts`, `createPost`, `setLiked`, `getComments`, `createComment`, `reportPost`.
- `complaint_service.dart`: `getDepartmentComplaints`, `updateComplaintStatus`, `addOfficialResponse`, `getMyComplaints`, `getComplaintDetails`, `submitComplaint`.
- `marketplace_service.dart`: `getCategories`, `getListings`, `getListing`, `getListingImages`, `getImageBytes`, `getMyListings`, `createListing`, `uploadListingImage`.
- `projectmates_service.dart`: `getSkills`, `getProjects`, `getProject`, `createProject`, `getProjectMembers`, `submitApplication`, `getMyApplications`, `getProjectApplications`, `acceptApplication`, `rejectApplication`, `getMyTeams`.

Models live under `features/<feature>/models/` and parse JSON via `fromJson` factories.

## Testing (VERIFIED)

`test/`: `widget_test.dart` (auth, navigation, overview, profile/settings, community engagement, complaints, role visibility, admin approval), `marketplace_service_test.dart`, `projectmates_service_test.dart`, `complaint_representative_service_test.dart`. Tests use mocked/fake HTTP/widget dependencies; they do not prove a live SQL schema or API workflow. No separate backend test project found. Last reported: `flutter analyze` clean, all 30 `flutter test` passed, `flutter build web` passed (not re-run for this documentation).

## Unknowns

- Whether Flutter secure storage works on the target web deployment without configuration (UNKNOWN).
- Production API origin and CORS for the production build (UNKNOWN; `Program.cs` configures no production CORS).
