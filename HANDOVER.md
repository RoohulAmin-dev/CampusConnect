# CampusConnect Technical Handover

Prepared for continuation by Kilo Code. This document describes the inspected
working tree, including its existing uncommitted community-feature changes.
Those changes are intentional work in progress and must not be discarded.

## 1. Project Overview

CampusConnect is a university community and campus-workflow application. The
current client supports student and staff workflows for a campus feed,
complaints, marketplace listings, and student project teams. Administrator
functionality currently focuses on approving student registrations.

### Technology stack

| Area | Technology |
| --- | --- |
| Backend | ASP.NET Core Web API, .NET target `net10.0`; repository SDK pin `10.0.403` |
| Data access | Entity Framework Core SQL Server provider `10.0.15` |
| Authentication | JWT Bearer (`Microsoft.AspNetCore.Authentication.JwtBearer` `10.0.15`) |
| API documentation | Swashbuckle `10.3.1`; Swagger is enabled in Development |
| Frontend | Flutter Web, Flutter `3.50.2`, Dart `3.14.2` |
| Frontend package constraints | `material_ui ^1.1.0`, `go_router ^18.1.5`, `flutter_secure_storage ^11.2.0`, `google_fonts ^9.0.0`, `http ^1.6.0`, `file_picker ^13.5.0`, `cupertino_icons ^1.0.8` |
| Database | Microsoft SQL Server; the supplied initial-install script specifies SQL Server 2016 or later |

Installed SDK versions above are the versions reported during project work;
the Flutter manifest requires Dart `^3.14.2`, while `global.json` pins .NET
SDK `10.0.403` with `latestPatch` roll-forward.

### Architecture

- `CampusConnect.API` is an ASP.NET Core API with controllers, request/response
  DTOs, services, EF entities/context, JWT authorization, and SQL Server.
- `campus_connect_flutter` is a Flutter Web client. Feature pages call
  feature-specific services, which use one shared API client.
- SQL Server holds the application data. The original database install script
  was supplied outside this repository; it is not checked in. There are no EF
  migration files in the repository. The working tree includes a hand-written
  community category SQL migration described in sections 5 and 8.

## 2. Project Structure

```text
CampusConnect.slnx
global.json
CampusConnect.API/
  Controllers/             HTTP routes and authorization attributes
  DTOs/                    Request and response contracts, grouped by feature
  Data/                    CampusConnectDbContext and custom model configuration
  Entities/                EF entities corresponding to SQL tables
  Helpers/                 Current-user, JWT settings, administrator provisioner
  Services/                Business logic and EF queries
  Database/Scripts/        Community category install and rollback SQL
  Properties/              Development launch profile
campus_connect_flutter/
  lib/main.dart            App composition root
  lib/app/                 Material app and GoRouter setup
  lib/core/                API config/client, secure storage, theme, shared widgets
  lib/features/            Feature-specific data, models, and presentation
  test/                    Flutter widget and service tests
design_reference/
  campusconnect_design_system.md
  <feature>/code.html      Stitch visual references
```

More specifically:

- Backend controllers are in `CampusConnect.API/Controllers/`; feature
  contracts are in `CampusConnect.API/DTOs/{Auth,Admin,Users,Community,
  Complaints,Marketplace,Projects}/`.
- Backend entities and EF context are in `Entities/` and `Data/`.
- Frontend routes live in `campus_connect_flutter/lib/app/app_router.dart`.
  The shared responsive shell and navigation are in
  `lib/features/shell/`.
- Frontend networking/configuration, credential storage, theme tokens, and
  reusable widgets are in `lib/core/`.
- Feature pages, models, and API services are grouped under
  `lib/features/<feature>/{presentation,models,data}/`.
- The root contains no README. Current Flutter run instructions and
  administrator provisioning instructions are in
  `campus_connect_flutter/README.md`.

## 3. Completed Features

“Implemented” means the current source contains the UI/API integration. It
does not imply that a live SQL Server has been migrated or that a live
end-to-end workflow was verified.

| Feature | Status | Implementation and boundaries |
| --- | --- | --- |
| Authentication and registration | **Implemented** | Login, student registration, JWT session restore/sign-out, and pending-account messaging. New student accounts are pending administrator approval. No token refresh endpoint is present. |
| Community Feed | **Implemented in the current working tree; live schema unverified** | Feed, categories, student post creation, likes, comments, and reporting are present in uncommitted API and Flutter changes. Category filtering needs the included SQL migration to be applied to the target database. Reports have no review/moderation workflow. |
| Student Complaints | **Implemented** | Students submit complaints, view their list and details, and see status history and official responses. Complaint file attachments are not exposed through the current API. |
| Department Representative Complaints | **Implemented** | Representatives see their department queue, update status with optional remarks, and add official responses. Access depends on a valid representative department association. |
| Marketplace | **Core workflows implemented** | Browse/search/filter available listings, view listing and images, create listings, upload images, edit own listings, update status, and view own listings. No purchase, payment, or in-app buyer/seller messaging workflow is implemented. |
| ProjectMates | **Core workflows implemented** | Browse/search/filter by required skill, view details/members, create projects, apply, view own applications/teams, and accept/reject applications as project creator. Application withdrawal and project status management are not exposed. |
| Administrator approval | **Implemented, limited scope** | Administrator dashboard and pending student-registration queue with approve/reject. First administrator is provisioned by a local CLI command, not a public route. Broader administration, report moderation, and content management are not implemented. |
| Profile and Settings | **Frontend implemented; read-only** | Profile displays current session account details. Settings displays account details, provides light/dark theme selection, and sign-out. There is no profile-edit or account-settings API; theme selection is in-memory and resets after app restart. |
| Overview | **Partially implemented** | Uses existing services for posts, projects, listings, and role-appropriate complaints, and shows quick actions and activity. Campus events, official announcement management, and trending-topic data are informational placeholders without supporting endpoints. |
| Notifications | **Not implemented as a working feature** | A SQL table and an unregistered service class exist, but the controller is empty and no notification API is registered. The shell explicitly says notifications are unavailable. |

## 4. Backend API Documentation

All paths below are relative to the API origin. Protected endpoints require
`Authorization: Bearer <JWT>`. JSON property names are emitted in the ASP.NET
Core web-default camelCase format. Roles are exact strings:
`Student`, `DepartmentRepresentative`, and `Administrator`.

### Authentication and account

| Method and path | Access | Request and response |
| --- | --- | --- |
| `POST /api/auth/register` | Anonymous | JSON: `universityCode`, `registrationNo`, `fullName`, `email`, `password`. Creates a `Student` account with `Pending` status. A successful response includes user ID, university code, registration number, email, account status, and a pending-approval message. Duplicate registration and unavailable university/role are errors. |
| `POST /api/auth/login` | Anonymous | JSON: `universityCode`, `email`, `password`. Success returns `accessToken`, `tokenType` (`Bearer`), `expiresAtUtc`, and `user`. Pending/rejected accounts and invalid credentials return 401; only active, approved accounts with a supported role can log in. |
| `GET /api/users/me` | Any authenticated user | Returns `userID`, `fullName`, `email`, `registrationNo`, `universityCode`, nullable `departmentID`, and `roles`. |

Registration is limited to an active university and an existing `Student`
role. Email and registration number are checked for duplicates within that
university. Approval/rejection behavior is documented below.

### Administrator registration approval

All three endpoints require the `Administrator` role.

| Method and path | Request and response |
| --- | --- |
| `GET /api/admin/registrations/pending` | No body. Returns pending student registrations with user ID, name, email, registration number, university code, nullable department name, and creation time. |
| `PATCH /api/admin/registrations/{id}/approve` | No body. Approves only a currently pending student. Response contains user ID, `accountStatus`, `isActive`, and update time. |
| `PATCH /api/admin/registrations/{id}/reject` | No body. Rejects only a currently pending student and deactivates the account. Response has the same decision fields. |

Decision and audit-log writes are transactional. A missing user returns not
found; a decision on a non-pending registration conflicts. Approval sets
`Approved`/active; rejection sets `Rejected`/inactive.

### Community

All routes require authentication unless otherwise noted; write routes require
the `Student` role.

| Method and path | Request and response |
| --- | --- |
| `GET /api/community/posts?category=...` | Optional category: `Announcements`, `StudyGroups`, or `CampusLife`. Returns post ID, nullable title/category, content, author name, creation time, like/comment counts, and whether the current user liked it. |
| `POST /api/community/posts` | Student. JSON: `content` (max 3000) and optional `category` (defaults to `CampusLife`). Returns the created post. |
| `PUT /api/community/posts/{postId}/likes` | Student; no body. Sets the current user's like and returns engagement counts/current-like state. |
| `DELETE /api/community/posts/{postId}/likes` | Student; no body. Removes the current user's like and returns engagement counts/current-like state. |
| `GET /api/community/posts/{postId}/comments?skip=0&take=50` | Any authenticated user. `take` must be 1–100. Returns comment ID, author, comment text, and timestamps. |
| `POST /api/community/posts/{postId}/comments` | Student. JSON: `commentText` (max 1000). Returns the created comment. |
| `POST /api/community/posts/{postId}/reports` | Student. JSON: `reason` (max 500). A user can report a post once; duplicate reports conflict. There is no report-review API. |

Reads and interactions are scoped to the user's university and exclude deleted
or hidden posts. The category migration adds a nullable column, so legacy posts
without a category remain visible in the unfiltered feed but cannot match a
specific category filter until categorized.

### Complaints

Students use the student routes; representative routes require
`DepartmentRepresentative`.

| Method and path | Access, request, and response |
| --- | --- |
| `POST /api/complaints` | Student. JSON: `departmentID`, `title`, `description`, `category`. Categories: `Other`, `Administration`, `Hostel`, `Library`, `Classroom`, `Water`, `Electricity`, `IT`. Department must be active and in the student's university. New complaint is `Submitted` with `Normal` priority. Returns complaint ID, department ID/name, title, description, category, priority, status, and creation time. |
| `GET /api/complaints/my` | Student. Returns the current student's complaint summaries. |
| `GET /api/complaints/{id}` | Student owner. Returns complaint details, department, status/priority, creation/update timestamps, status history, and official responses. |
| `GET /api/complaints/department` | Department representative. Returns complaints in the representative's department with complaint ID, student name, title, description, category, priority, status, and creation time. |
| `PATCH /api/complaints/{id}/status` | Department representative for the complaint's department. JSON: `status`, optional `remarks`. |
| `POST /api/complaints/{id}/responses` | Department representative for the complaint's department. JSON: `responseText`; creates an official response. |

Supported statuses are `Submitted`, `UnderReview`, `Assigned`, `InProgress`,
`Resolved`, and `Closed`. Unchanged status is rejected; transitions are not
otherwise constrained. The first transition to `Assigned` assigns the current
representative if no assignee exists. Status history is recorded. Complaint
attachments exist in the database but are not supported by these routes.

### Marketplace

All marketplace routes require authentication. Creation/edit/status/image
upload and `my-listings` require `Student`; owner-only checks apply to
modifications.

| Method and path | Request and response |
| --- | --- |
| `GET /api/marketplace/categories` | Returns active category IDs and names. |
| `GET /api/marketplace/listings?categoryId=...&search=...` | Optional category/search filters. Returns listing ID, category ID/name, title, nullable description, price, condition, seller name, and timestamps. Only same-university, available, non-deleted listings in active categories are returned. |
| `GET /api/marketplace/listings/{id}` | Returns the same listing shape for a visible available listing. |
| `GET /api/marketplace/my-listings` | Student. Returns own listing ID, title, price, condition, category, status, creation time, and nullable primary image URL. |
| `POST /api/marketplace/listings` | Student. JSON: `categoryID`, `title`, nullable `description`, `price`, `itemCondition`. New status is `Available`. |
| `PUT /api/marketplace/listings/{id}` | Student owner. Same fields as create; removed listings cannot be edited. |
| `PATCH /api/marketplace/listings/{id}/status` | Student owner. JSON: `listingStatus`. |
| `GET /api/marketplace/listings/{id}/images` | Returns visible listing image ID, URL, display order, and creation time. |
| `GET /api/marketplace/listings/{id}/images/{imageId}` | Returns image bytes for a visible listing image. |
| `POST /api/marketplace/listings/{id}/images` | Student owner. Multipart form field `File`. Max 5 MiB; JPEG, PNG, and WebP are accepted. |

Conditions are `New`, `LikeNew`, `Good`, `Fair`, `Poor`; listing statuses are
`Available`, `Reserved`, `Sold`, `Removed`. Price must be greater than zero
and fit `decimal(12,2)`; title is required and at most 150 characters;
description is at most 2000 characters. Uploaded images are stored under
`CampusConnect.API/App_Data/MarketplaceImages/`, which is ignored by Git.
There is no checkout, payment, or messaging flow. The database has a
`ContactPhone` column, but the current listing DTO/API does not provide it.
Image files are kept on the API host's local disk; shared/replicated storage
and deployment persistence have not been verified.

### ProjectMates

All routes require authentication. Project creation, application submission,
own applications, and own teams require `Student`. Application-list and
accept/reject routes are authenticated, then restricted by service logic to
the project creator.

| Method and path | Request and response |
| --- | --- |
| `GET /api/projects/skills` | Returns active skill IDs and names. |
| `GET /api/projects?search=...&skillId=...` | Optional filters; returns projects in the same university with status `Open` or `InProgress`. Fields include project ID, title, description, type, capacity, status, creator, required skills, and timestamps. |
| `POST /api/projects` | Student. JSON: `title`, `description`, `projectType`, `teamCapacity`, `requiredSkillIDs`. |
| `GET /api/projects/{id}` | Returns project details and required skills for a same-university project. |
| `POST /api/projects/{projectId}/applications` | Student. JSON: optional `applicationMessage` (max 1000). Returns application/project IDs, project title/creator, message, status, and applied time. |
| `GET /api/projects/my-applications` | Student. Returns the current user's applications. |
| `GET /api/projects/{projectId}/applications` | Project creator. Returns applicants and application details/status. |
| `PATCH /api/projects/{projectId}/applications/{applicationId}/accept` | Project creator; no body. Accepts a pending application and adds a team member transactionally. |
| `PATCH /api/projects/{projectId}/applications/{applicationId}/reject` | Project creator; no body. Rejects a pending application. |
| `GET /api/projects/{projectId}/members` | Authenticated same-university user. Returns team member IDs/names, department, joined time, and owner/member information. |
| `GET /api/projects/my-teams` | Student. Returns teams the current user belongs to. |

Project types are `Academic`, `Personal`, `Research`, and `Startup`; capacity
is 1–30; at most 50 distinct active required skills can be selected. New
projects start `Open`. Applications are accepted only for `Open` or
`InProgress` projects, cannot be made to one's own project, and are unique per
applicant/project. Accept/reject decisions apply only to `Pending`
applications. Acceptance checks team capacity inside a serializable
transaction. The database also permits `Completed`/`Cancelled` project states
and `Withdrawn` applications, but the API has no routes to set those states or
withdraw an application.

## 5. Database Information

- Database name expected by the supplied initial-install script and the
  community SQL scripts: `CampusConnectDB`.
- SQL Server connection name read by the API: `ConnectionStrings:CampusConnectDb`.
- Initial database setup is in the external file
  `C:\Users\Rooh ul Amin\Downloads\CampusConnectDB (1).sql`; it is not in this
  repository. It creates/seeds the initial schema and specifies SQL Server
  2016+.
- Tables in that script: `Universities`, `Departments`, `Roles`, `Users`,
  `UserRoles`, `StudentProfiles`, `Posts`, `PostComments`, `PostLikes`,
  `ContentReports`, `PostAttachments`, `Complaints`, `ComplaintHistory`,
  `ComplaintResponses`, `ComplaintAttachments`, `MarketplaceCategories`,
  `MarketplaceListings`, `ListingImages`, `Skills`, `StudentSkills`,
  `Projects`, `ProjectRequiredSkills`, `ProjectApplications`, `ProjectMembers`,
  `Notifications`, and `AuditLogs`.
- Key relationships: universities own departments and users; `UserRoles`
  joins users to roles; posts reference authors and have comments, likes,
  reports, and attachments; complaints reference users/departments and have
  history, responses, and attachments; listings reference sellers/categories
  and have images; projects reference owners and have required skills,
  applications, and members. Notifications reference users. Audit logs record
  administrative changes.
- EF uses `CampusConnectDbContext` and the SQL Server provider. The API does
  not automatically create or migrate the database at startup. No standard EF
  migration directory exists.
- The only checked-in (currently uncommitted) schema change scripts are
  `CampusConnect.API/Database/Scripts/001_CommunityPostCategories.sql` and
  `001_CommunityPostCategories.rollback.sql`. The forward script explicitly
  selects `CampusConnectDB` and adds the nullable community post category plus
  an index. Its rollback removes the index but intentionally leaves the
  nullable column. **Neither script has been verified against or applied to a
  live database.**
- A previous SQL execution reported `Required table dbo.Posts does not exist`.
  The cause was not confirmed against a live server. Confirm the SSMS database
  context and run the initial-install script before the community migration.
  Do not run the rollback script as an installation step.

Never put database connection strings, signing keys, passwords, tokens, or
other credentials in this document or source control. Configure the API
locally through .NET user-secrets or environment variables. Required
configuration names are:

- `ConnectionStrings:CampusConnectDb`
- `Jwt:Issuer`
- `Jwt:Audience`
- `Jwt:SigningKey` (at least 32 UTF-8 bytes)
- `Jwt:ExpirationMinutes` (positive integer)

The equivalent environment variable names use double underscores, e.g.
`ConnectionStrings__CampusConnectDb` and `Jwt__SigningKey`. `appsettings.json`
does not contain a `ConnectionStrings` section. The actual configured JWT
values are intentionally not reproduced here.

## 6. Frontend Architecture

- Entry point: `campus_connect_flutter/lib/main.dart`. It creates secure
  credential storage, `ApiClient`, `SessionController`, feature services, and
  the app.
- `CampusConnectApp` in `lib/app/campus_connect_app.dart` configures the app
  theme and GoRouter.
- `app_router.dart` restores/authenticates the session and redirects
  unauthenticated users to login. Administrators land on `/admin` and cannot
  access `/overview`; other users land on `/overview`. Student and department
  representative complaint routes and student-only create/manage routes are
  also role-gated in the router. The API remains the authoritative
  authorization layer.
- Routes include `/auth/login`, `/auth/register`, `/overview`, `/community`,
  `/complaints`, `/complaints/submit`, `/complaints/department`,
  `/complaints/:complaintId`, marketplace browse/create/my-listings/details,
  ProjectMates browse/create/details/applications/my-teams, `/profile`,
  `/settings`, `/admin`, and `/admin/registrations`.
- `ApiClient` handles JSON and multipart requests, bearer-token attachment,
  response decoding, error messages, a 20-second request timeout, and session
  expiry/401 handling. `AppConfig` reads `API_BASE_URL` at build/run time and
  currently defaults to `http://localhost:5000`.
- `CredentialStore` uses `flutter_secure_storage` for token and expiration
  data. Session restoration calls `GET /api/users/me`; expired or unauthorized
  sessions are cleared. No refresh-token workflow exists.
- `ThemeController` toggles light/dark `AppTheme`; the preference is not
  persisted across app restarts.
- Design tokens live in `lib/core/theme/app_colors.dart` and
  `app_theme.dart`. The palette centers on midnight blue, indigo, teal, and
  cloud surfaces; typography uses Instrument Sans and Mulish. Reusable
  `Cc*` widgets live in `lib/core/widgets/`.

### Adding a feature without breaking existing flows

1. Inspect the corresponding controller, service, DTOs, entity, and current
   frontend feature before editing. Treat current backend contracts as source
   of truth.
2. Put model parsing and API calls under the feature's `models/` and `data/`;
   reuse the shared `ApiClient`.
3. Add UI under the feature's `presentation/`, reuse shared `Cc*` widgets and
   theme tokens, and add a route/wiring change only where needed in
   `main.dart`, `campus_connect_app.dart`, and `app_router.dart`.
4. Cover new behavior in the existing Flutter test structure, using mocked
   HTTP responses where appropriate. Do not claim live integration from a
   mocked test.

## 7. Running the Project

Required tools: .NET 10 SDK matching `global.json`, Flutter/Dart meeting
`pubspec.yaml`, Chrome for the documented web run, and a configured SQL Server
database created from the initial-install script. Swagger is enabled only in
the Development environment.

### Configure and start the backend

From PowerShell at the repository root, configure the required local values
once. Replace placeholders locally; do not commit them:

```powershell
dotnet user-secrets set "ConnectionStrings:CampusConnectDb" "<local SQL Server connection string>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet user-secrets set "Jwt:Issuer" "<issuer>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet user-secrets set "Jwt:Audience" "<audience>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet user-secrets set "Jwt:SigningKey" "<random signing key of at least 32 UTF-8 bytes>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet user-secrets set "Jwt:ExpirationMinutes" "<positive integer>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet build .\CampusConnect.API\CampusConnect.API.csproj
dotnet run --project .\CampusConnect.API\CampusConnect.API.csproj --launch-profile CampusConnect.API
```

The first user with the `Administrator` role is provisioned through the
documented `--provision-admin` CLI command in
`campus_connect_flutter/README.md`; it is not a public endpoint.

### Run Flutter Web

The backend launch profile binds to HTTPS `7250` and HTTP `5250`, but Flutter's
default API URL and the README's older instructions say port `5000`. Use an
explicit API URL to avoid this mismatch. The API's Development CORS policy
allows the Flutter origin `http://localhost:5001`.

```powershell
Set-Location .\campus_connect_flutter
flutter pub get
dotnet dev-certs https --trust
flutter run -d chrome --web-hostname localhost --web-port 5001 --dart-define=API_BASE_URL=https://localhost:7250
```

If HTTPS certificate trust is unavailable, the HTTP launch address is
`http://localhost:5250`; note that the API enables HTTPS redirection. The
browser must be able to trust the API's development certificate for HTTPS
requests.

### Analyze, test, and build

Run from `campus_connect_flutter`:

```powershell
flutter analyze
flutter test
flutter build web --dart-define=API_BASE_URL=https://api.example.edu
```

The production web build is written to `build\web`. Set
`API_BASE_URL` to the actual API origin at build time; otherwise the client
uses its development default. Production CORS configuration is not provided
by the current `Program.cs` and must be addressed when deploying cross-origin.

### Swagger

With the Development launch profile running, open
`https://localhost:7250/swagger` (or `http://localhost:5250/swagger` if the
HTTP-to-HTTPS redirect and browser certificate setup are working).

## 8. Current Development Status

- **Last completed implementation task:** Community feed engagement (post
  categories, likes, comments, and reports), including API, client, and
  database script work. The previous validation report recorded a successful
  API build, clean Flutter analysis, all 30 Flutter tests passing, and a
  successful Flutter web build.
- **Current worktree state:** The community feature changes are still
  uncommitted. The category SQL migration has not been run against the live
  database. The overview, profile, and settings screens are already present.
- **Current handover task:** Documentation only. No application source or
  behavior was changed to prepare this handover.
- **Recommended next task:** Preserve and review the current uncommitted
  community changes, then—with explicit approval and a safe development
  database—verify the forward SQL script and exercise feed/category/like/
  comment/report flows end to end. Do not assume the live database is migrated.
- **Remaining or limited features:** Community report moderation; formal
  campus event/announcement/trending feeds; profile editing and persistent
  preferences; notifications; complaint attachment upload; marketplace
  purchase/messaging; ProjectMates withdrawal and project status management;
  broader administrator tools.

## 9. Known Issues and Limitations

1. **Port mismatch:** API launch settings use 5250/7250, while Flutter's
   default and older README command use 5000. Use the `API_BASE_URL` override.
2. **CORS:** Development allows only `http://localhost:5001`. No production
   CORS policy is configured.
3. **Database setup/migration:** The initial-install SQL is external to the
   repository. The community category migration is uncommitted and not
   applied/verified against live SQL Server. A prior run failed because
   `dbo.Posts` was not present in the selected database; the actual database
   state and cause remain unverified.
4. **Missing API workflows:** No notification endpoints; no review queue for
   content reports; no profile update, complaint attachments, listing
   checkout/contact workflow, project application withdrawal, or project
   status-management route.
5. **Empty/inactive backend pieces:** `NotificationsController.cs` and
   `SkillsController.cs` are empty. `NotificationService` exists but is not
   registered. Project skills are currently served from
   `GET /api/projects/skills`.
6. **Schema/API differences:** SQL has `MarketplaceListings.ContactPhone`,
   `StudentSkills`, post/complaint attachment tables, and notification storage,
   but the current client/API does not expose all of those capabilities.
   SQL permits `Withdrawn` application and `Completed`/`Cancelled` project
   states that current API routes do not implement.
7. **No live workflow verification:** Current tests are mocked Flutter tests;
   no live database or end-to-end API/database run is confirmed.
8. **No refresh tokens:** JWT expiry requires signing in again; the client
   clears expired/401 sessions.

## 10. Testing

Flutter test files:

- `campus_connect_flutter/test/widget_test.dart` — authentication,
  navigation, overview, profile/settings, community engagement, complaints,
  role visibility, and administrator approval widget flows.
- `campus_connect_flutter/test/marketplace_service_test.dart` — marketplace
  service request/response contract tests.
- `campus_connect_flutter/test/projectmates_service_test.dart` —
  ProjectMates service contract tests.
- `campus_connect_flutter/test/complaint_representative_service_test.dart` —
  representative complaint service contract tests.

Tests use mocked/fake HTTP or widget dependencies; they do not prove a live
SQL schema or API workflow. No separate backend test project was found.

**Latest reported results from the preceding implementation work:**

- `dotnet build`: passed, 0 warnings and 0 errors (an alternate output
  directory was used because a running API process held the usual executable).
- `flutter analyze`: passed with no issues.
- `flutter test --reporter compact`: all 30 tests passed.
- `flutter build web`: passed.
- `git diff --check`: passed.

These are the last reported results, not a fresh run for this documentation
change. The SQL migration was not included in live database testing.

## 11. Design References

- Design-system documentation:
  `design_reference/campusconnect_design_system.md`.
- Stitch HTML references are under `design_reference/`, including
  `campusconnect_overview/`, `campusconnect_community_feed/`,
  `campusconnect_my_complaints/`,
  `complaints_department_representative_view/`,
  `campusconnect_marketplace/`, `campusconnect_projectmates/`,
  `my_profile/`, `settings/`, listing/project detail, creation, and team
  screens.
- Follow the design-system palette, responsive layouts, typography, and
  existing Flutter theme/components. Treat reference HTML as visual guidance;
  implement in Flutter and preserve established API behavior rather than
  copying unsupported data or interactions.
- Shared implementation tokens are in
  `campus_connect_flutter/lib/core/theme/`; reusable presentation widgets are
  in `campus_connect_flutter/lib/core/widgets/`.

## 12. Instructions for Kilo Code

- Continue using the existing architecture and inspect the relevant code
  before implementation.
- Reuse existing services, widgets, routes, models, and the shared API client.
- Follow actual backend DTOs, authorization, and endpoints; do not invent
  unsupported APIs or response fields.
- Do not recreate completed features or overwrite functioning behavior.
- Do not change database schema, apply migrations, or introduce migrations
  without explicit approval.
- Preserve all existing uncommitted changes listed below. Do not reset, clean,
  checkout, or discard them.
- Keep tasks small and focused; avoid unrelated audits, refactoring,
  dependencies, and validations.
- Prioritize a working hackathon demonstration and verify changes with the
  smallest relevant existing test/build command.
- Never include secrets in code, logs, documentation, or commits.

### Git state observed before adding this file

Branch `development`, HEAD `659135ae` (`feat: add department selection during student registration`). Working tree has uncommitted admin assign-representative changes.
CampusConnect is prepared successfully.`). The following work was already
uncommitted and is not part of this handover change:

**Modified tracked files**

- `CampusConnect.API/Controllers/CommunityController.cs`
- `CampusConnect.API/DTOs/Community/CommunityPostResponse.cs`
- `CampusConnect.API/DTOs/Community/CreatePostRequest.cs`
- `CampusConnect.API/Data/CampusConnectDbContext.Custom.cs`
- `CampusConnect.API/Entities/Post.cs`
- `CampusConnect.API/Services/CommunityService.cs`
- `campus_connect_flutter/lib/core/network/api_client.dart`
- `campus_connect_flutter/lib/features/community/data/community_service.dart`
- `campus_connect_flutter/lib/features/community/models/community_post.dart`
- `campus_connect_flutter/lib/features/community/presentation/community_feed_page.dart`
- `campus_connect_flutter/test/widget_test.dart`
- `design_reference/campusconnect_community_feed/code.html`

**Untracked files/directories**

- `CampusConnect.API/DTOs/Community/CommunityCommentResponse.cs`
- `CampusConnect.API/DTOs/Community/CommunityPostCategories.cs`
- `CampusConnect.API/DTOs/Community/CommunityPostEngagementResponse.cs`
- `CampusConnect.API/DTOs/Community/CreateCommentRequest.cs`
- `CampusConnect.API/DTOs/Community/CreatePostReportRequest.cs`
- `CampusConnect.API/Database/Scripts/001_CommunityPostCategories.sql`
- `CampusConnect.API/Database/Scripts/001_CommunityPostCategories.rollback.sql`
- `campus_connect_flutter/lib/features/community/models/community_comment.dart`

Treat all entries above as existing work. This handover file is an additional
new file.
