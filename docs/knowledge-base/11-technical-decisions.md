# 11. Technical Decisions

Recorded from actual source. Each is labeled VERIFIED (confirmed in code), INFERRED (reasoned), or UNKNOWN.

## Architecture decisions

- **ASP.NET Core Web API + Flutter Web split.** Backend (`CampusConnect.API`) owns data, auth, and business logic; frontend (`campus_connect_flutter`) is a thin client calling a shared `ApiClient`. (VERIFIED)
- **Controllers are thin; services own EF queries and business logic.** `Services/` classes are registered scoped in `Program.cs`. (VERIFIED)
- **No EF migrations.** Database schema is managed by hand-written SQL scripts under `Database/Scripts/`; the API does not auto-migrate at startup. (VERIFIED)
- **JWT Bearer authentication with roles.** Symmetric HMAC-SHA256, issuer/audience/lifetime validation, 30s clock skew. Roles: `Student`, `DepartmentRepresentative`, `Administrator`. (VERIFIED from `Program.cs` + `AuthService`.)
- **Pending account model.** New students register as `Pending` and require administrator approval before login. Rejected accounts cannot log in. (VERIFIED)
- **First admin via CLI, not a public route.** `--provision-admin` provisions the administrator from environment variables. (VERIFIED from `AdministratorProvisioner` + `Program.cs`.)
- **University-scoped data.** All reads/writes are scoped by `university_code` JWT claim or `UniversityID`. (VERIFIED from services.)
- **API is the authorization authority.** Flutter router role-gates for UX; `[Authorize]`/`[Authorize(Roles=...)]` enforce server-side. (VERIFIED)
- **No refresh token.** Client clears expired/401 sessions; user re-signs in. (VERIFIED)
- **Images on local disk.** Marketplace images stored under `App_Data/MarketplaceImages/` on the API host. (VERIFIED from `MarketplaceService`.)

## Frontend decisions

- **Shared `ApiClient`** for all feature services; one base URL from `AppConfig.apiBaseUrl` (`API_BASE_URL` build define, default `http://localhost:5000`). (VERIFIED)
- **Bearer token + expiry in `flutter_secure_storage`;** session restored by calling `GET /api/users/me`. (VERIFIED)
- **GoRouter** with redirect guard for authentication and role-based navigation. (VERIFIED)
- **Responsive shell:** desktop >=1024px fixed sidebar; mobile drawer. (VERIFIED)
- **In-memory theme toggle** (not persisted). (VERIFIED)
- **Notifications placeholder** in shell; no backend notification API. (VERIFIED)

## Data modeling decisions

- `User.DepartmentID` nullable; department association via composite FK `(DepartmentID, UniversityID)` optional. (VERIFIED from `CampusConnectDbContext.Custom.cs`)
- `Post.Category` nullable, max 20; added by a separate SQL migration (`001_CommunityPostCategories.sql`), not by EF. (VERIFIED)
- `ContentReports` has a unique constraint on `(PostID, ReportedByUserID)` preventing duplicate reports. (VERIFIED)
- `ProjectApplications` unique on `(ProjectID, ApplicantUserID)`; `ProjectMembers` unique on `(ProjectID, UserID)`. Duplicate handling via SQL error 2601/2627 detection. (VERIFIED)

## Conventions future developers must follow

1. **Inspect before editing.** Treat current backend DTOs, route names, authorization roles, and Flutter service contracts as the source of truth. Do not invent unsupported APIs or response fields.
2. **Feature layout.** Put model parsing and API calls under `lib/features/<feature>/{data,models/}`; reuse the shared `ApiClient`. Put UI under `presentation/`, reuse `Cc*` widgets and theme tokens.
3. **Routes.** Add route/wiring changes only where needed in `main.dart`, `campus_connect_app.dart`, and `app_router.dart`.
4. **Authorization.** Add `[Authorize]`/`[Authorize(Roles=...)]` to new controller actions; mirror role gates in the Flutter router for UX, but rely on the API for enforcement.
5. **Database.** Do not change schema, apply migrations, or introduce EF migrations without explicit approval. Use hand-written SQL scripts under `Database/Scripts/` and apply manually to the target database.
6. **Secrets.** Never commit connection strings, JWT signing keys, passwords, or tokens. Configure via .NET user-secrets or environment variables (`ConnectionStrings:CampusConnectDb`, `Jwt:*`).
7. **No unrelated refactoring.** Keep changes small and focused; do not recreate completed features or overwrite functioning behavior. Preserve existing uncommitted changes.
8. **Tests.** Cover new behavior in the existing Flutter test structure using mocked HTTP; do not claim live integration from mocked tests.
9. **Documentation first.** Consult the relevant `docs/knowledge-base/` document before modifying a feature.

## Discrepancies found between documentation sources and code

- `HANDOVER.md` references HEAD `ef030d5` with many community files uncommitted; actual HEAD is `0761817` and those community files are committed. Only `cc_card.dart` and `community_feed_page.dart` are currently modified. Treat source code as authoritative.
- API launch profile uses ports 5250/7250; Flutter `AppConfig` default and the README's older command use 5000. Use `API_BASE_URL` override.
- `appsettings.json` has `Jwt` settings but no `ConnectionStrings` or `SigningKey`; those must be user-secrets/env.
