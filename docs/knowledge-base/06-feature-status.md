# 06. Feature Status

Status definitions:
- **Implemented:** UI + API integration present in source.
- **Partially implemented:** some workflows present, others are placeholders/missing.
- **Placeholder:** UI or shell exists; no backing API or end-to-end behavior.
- **Not implemented:** no working feature (empty controller/service, or shell-only).

These labels describe source-code state, not live verification against a running database. (VERIFIED from source unless marked INFERRED.)

| Feature | Status | What is implemented | What is missing / limited |
|---|---|---|---|
| Authentication & registration | Implemented | Login, student registration, JWT session, pending-account messaging, sign-out, session restore via `/api/users/me`. | No token refresh endpoint. Re-login after JWT expiry. |
| Administrator registration approval | Implemented, limited scope | Pending-registration queue, approve/reject (transactional + audit log). First admin via `--provision-admin` CLI, not a public route. | Broader admin tools, content management, report moderation not implemented. |
| Community feed | Implemented | Feed, 3 categories (`Announcements`, `StudyGroups`, `CampusLife`), student post creation, likes, comments, reporting. Requires `001_CommunityPostCategories.sql` migration for category filtering. | Category migration not applied/verified against live DB. Reports have no review/moderation workflow. Post attachments exist in DB but not exposed via API. |
| Student complaints | Implemented | Submit, my list, details, status history, official responses. | Complaint file attachments not exposed via API. |
| Department representative complaints | Implemented | Department queue, status update with optional remarks, official responses. Requires valid representative department association. | None beyond department scoping. |
| Marketplace | Core workflows implemented | Browse/search/filter, view listing+images, create listings, upload images (max 5 MiB, JPEG/PNG/WebP), edit own listings, update status, view own listings. | No purchase, payment, or buyer/seller messaging. `ContactPhone` column exists in SQL but not exposed by API. Images stored on API host disk only. |
| ProjectMates | Core workflows implemented | Browse/search/filter by skill, view details/members, create projects, apply, view own applications/teams, accept/reject applications (creator). | Application withdrawal, project status management (Completed/Cancelled) not exposed. |
| Overview | Partially implemented | Role-appropriate posts/projects/listings/complaints, quick actions, activity. | Campus events, official announcement management, trending topics are informational placeholders without supporting endpoints. |
| Profile & Settings | Frontend implemented, read-only | Profile shows session account details. Settings: account details, light/dark theme (in-memory), sign-out. | No profile-edit or account-settings API. Theme not persisted. |
| Notifications | Not implemented | `Notifications` table + `Notification` entity exist; `NotificationService` exists (empty file) but is not registered; `NotificationsController` is empty; no routes. Shell button shows "Notifications are not available yet." | No working notification feature. |

## API surface completeness (VERIFIED)

Implemented controllers with routes: `Auth`, `Admin` (registrations), `Community`, `Complaints`, `ComplaintRepresentatives`, `Marketplace`, `Projects`, `Users` (`/me`).

Empty controllers (no routes): `NotificationsController`, `SkillsController`. (Project skills served via `GET /api/projects/skills`.)

## Database schema coverage (VERIFIED from entities)

Tables with API support: Universities, Departments, Roles, Users, UserRoles, Posts, PostComments, PostLikes, ContentReports, Complaints, ComplaintHistory, ComplaintResponses, MarketplaceCategories, MarketplaceListings, ListingImages, Skills, Projects, ProjectRequiredSkills, ProjectApplications, ProjectMembers, AuditLog.

Tables present but NOT exposed by current API routes: `PostAttachments`, `ComplaintAttachments`, `StudentSkills`, `Notifications`.

## Migration / data requirements

- The `001_CommunityPostCategories.sql` forward script must be applied to `CampusConnectDB` before community category filtering works. Not verified against a live DB.
- The external initial-install script is required to create the base schema; it is not in this repository.
