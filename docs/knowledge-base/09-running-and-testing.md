# 09. Running and Testing

## Required tools (VERIFIED from HANDOVER/README/source)

- .NET 10 SDK matching `global.json` (`10.0.403`, rollForward `latestPatch`).
- Flutter + Dart meeting `campus_connect_flutter/pubspec.yaml` (Dart `^3.14.2`).
- Chrome (documented web run target).
- A configured SQL Server database created from the current baseline snapshot + reference seed in `Database/` (see `Database/README.md`; historical original preserved at `Database/Source/CampusConnectDB_Original.sql`). SQL Server 2016+ per that script.

## Configure the backend (VERIFIED from `Program.cs`, `launchSettings.json`, `appsettings.json`, README)

Run once from the repository root in PowerShell. Replace placeholders locally; **do not commit secrets**.

```powershell
dotnet user-secrets set "ConnectionStrings:CampusConnectDb" "<local SQL Server connection string>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet user-secrets set "Jwt:Issuer" "<issuer>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet user-secrets set "Jwt:Audience" "<audience>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet user-secrets set "Jwt:SigningKey" "<random signing key, at least 32 UTF-8 bytes>" --project .\CampusConnect.API\CampusConnect.API.csproj
dotnet user-secrets set "Jwt:ExpirationMinutes" "<positive integer>" --project .\CampusConnect.API\CampusConnect.API.csproj
```

`appsettings.json` contains `Jwt.Issuer`, `Jwt.Audience`, `Jwt.ExpirationMinutes` but **no** `ConnectionStrings` and **no** `SigningKey`; those must come from user-secrets or environment variables. Environment-variable form uses double underscores, e.g. `ConnectionStrings__CampusConnectDb`, `Jwt__SigningKey`.

## Start the backend (VERIFIED)

```powershell
dotnet build .\CampusConnect.API\CampusConnect.API.csproj
dotnet run --project .\CampusConnect.API\CampusConnect.API.csproj --launch-profile CampusConnect.API
```

Launch profile (VERIFIED from `Properties/launchSettings.json`): `https://localhost:7250;http://localhost:5250`, `ASPNETCORE_ENVIRONMENT=Development`. Swagger is enabled only in Development: `https://localhost:7250/swagger`.

## Provision the first Administrator (VERIFIED from README)

One-time CLI, not a public route:

```powershell
$env:CAMPUSCONNECT_ADMIN_UNIVERSITY_CODE = "<code>"
$env:CAMPUSCONNECT_ADMIN_REGISTRATION_NO = "<reg>"
$env:CAMPUSCONNECT_ADMIN_FULL_NAME = "<name>"
$env:CAMPUSCONNECT_ADMIN_EMAIL = "<email>"
$securePassword = Read-Host "Initial administrator password" -AsSecureString
$passwordPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
try {
  $env:CAMPUSCONNECT_ADMIN_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($passwordPointer)
  dotnet run --project .\CampusConnect.API\CampusConnect.API.csproj -- --provision-admin
} finally {
  Remove-Item Env:CAMPUSCONNECT_ADMIN_PASSWORD -ErrorAction SilentlyContinue
  [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($passwordPointer)
}
```

Re-running with the same identity is a no-op; identity collision with a non-administrator account is refused.

## Run Flutter Web (VERIFIED from README + launch settings)

Port mismatch (VERIFIED): API dev profile is 5250/7250; Flutter's `AppConfig` default and the README's older command use 5000. Override with `API_BASE_URL`. Development CORS allows `http://localhost:5001`.

```powershell
Set-Location .\campus_connect_flutter
flutter pub get
dotnet dev-certs https --trust
flutter run -d chrome --web-hostname localhost --web-port 5001 --dart-define=API_BASE_URL=https://localhost:7250
```

If HTTPS certificate trust is unavailable, use `http://localhost:5250`; note the API enables HTTPS redirection and the browser must trust the API dev certificate.

## Analyze, test, build (VERIFIED from README)

From `campus_connect_flutter`:

```powershell
flutter analyze
flutter test
flutter build web --dart-define=API_BASE_URL=<actual API origin>
```

Production web build output: `build\web`. Set `API_BASE_URL` at build time; otherwise the client uses its development default (`http://localhost:5000`). No production CORS policy is configured by `Program.cs`; address when deploying cross-origin.

## Last reported results (NOT re-run for this documentation)

- `dotnet build`: passed, 0 warnings, 0 errors.
- `flutter analyze`: no issues.
- `flutter test --reporter compact`: all 30 tests passed.
- `flutter build web`: passed.
- `git diff --check`: passed.
- SQL migration was not included in live database testing.

## Database setup (see `Database/README.md`)

1. Fresh install: create empty `CampusConnectDB`, run `Database/Snapshots/CampusConnectDB_Current_2026-12-13.sql`, then `Database/Seeds/ReferenceData.sql`. (Snapshot is content-verified against the live schema; a fresh-database restore test is still pending.)
2. Historical pieces are preserved unchanged: original script in `Database/Source/`, migration `001_CommunityPostCategories.sql` + rollback in `CampusConnect.API/Database/Scripts/`. Rollback drops only the index; it intentionally leaves the nullable `Category` column. Do not use the rollback as an installation step.
3. Existing databases: inspect actual objects before applying anything — `Posts.Category` is verified present live, its filtered index absent (see `Database/Docs/MigrationLog.md`). The historical upgrade path is not fully reconstructed.

No EF migrations exist; every schema change requires a numbered SQL migration + log update (see `Database/README.md`). Do not add migrations without explicit approval.

## Unknowns

- Production deployment commands and environment (UNKNOWN).
- Whether the `Database/Snapshots/` baseline restores cleanly on a fresh database instance (restore test pending).
