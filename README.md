# 🎓 CampusConnect

**One place for campus life — community, complaints, marketplace, and project teams.**

University life runs on a hundred scattered conversations: announcements buried in endless chat threads, a broken projector reported to three different offices, seniors selling used textbooks in random groups, and teammates for one last project found by pure luck. The important stuff gets lost simply because it's spread across too many places.

**CampusConnect brings those everyday university interactions into one organized platform** — a place where students connect with their community, raise problems that actually get tracked, buy and sell with people on the same campus, and find partners for the projects they care about. Behind the scenes, clear roles keep it accountable: students join after approval, department representatives respond officially to complaints, and administrators keep the platform running.

> CampusConnect is an evolving student-built project. It is actively developed, not yet a finished product — this README describes what exists today, honestly.

## ✨ What it offers

| Area | What it's for |
|------|---------------|
| 💬 **Community** | A shared feed for announcements, study groups and campus life — post, like, comment, and report what doesn't belong. |
| 🛠️ **Complaints & accountability** | Students submit an issue to a department and follow its status; department representatives update progress and respond officially, so a problem never just disappears. |
| 🛍️ **Marketplace** | Buy and sell between students on your own campus — books, electronics, hostel essentials — with listing photos, categories and search. |
| 🚀 **ProjectMates** | Find people to build with: browse projects by skill, create your own, apply to join teams, and accept or decline applicants. |

## 👥 How it works — three roles

- **Student** — registers (with an approved account required before sign-in), joins the community, files and tracks complaints, buys/sells on the marketplace, and teams up on projects.
- **Department Representative** — an approved student an administrator trusts to handle complaints for a department: reviewing the queue, updating statuses and giving official responses. Representatives keep their student account — it's an added responsibility, not a separate account type.
- **Administrator** — approves new student registrations, assigns department representatives, and keeps the platform running.

## 📸 Screenshots

Screenshots of the running application will be added here as the interface settles. (The `design_reference/` folder contains early HTML design mockups — useful references for the look and feel, but they are not screenshots of the finished app, so they aren't shown as such.)

## 🧱 Technology stack

| Layer | Technology |
|-------|------------|
| Frontend | **Flutter Web** (Flutter 3.50.2, Dart 3.14) — `material_ui`, `go_router`, `flutter_secure_storage` |
| Backend | **ASP.NET Core (.NET 10)** Web API — SDK pinned by `global.json` |
| Data access | **Entity Framework Core** (SQL Server provider) |
| Database | **Microsoft SQL Server** (2016 or later) |
| Authentication | **JWT Bearer** tokens; passwords hashed with ASP.NET Core Identity's hasher |
| API docs | Swagger / Swashbuckle (Development environment only) |

Exact dependency versions live in `CampusConnect.API/CampusConnect.API.csproj` and `campus_connect_flutter/pubspec.yaml`.

## 🏗️ Architecture in brief

```mermaid
flowchart LR
    subgraph Client["Flutter Web client"]
        UI["Screens & routing<br/>(role-aware)"]
    end
    subgraph API["ASP.NET Core API"]
        Ctrl["Controllers<br/>(authorization)"]
        Svc["Services"]
    end
    DB[("SQL Server<br/>CampusConnectDB")]
    UI -->|"HTTPS + JSON<br/>JWT Bearer"| Ctrl
    Ctrl --> Svc
    Svc -->|"EF Core"| DB
```

- The **API is authoritative**: role checks (`Student`, `DepartmentRepresentative`, `Administrator`) and all validation happen server-side; the Flutter app mirrors them only for a smoother experience.
- New accounts start as **Pending** and must be approved by an administrator before first sign-in.
- There are **no EF Core migrations** — database changes are hand-written, numbered SQL scripts (see [Database/README.md](Database/README.md)).
- Secrets (connection string, JWT signing key) come from .NET user-secrets or environment variables — never from the repository.

## 🚀 Getting started

### Prerequisites

- **.NET 10 SDK** (see `global.json`)
- **Flutter** with Dart ^3.14.2 (`flutter --version` to check) and **Chrome** for web runs
- **SQL Server** 2016 or later

### 1. Set up the database

Follow **[Database/README.md](Database/README.md)** — in short: create an empty `CampusConnectDB`, run the current baseline snapshot (`Database/Snapshots/CampusConnectDB_Current_2026-12-13.sql`), then seed reference data (`Database/Seeds/ReferenceData.sql`: 1 university, 3 roles, 8 departments, 7 marketplace categories, 10 skills). The original install script is preserved at `Database/Source/CampusConnectDB_Original.sql`.

### 2. Configure and run the API

From the repository root — set these **locally only** (user-secrets keep them out of git):

```powershell
dotnet user-secrets set "ConnectionStrings:CampusConnectDb" "<your local SQL Server connection string>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet user-secrets set "Jwt:SigningKey" "<random key, at least 32 UTF-8 bytes>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet user-secrets set "Jwt:Issuer" "<issuer>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet user-secrets set "Jwt:Audience" "<audience>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet user-secrets set "Jwt:ExpirationMinutes" "60" --project .\CampusConnect.API\CampusConnect.API.csproj
```

Then build and run:

```powershell
dotnet build .\CampusConnect.API\CampusConnect.API.csproj
dotnet run --project .\CampusConnect.API\CampusConnect.API.csproj --launch-profile CampusConnect.API
```

In Development the API listens on `https://localhost:7250` (and `http://localhost:5250`), with interactive API docs at `https://localhost:7250/swagger`.

**First administrator:** accounts can't self-register as admins. Provision the first one with the one-time CLI command documented in [campus_connect_flutter/README.md](campus_connect_flutter/README.md#provision-the-first-administrator).

### 3. Run the Flutter Web client

```powershell
Set-Location .\campus_connect_flutter
flutter pub get
dotnet dev-certs https --trust
flutter run -d chrome --web-hostname localhost --web-port 5001 --dart-define=API_BASE_URL=https://localhost:7250
```

Then open the app, create a student account, and approve it as the administrator to sign in. The university is preselected for the current deployment (`NU-NOW`); registration requires a department and a registration number in `XXX-NUN-XXXX` format (e.g. `242-NUN-0092`).

### 4. Verify your setup

```powershell
dotnet build .\CampusConnect.API\CampusConnect.API.csproj   # from repo root
Set-Location .\campus_connect_flutter
flutter analyze
flutter test
```

## 🗂️ Project structure

```
CampusConnect/
├── CampusConnect.API/        ASP.NET Core API (controllers, services, EF Core)
├── campus_connect_flutter/   Flutter Web client (features: auth, community,
│                             complaints, marketplace, projects, admin, …)
├── Database/                 SQL baseline, seeds and migration history
│   ├── Source/               Original install script (preserved)
│   ├── Snapshots/            Current-schema baseline (2026-12-13)
│   ├── Seeds/                Reference-data seed script
│   └── Docs/                 CurrentState.md · MigrationLog.md
├── docs/knowledge-base/      Architecture & feature documentation (start here)
├── design_reference/         Early HTML design mockups
├── AGENTS.md                 Working conventions for contributors & AI tools
└── HANDOVER.md               Project handover notes
```

New to the codebase? Read [`docs/knowledge-base/00-project-overview.md`](docs/knowledge-base/00-project-overview.md), then [`01-architecture.md`](docs/knowledge-base/01-architecture.md) and [`02-project-structure.md`](docs/knowledge-base/02-project-structure.md).

## ✅ Current implementation status

Status below reflects the source code at the time of writing — see [`docs/knowledge-base/06-feature-status.md`](docs/knowledge-base/06-feature-status.md) for the detailed, file-referenced version.

| Feature | Status |
|---------|--------|
| Authentication & registration (with approval flow) | ✅ Implemented |
| Administrator console (approvals, representative assignment) | ✅ Implemented (focused scope) |
| Community feed (posts, likes, comments, reporting, categories) | ✅ Implemented* |
| Complaints — submit, track, official responses | ✅ Implemented |
| Department Representative complaint handling | ✅ Implemented |
| Marketplace (listings, search, photo uploads) | ✅ Core workflows implemented |
| ProjectMates (browse, create, apply, accept/reject) | ✅ Core workflows implemented |
| Overview dashboard | 🟡 Partially implemented (some placeholder cards) |
| Profile & settings | 🟡 Profile picture upload/replace, public profiles, and profile editing implemented; account fields read-only |
| Notifications | 🟡 Implemented for account approval/rejection and complaint updates; bell badge + notification center |

\* The `Category` column is verified present in the development database; its companion filtered index is absent. Details in [`Database/Docs/MigrationLog.md`](Database/Docs/MigrationLog.md). The current snapshot has been content-verified against the live schema but has not yet been restore-tested on a fresh database.

Deliberately **not** included yet: in-app messaging, purchases/payments, email verification, editing profile fields (name/email/etc.), post & complaint file attachments, and report-moderation queues. Several database tables for these already exist, ready to build on.

## 🗺️ Roadmap

Realistic next priorities, in the order the current architecture supports them:

1. **Editable profile fields beyond the current set** — picture upload, public profiles, and bio/skills editing are implemented; name/email editing is not.
2. **Content moderation** — review queue for reported posts, completing the community trust loop.
3. **Attachment uploads** for posts and complaint evidence — tables exist; reuse marketplace upload/validation patterns.
4. **Restore-test the database baseline** on a fresh SQL Server instance and keep snapshot + migrations in lockstep from there.
5. **Marketplace/Community/ProjectMates notification events** — account and complaint events are implemented; the remaining types (`Marketplace`, `ProjectApplication`, `ProjectUpdate`, `Announcement`) are allowed by the database constraint but not yet generated.

## 🤝 Contributing

CampusConnect is built by students, for students — contributions of code, documentation and ideas are welcome.

1. Start with [`AGENTS.md`](AGENTS.md) (conventions that keep the codebase coherent) and the [knowledge base](docs/knowledge-base/00-project-overview.md).
2. Keep changes small and focused; match existing patterns in controllers, services, DTOs and Flutter features.
3. Run `dotnet build`, `flutter analyze` and `flutter test` before proposing changes.
4. Database changes go through numbered SQL migrations + a `Database/Docs/MigrationLog.md` entry — never commit secrets, connection strings or real user data.

## ℹ️ Project status & disclaimer

CampusConnect is an **evolving, in-development project**, primarily built and tested in a local development environment. There is no production deployment or institutional adoption to report at this time, and nothing here should be read as claiming either. Features and interfaces will change as the project grows toward a controlled university pilot.

## 📄 License

No license has been specified for this project yet — all rights are reserved by the project author(s) until a license is chosen and added to this repository.
