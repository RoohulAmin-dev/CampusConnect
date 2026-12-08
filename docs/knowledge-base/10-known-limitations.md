# 10. Known Limitations

## Database / migration limitations (VERIFIED unless marked UNKNOWN)

- Initial-install SQL is external to the repository (`C:\Users\Rooh ul Amin\Downloads\CampusConnectDB (1).sql`); not checked in. Base schema state in any live database is UNKNOWN.
- No EF migrations exist. The API does not auto-create or auto-migrate at startup.
- The only checked-in schema change is `001_CommunityPostCategories.sql` (+ rollback). Neither script verified against or applied to a live database (UNKNOWN).
- A prior run of the forward script reportedly failed with "Required table dbo.Posts does not exist"; cause unconfirmed. Confirm SSMS database context and run the initial-install script before the community migration.

## Missing API workflows (VERIFIED from controllers/services)

- No notification endpoints (`NotificationsController` empty; `NotificationService` not registered; `Notifications` table unused by API).
- No content-report review/moderation queue; reports are submitted (`202`) but never reviewed via API.
- No profile-edit or account-settings API (`GET /api/users/me` is read-only only).
- No complaint attachment upload API (attachments table exists but no route).
- No marketplace checkout, payment, or buyer/seller messaging.
- No ProjectMates application withdrawal or project status management (`Completed`/`Cancelled` project states and `Withdrawn` application state exist in SQL but no API routes set them).
- No token refresh; JWT expiry requires re-login.
- Broader administrator tooling beyond registration approve/reject is not implemented.

## Schema/API differences (VERIFIED from entities vs DTOs/controllers)

- `MarketplaceListings.ContactPhone` exists in SQL but is not exposed by the marketplace DTO/API.
- `PostAttachments`, `ComplaintAttachments` exist in SQL but are not exposed by community/complaints APIs.
- `StudentSkills` table exists but no API exposes student skills.

## Runtime / deployment limitations (VERIFIED/INFERRED)

- Marketplace images stored on the API host's local disk under `App_Data/MarketplaceImages/` (Git-ignored). Shared/replicated storage and deployment persistence not verified.
- Development CORS allows only `http://localhost:5001`. No production CORS policy configured in `Program.cs` (must be added for cross-origin deployment).
- API dev profile binds HTTPS `7250` / HTTP `5250`; Flutter defaults to `http://localhost:5000`. Must use `--dart-define=API_BASE_URL=...` to avoid mismatch.
- Flutter theme toggle is in-memory only; resets after app restart.
- Port mismatch between API (5250/7250) and Flutter default/README (5000).
- No live end-to-end workflow verification: tests are mocked Flutter tests; no live SQL Server or API/database run confirmed as part of this documentation task.
- HTTPS dev certificate must be trusted by the browser for HTTPS API requests.

## Unknowns

- Live database provisioning/migration state (UNKNOWN).
- Production deployment topology, secret storage, CORS, and image-storage persistence (UNKNOWN).
- Whether all 30 Flutter tests still pass after the current uncommitted changes (last reported passing; not re-run).
