# CampusConnect Flutter

The Flutter Web client is organized by application, shared core services, and
features:

- `lib/app/` — app setup and authenticated route configuration.
- `lib/core/` — API configuration, networking, secure credential storage, theme,
  design tokens, and reusable UI components.
- `lib/features/auth/` — login, student registration, and session management.
- `lib/features/admin/` — Administrator console and pending registration review.
- `lib/features/shell/` — responsive workspace navigation and phase placeholders.

## Run in Chrome

The development API URL defaults to `http://localhost:5000`. Override it with
`--dart-define=API_BASE_URL=...` when needed:

```powershell
flutter pub get
flutter run -d chrome --web-hostname localhost --web-port 5001
```

The API development CORS policy permits this origin. Start the API using its
Development profile on `http://localhost:5000` before signing in.

Administrators are routed to `/admin`, which displays live pending-registration
counts and links to the approval queue. The API-backed administrator workflows
are registration approvals (`/admin/registrations`) and Department
Representative assignment (`/admin/representatives`); the console does not
expose placeholder actions for unsupported operations.

## Provision the first Administrator

Administrator provisioning is a one-time CLI command, not a public API route.
From the repository root, run it in PowerShell with a valid active university
code and the API's configured database connection string:

```powershell
$env:CAMPUSCONNECT_ADMIN_UNIVERSITY_CODE = "YOUR-UNIVERSITY-CODE"
$env:CAMPUSCONNECT_ADMIN_REGISTRATION_NO = "ADMIN-REGISTRATION-NUMBER"
$env:CAMPUSCONNECT_ADMIN_FULL_NAME = "Campus Administrator"
$env:CAMPUSCONNECT_ADMIN_EMAIL = "administrator@university.edu"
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

The command creates the `Administrator` role if missing, hashes the supplied
password with ASP.NET Core Identity's password hasher, and creates an active,
approved account. Re-running with the same identity is a no-op; an identity
collision with a non-administrator account is refused rather than promoted.
The command does not print the password or other account credentials.

## Verify

```powershell
flutter analyze
flutter test
```
