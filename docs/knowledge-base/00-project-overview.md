# 00. Project Overview

## What CampusConnect is

CampusConnect is a university community and campus-workflow application. It is a desktop-first SaaS-style web platform with two parts:

- **Backend:** `CampusConnect.API`, an ASP.NET Core Web API targeting .NET 10 (`net10.0`), with Entity Framework Core SQL Server, JWT Bearer authentication, and Swagger (Development only).
- **Frontend:** `campus_connect_flutter`, a Flutter Web client (Flutter 3.50.2, Dart 3.14.2) using `material_ui`, `go_router`, `flutter_secure_storage`, `google_fonts`, `http`, and `file_picker`.

## Supported user roles

Three roles, verified from the JWT `role` claim and entity `Role.RoleName`:

- `Student`
- `DepartmentRepresentative`
- `Administrator`

Accounts are created with `Pending` status and must be approved by an `Administrator` before login. Rejected accounts cannot log in.

## Feature domains (verified from source)

| Domain | Backend controller | Frontend feature | Status summary |
|---|---|---|---|
| Authentication / registration | `AuthController` | `auth` | Implemented (login, register, JWT session restore, sign-out). No token refresh. |
| Administrator registration approval | `AdminController` | `admin` | Implemented (pending queue, approve/reject). First admin provisioned via `--provision-admin` CLI, not a public route. |
| Community feed | `CommunityController` | `community` | Implemented (feed, categories, posts, likes, comments, reports). Report moderation not implemented. |
| Student complaints | `ComplaintsController` | `complaints` | Implemented (submit, my list, details, status history, official responses). Attachment upload not exposed via API. |
| Department representative complaints | `ComplaintRepresentativesController` | `complaints` | Implemented (department queue, status update, official responses). |
| Marketplace | `MarketplaceController` | `marketplace` | Core workflows implemented (browse, create, edit, status, images). No purchase/payment/messaging. |
| ProjectMates | `ProjectsController` | `projectmates` | Core workflows implemented (browse, create, apply, accept/reject, teams). Withdrawal and project status management not exposed. |
| Overview dashboard | — | `overview` | Partially implemented (role-appropriate data + informational placeholders). |
| Profile / Settings | `UsersController` (`/api/users/me`) | `profile`, `settings` | Read-only profile; in-memory theme toggle; no edit API. |
| Notifications | `NotificationsController` (empty) | shell placeholder | Not implemented (table + service exist; controller empty, not registered). |

## Source of truth

This knowledge base is based on the actual source in `CampusConnect.API/` and `campus_connect_flutter/lib/`. Facts are labeled:

- **VERIFIED:** confirmed by reading controller, service, DTO, entity, DbContext, route, or Flutter source.
- **INFERRED:** reasoned from code but not directly executed against a live system.
- **UNKNOWN:** not determinable from the repository (e.g., live database state).

## Repository state at documentation time

- Git branch: `development`, HEAD `659135ae` ("feat: add department selection during student registration"). Working tree has uncommitted changes (admin assign-representative feature, admin approval service, router, admin approval service flutter).
- Working tree has 2 modified files: `campus_connect_flutter/lib/core/widgets/cc_card.dart` and `campus_connect_flutter/lib/features/community/presentation/community_feed_page.dart`.
- No untracked files.
- Note: HANDOVER.md may reference older HEAD; source code is authoritative for the current tree.

## What this knowledge base is NOT

- It is not implementation code. No application source was changed to produce it.
- It does not contain credentials, connection strings, JWT signing keys, or personal data.
- It does not guarantee a live end-to-end workflow was verified against a running SQL Server.
