# 01. Architecture

## High-level layout (VERIFIED)

```
CampusConnect.slnx
global.json                         .NET SDK pin: 10.0.403, rollForward latestPatch
CampusConnect.API/                  ASP.NET Core Web API (.NET 10)
  Controllers/                      HTTP routes + authorization attributes
  DTOs/{Auth,Admin,Users,Community,Complaints,Marketplace,Projects,Notifications}/
                                    Request/response contracts
  Data/                             CampusConnectDbContext + custom model configuration
  Entities/                         EF entities (SQL tables)
  Helpers/                          JwtSettings, CurrentUser (empty), AdministratorProvisioner
  Services/                         Business logic + EF queries
  Database/Scripts/                 Community category SQL install + rollback
  Properties/launchSettings.json    Dev launch profile (https 7250 / http 5250)
  appsettings.json                  Logging + Jwt issuer/audience/expiration (NO connection string, NO signing key)
  Program.cs                        DI, auth, CORS, Swagger, exception handling
campus_connect_flutter/             Flutter Web client
  lib/main.dart                     Composition root: storage, ApiClient, services, app
  lib/app/                          CampusConnectApp + GoRouter setup
  lib/core/                         API config, ApiClient, secure storage, theme, Cc* widgets
  lib/features/<feature>/{data,models,presentation}/
                                    Per-feature services, models, UI
  lib/features/shell/               Responsive shell, navigation sidebar, placeholder page
  test/                             Flutter widget + service tests (mocked HTTP)
design_reference/                   campusconnect_design_system.md + HTML stitch references
```

## Backend architecture (VERIFIED)

- `Program.cs` builds the app, registers `CampusConnectDbContext` with `UseSqlServer(connectionString)`, registers all services as scoped, adds JWT Bearer authentication + authorization, adds CORS (`FlutterDevelopment`, origin `http://localhost:5001`, Development only), adds Swagger in Development, maps controllers.
- No EF migrations exist in the repository. The API does **not** auto-create or auto-migrate the database at startup.
- Controllers are thin; business logic and EF queries live in `Services/`.
- Authentication: JWT Bearer, symmetric HMAC-SHA256, `ValidateIssuerSigningKey`, `ValidateIssuer`, `ValidateAudience`, `ValidateLifetime`, clock skew 30s. Role claim type = `ClaimTypes.Role`. Name identifier claim = `ClaimTypes.NameIdentifier`.
- Controllers use `[Authorize]` and `[Authorize(Roles = "...")]`. Role strings: `Student`, `DepartmentRepresentative`, `Administrator`.
- User identity is read from `User.FindFirstValue(ClaimTypes.NameIdentifier)` (user ID) and a custom `university_code` claim.
- Errors are returned as `ProblemDetails` / `application/problem+json` for unhandled exceptions; controllers return status-specific problem bodies.
- JSON is ASP.NET Core web-default camelCase.
- `Helpers/CurrentUser.cs` is an empty file (INFERRED: intended abstraction, not used).
- `Helpers/JwtSettings.cs` binds the `Jwt:` config section.
- `Helpers/AdministratorProvisioner.ProvisionAsync` provisions the first admin via CLI `--provision-admin`, reading env vars `CAMPUSCONNECT_ADMIN_*`. It creates the `Administrator` role if missing, then an active/approved `Administrator` user, within a serializable transaction. Re-running with the same identity is a no-op; identity collision with a non-admin account is refused.

## Frontend architecture (VERIFIED)

- `main.dart` creates `SecureCredentialStore` (FlutterSecureStorage), `ApiClient`, `SessionController`, feature services, then `CampusConnectApp`.
- `SessionController` restores the session by calling `GET /api/users/me`; clears expired/401 sessions. Exposes `isSignedIn`, `user`, `isLoading`, `login`, `register`, `signOut`.
- `ApiClient` (shared): GET/POST/PATCH/PUT/DELETE + multipart, bearer-token attachment from secure storage, 20-second timeout, JSON decoding, 401 -> clear credentials + `onUnauthorized` callback, connection/timeout error messages.
- `AppConfig.apiBaseUrl` reads `API_BASE_URL` build-time define, default `http://localhost:5000`. (VERIFIED discrepancy: API launch profile uses 5250/7250; Flutter defaults to 5000. Use `--dart-define=API_BASE_URL=...`.)
- `CampusConnectApp` configures `MaterialApp.router` with light/dark `AppTheme` and the GoRouter.
- `app_router.dart`: splash -> restore session; administrators to `/admin`, others to `/overview`; role-gated redirects for complaint, marketplace, projectmates routes. API remains the authoritative authorization layer.
- `CampusShell`: responsive (desktop >= 1024px fixed 256px sidebar; mobile drawer), top header with notifications placeholder ("Notifications are not available yet"), profile/settings/theme/sign-out menu.
- Feature services call `ApiClient` and parse responses into model classes under `features/<feature>/models/`.
- Reusable `Cc*` widgets in `lib/core/widgets/` (avatar, button, card, feedback, status chip, text field).
- Theme toggle is in-memory only (not persisted); preference resets after restart (VERIFIED from `ThemeController` and HANDOVER).

## Data layer architecture (VERIFIED)

- `CampusConnectDbContext : DbContext` (partial, SQL Server provider), 26 DbSets covering all entities. `OnModelCreating` configures keys, indexes, max lengths, defaults (`sysutcdatetime()`), delete behaviors (`ClientSetNull`), and unique constraints.
- `CampusConnectDbContext.Custom.cs`: adds `Post.Category` (nvarchar 20, via the separate SQL migration), reconfigures `Complaint.UserNavigation` by `UserID`, makes `User.DepartmentID` nullable and maps the composite department/university foreign key optionally.
- Connection string name: `ConnectionStrings:CampusConnectDb`. Expected database name: `CampusConnectDB` (from the external initial-install script and the checked-in migration script).
- Database name expected by scripts: `CampusConnectDB`.

## Authentication / authorization flow (VERIFIED)

1. `POST /api/auth/register` -> creates `User` with `AccountStatus = Pending`, `IsActive = true`, adds `Student` role, in a transaction. Returns 201 + `RegistrationResponse`.
2. `POST /api/auth/login` -> verifies password hash, requires `AccountStatus == Approved` and `IsActive == true` and a supported role. Issues JWT with claims: `nameid` (UserID), `name` (FullName), `email`, `university_code`, and one `role` claim per role. Expiration = `Jwt:ExpirationMinutes`.
3. Client stores token + expiry in `flutter_secure_storage`. Each authenticated request sends `Authorization: Bearer <token>`.
4. On 401 or expired token, client clears storage and triggers sign-out redirect.
5. No refresh token; re-login after expiry (VERIFIED).

## Important conventions for future developers (VERIFIED/INFERRED)

- Backend contracts (DTOs, route names, authorization roles) are the source of truth; the Flutter client mirrors them.
- Feature code goes under `lib/features/<feature>/{data,models,presentation/}`; networking goes through the shared `ApiClient`.
- Do not add new API endpoints without a corresponding DTO, controller action, service method, and client service method.
- Role checks happen both in the Flutter router (UX redirection) and in the ASP.NET Core `[Authorize]` attributes (enforcement). API is authoritative.
- Database changes must not be made via EF migrations (none exist); use hand-written SQL scripts under `Database/Scripts/` and apply them manually to the target database.
- Never commit secrets: configure `ConnectionStrings:CampusConnectDb`, `Jwt:SigningKey`, etc. via .NET user-secrets or environment variables.

## Unknowns

- Whether a live SQL Server database is currently provisioned and migrated (UNKNOWN; initial-install script is external to the repo).
- Production deployment topology, production CORS policy, and production secret storage (UNKNOWN; not configured in `Program.cs`).
