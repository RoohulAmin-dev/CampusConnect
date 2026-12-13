# CampusConnect - AGENTS.md

## Project description

CampusConnect is a university community and campus-workflow application. It has two parts:

- **Backend:** `CampusConnect.API` — ASP.NET Core Web API (.NET 10), Entity Framework Core SQL Server, JWT Bearer authentication, Swagger (Development only).
- **Frontend:** `campus_connect_flutter` — Flutter Web client (Flutter 3.50.2, Dart 3.14.2).

Supported roles: `Student`, `DepartmentRepresentative`, `Administrator`. New student accounts are `Pending` and require administrator approval before login.

## Technology stack

| Area | Technology |
|---|---|
| Backend | ASP.NET Core Web API, .NET 10 (`net10.0`); SDK pinned in `global.json` (`10.0.403`, `latestPatch`) |
| Data access | Entity Framework Core SQL Server provider |
| Authentication | JWT Bearer (`Microsoft.AspNetCore.Authentication.JwtBearer`) |
| API docs | Swashbuckle/Swagger (Development only) |
| Frontend | Flutter Web, `material_ui`, `go_router`, `flutter_secure_storage`, `google_fonts`, `http`, `file_picker` |
| Database | Microsoft SQL Server (`CampusConnectDB`); base schema in an external install script (not in repo) |

## Architecture pointers (knowledge base)

All detailed, source-verified documentation lives under `docs/knowledge-base/`:

- `00-project-overview.md` — what the app is, roles, feature domains, source-of-truth rules.
- `01-architecture.md` — backend/frontend/data layout, auth flow, conventions.
- `02-project-structure.md` — folder-by-folder contents of both projects.
- `03-backend-api.md` — all API routes, methods, request/response fields, authorization.
- `04-database-schema.md` — tables, columns, relationships, migration state.
- `05-frontend-flutter.md` — Flutter stack, config, networking, routes, services, tests.
- `06-feature-status.md` — implemented / partial / placeholder / not-implemented per feature.
- `07-user-workflows.md` — role-specific workflows for Student, DepartmentRep, Administrator.
- `08-design-system.md` — palette, typography, layout, implementation tokens.
- `09-running-and-testing.md` — backend setup, admin provisioning, Flutter run/build/test commands.
- `10-known-limitations.md` — missing workflows, schema/API differences, deployment limits.
- `11-technical-decisions.md` — recorded decisions and conventions for future developers.

## Essential development conventions

1. **Consult the knowledge base first.** Read the relevant `docs/knowledge-base/` document before modifying a feature. Backend DTOs, route names, and authorization roles are the source of truth.
2. **Inspect before editing.** Read the controller, service, DTOs, entity, DbContext, and corresponding Flutter feature/service before changing anything.
3. **Do not invent APIs.** Do not add endpoints, response fields, or database columns that are not present in the source. If documentation and source disagree, report the discrepancy.
4. **Feature layout (Flutter).** Networking through the shared `ApiClient`; models/API calls under `lib/features/<feature>/{data,models/}`; UI under `presentation/`; route changes only in `main.dart`, `campus_connect_app.dart`, `app_router.dart`.
5. **Authorization.** Enforce with `[Authorize]` / `[Authorize(Roles=...)]` on the API; mirror role gates in the Flutter router for UX only. API is authoritative.
6. **Database.** No EF migrations exist. Do not change schema, apply migrations, or add migrations without explicit approval. Use hand-written SQL under `CampusConnect.API/Database/Scripts/`.
7. **Secrets.** Never commit connection strings, JWT signing keys, passwords, or tokens. Use .NET user-secrets or environment variables (`ConnectionStrings:CampusConnectDb`, `Jwt:*`).
8. **Preserve existing work.** Do not reset, clean, checkout, or discard existing uncommitted changes. Currently modified: `campus_connect_flutter/lib/core/widgets/cc_card.dart`, `campus_connect_flutter/lib/features/community/presentation/community_feed_page.dart`, plus uncommitted admin assign-representative feature changes (AdminController, AdministratorApprovalService, app_router, admin_approval_service) and new DTOs/pages.

## Rules to avoid unrelated refactoring

- Do not recreate completed features or overwrite functioning behavior.
- Keep tasks small and focused; avoid unrelated audits, new dependencies, and validations.
- Do not modify application source unless the task explicitly requires it. This documentation task is documentation-only.
- Preserve all existing files and Git changes.

## Verification before considering a change complete

- Backend: `dotnet build .\CampusConnect.API\CampusConnect.API.csproj` (no full build/test/migration required unless the task demands it).
- Flutter: `flutter analyze` and `flutter test` from `campus_connect_flutter`.
- Do not claim live integration from mocked tests; no live database/end-to-end verification is assumed.

## Secrets

Never include passwords, JWT secrets, connection strings, access tokens, or personal data in code, logs, documentation, or commits.
