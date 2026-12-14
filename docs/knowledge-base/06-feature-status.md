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
| Administrator registration approval | Implemented, limited scope | Pending-registration queue, approve/reject (transactional + audit log). First admin via `--provision-admin` CLI, not a public route. Department Representative assignment (`POST /api/admin/representatives`, eligible-student list, `/admin/representatives` page). | Content management and report moderation not implemented. |
| Community feed | Implemented | Feed, 3 categories (`Announcements`, `StudyGroups`, `CampusLife`), student post creation, likes, comments, reporting. `Posts.Category` column verified present in the development database (2026-12-13); its companion filtered index from migration 001 is absent live (see `Database/Docs/MigrationLog.md`). | Reports have no review/moderation workflow. Post attachments exist in DB but not exposed via API. |
| Student complaints | Implemented | Submit, my list, details, status history, official responses. | Complaint file attachments not exposed via API. |
| Department representative complaints | Implemented | Department queue, status update with optional remarks, official responses. Requires valid representative department association. | None beyond department scoping. |
| Marketplace | Core workflows implemented | Browse/search/filter, view listing+images, create listings, upload images (max 5 MiB, JPEG/PNG/WebP), edit own listings, update status, view own listings. | No purchase, payment, or buyer/seller messaging. `ContactPhone` column exists in SQL but not exposed by API. Images stored on API host disk only. |
| ProjectMates | Core workflows implemented | Browse/search/filter by skill, view details/members, create projects, apply, view own applications/teams, accept/reject applications (creator). | Application withdrawal, project status management (Completed/Cancelled) not exposed. |
| Overview | Partially implemented | Role-appropriate posts/projects/listings/complaints, quick actions, activity. | Campus events, official announcement management, trending topics are informational placeholders without supporting endpoints. |
| Profile & Settings | Implemented (profile picture upload/replace + retrieval, public profiles, profile editing; account fields read-only) | Own profile shows session account details, an authenticated avatar, uploaded/replaced profile picture, and public details (degree program, semester, graduation year, bio, skills) with an Edit Profile form (`PUT /api/users/me/profile`). Other students' same-university public profiles are viewable (`GET /api/users/{userId}/public-profile`, safe fields only) via ProjectMates team-member rows (`/users/{userId}`). Settings: account details, light/dark theme (in-memory), sign-out. | Community post/comment and Marketplace listing DTOs expose author/seller names only (no user ID), so no tap-through to public profiles there yet. No picture delete endpoint (replace by uploading again). Name/email/department/roles not editable. Theme not persisted. |
| Notifications | Implemented (foundation + account/complaint/message events) | Bell badge with live unread count; notification center (`/api/notifications*`) with pagination, mark-one/mark-all read, and tap navigation to complaint details for `ComplaintUpdate` events or to the conversation for `General` new-message events (`referenceID` = conversation ID). Generated on account approval/rejection (`General`) and complaint status changes/official responses (`ComplaintUpdate`, `referenceID` = complaint ID), only after the triggering operation succeeds. New-message alerts are deduplicated per conversation while unread. | No Marketplace/Community/ProjectMates events yet. No push/email delivery. Account events have no deep link (mark-read only). Rejection notifications carry no reason because none is stored. |
| Messages (one-to-one) | Implemented (foundation) | Same-university one-to-one conversations between approved active users: inbox with last-message preview and unread counts (`/messages`), conversation view with pagination (load earlier), send (1–2000 chars), mark-read on open. Start from the Message button on another user's public profile (`POST /api/messages/conversations` is retrieve-or-create; both directions resolve to one conversation). Sidebar `Messages` entry for all roles; new-message notifications deep-link to the conversation. Backed by migration `002_Messaging` (`Conversations`, `ConversationParticipants`, `Messages`). | No group chats, attachments, editing/deletion, typing/presence indicators, or real-time push — messages load on page open/send and on navigation. No link from Community/Marketplace authors (DTOs expose names only). |

## API surface completeness (VERIFIED)

Implemented controllers with routes: `Auth`, `Admin` (registrations, representatives, eligible-student list), `Community`, `Complaints`, `ComplaintRepresentatives`, `Marketplace`, `Projects`, `Users` (`/me`, `PUT /me/profile`, `POST /me/profile-image`, `GET /{userId}/profile-image`, `GET /{userId}/public-profile`), `Notifications` (list, unread-count, mark read, read-all), `Messages` (conversations list, start/get-or-create, conversation details, send message, mark read).

Empty controllers (no routes): `SkillsController`. (Project skills served via `GET /api/projects/skills`.)

## Database schema coverage (VERIFIED from entities)

Tables with API support: Universities, Departments, Roles, Users, UserRoles, StudentProfiles, StudentSkills, Notifications, Conversations, ConversationParticipants, Messages, Posts, PostComments, PostLikes, ContentReports, Complaints, ComplaintHistory, ComplaintResponses, MarketplaceCategories, MarketplaceListings, ListingImages, Skills, Projects, ProjectRequiredSkills, ProjectApplications, ProjectMembers, AuditLog.

Tables present but NOT exposed by current API routes: `PostAttachments`, `ComplaintAttachments`.

## Migration / data requirements

- `Posts.Category` is verified present in the development database (2026-12-13); the filtered index from `001_CommunityPostCategories.sql` is absent live. See `Database/Docs/MigrationLog.md`.
- Database setup is documented in `Database/README.md`: current baseline snapshot (`Database/Snapshots/CampusConnectDB_Current_2026-12-13.sql`) + seed (`Database/Seeds/ReferenceData.sql`) for fresh installs; original install script preserved at `Database/Source/CampusConnectDB_Original.sql`. The snapshot is content-verified against the live schema but has not yet been restore-tested on a fresh database.
