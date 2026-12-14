# 03. Backend API

All paths are relative to the API origin. Protected endpoints require
`Authorization: Bearer <JWT>`. JSON uses ASP.NET Core web-default camelCase.
Role strings are exact: `Student`, `DepartmentRepresentative`, `Administrator`.
(All routes below VERIFIED from controller source.)

## Authentication and account

| Method | Path | Access | Summary |
|---|---|---|---|
| POST | `/api/auth/register` | Anonymous | Multipart form: `universityCode` (max 30), `registrationNo` (max 40, format `XXX-NUN-XXXX`), `fullName` (max 120), `email` (max 150, strict format: nonempty local part, dotted domain, suffix of 2+ letters), `password` (8-128), `departmentID` (required), optional `ProfileImage` file (JPEG/PNG/WebP, max 5 MB). Creates a `Student` account with `Pending` status; validates department belongs to university and is active. 201 returns `userID`, `universityCode`, `registrationNo`, `email`, `accountStatus`, `message`. Errors: 400 invalid registration number/email/profile image, 404 university/department unavailable, 409 duplicate email/registration no, 413 profile image too large, 500 student role missing. |
| POST | `/api/auth/login` | Anonymous | JSON: `universityCode`, `email`, `password`. 200 returns `accessToken`, `tokenType` (`Bearer`), `expiresAtUtc`, `user` (`userID`, `fullName`, `email`, `registrationNo`, `universityCode`, `departmentID`, nullable `profileImageUrl`, `roles`). 401 for pending/rejected accounts and invalid credentials. Only active + approved + supported role can log in. |
| GET | `/api/users/me` | Any authenticated | Returns `userID`, `fullName`, `email`, `registrationNo`, `universityCode`, nullable `departmentID`, nullable `profileImageUrl` (API path `/api/users/{userId}/profile-image` when an image exists, else null), `roles`. 404 if user not found. |
| PUT | `/api/users/me/profile` | Any authenticated | JSON: nullable `bio` (max 1000), `degreeProgram` (max 120), `semester` (1-12), `graduationYear` (2000-2100), `skillIDs` (optional; when present, replaces the caller's skill set; unknown/inactive IDs rejected). Updates only the caller's own editable profile fields (JWT identity; client cannot select another user). Creates a `StudentProfile` row if none exists. 200 returns the updated public profile. Errors: 400 validation/invalid skills, 404 user not found. |
| GET | `/api/users/{userId}/public-profile` | Any authenticated | Returns safe public fields only: `userID`, `fullName`, nullable `profileImageUrl` (API path), nullable `departmentName`, `universityName`, nullable `degreeProgram`, `semester`, `graduationYear`, `bio`, `skills` (names). Target must be approved, active, and in the caller's university; otherwise 404. Never exposes email, registration number, or phone. |
| POST | `/api/users/me/profile-image` | Any authenticated | Multipart form field `File`. Uploads or replaces the caller's own profile picture (JWT identity only). JPEG/PNG/WebP content validated server-side, max 5 MB. 200 returns the updated user profile. Errors: 400 invalid image/missing file, 404 user not found, 413 too large. |
| GET | `/api/users/{userId}/profile-image` | Any authenticated | Returns the user's profile image bytes (`image/jpeg|png|webp`). Restricted to users in the same university as the caller. 404 if the user, university, or image is not found. |

## Notifications

All require authentication; the recipient is always taken from the JWT (`NameIdentifier`), never from the client. Types are limited by the database check constraint (`Announcement`, `ComplaintUpdate`, `ProjectApplication`, `ProjectUpdate`, `Marketplace`, `General`); implemented events use `General` (account approval/rejection, and new-message alerts with title `New message` and `referenceID` = conversation ID), `ComplaintUpdate` (complaint status change/official response, `referenceID` = complaint ID), `ProjectApplication` (new application to the project owner and application accept/reject to the applicant, `referenceID` = project ID), and `ProjectUpdate` (existing team member notified when a new member joins their project, `referenceID` = project ID), and `Marketplace` (seller notified when their listing status actually changes via `PATCH /api/marketplace/listings/{id}/status`, `referenceID` = listing ID). Messages about a marketplace listing reuse the deduped `General` “New message” notification (no separate `Marketplace` notification is created for messages), and Marketplace has no favorites/likes/views engagement workflow to notify on. Notifications are created only after the triggering operation succeeds (status-unchanged/failed operations create none). New-message alerts are deduplicated: while an unread `New message` notification exists for the same recipient and conversation, further messages in that conversation create no additional notification.

| Method | Path | Summary |
|---|---|---|
| GET | `/api/notifications?skip=0&take=50` | Caller's notifications, newest first. `skip` ≥ 0, `take` 1–100 (400 otherwise). Returns `notificationID`, `title`, `message`, `notificationType`, nullable `referenceID`, `isRead`, `createdAt`. |
| GET | `/api/notifications/unread-count` | Returns `{ count }` for the caller. |
| PUT | `/api/notifications/{notificationId}/read` | Marks one of the caller's notifications read (idempotent). 200 returns the updated notification; 404 if not found or owned by another user. |
| PUT | `/api/notifications/read-all` | Marks all of the caller's notifications read. 200 returns `{ updatedCount }`. |

## Messages (one-to-one)

All require authentication; the acting user is always taken from the JWT. A conversation is a single pair of users from the same university (stored canonically with `Participant1UserID < Participant2UserID` plus composite FKs to `Users(UserID, UniversityID)`). Both participants must be approved and active to start a conversation and to send messages. Non-participants always receive 404 (existence is never disclosed).

| Method | Path | Summary |
|---|---|---|
| GET | `/api/messages/conversations` | Caller's conversations, newest activity first. Each item: `conversationID`, `otherUserID`, `otherFullName`, `otherProfileImageUrl` (API path or null), `lastMessagePreview` (first 100 chars or null), `lastActivityAt`, `unreadCount`. |
| POST | `/api/messages/conversations` | Body: `{ otherUserID }`. Retrieve-or-create: 201 with the new conversation, or 200 with the existing one (either direction returns the same conversation). Self-conversation, unavailable target, or invalid body -> 400; caller not approved/active -> 403; missing or different-university target -> 404. Returns conversation details (latest 50 messages, oldest-to-newest). |
| GET | `/api/messages/conversations/{conversationId}?skip=0&take=50` | Conversation details for a participant: other-user fields, `lastActivityAt`, `unreadCount`, and one page of `messages` (`messageID`, `conversationID`, `senderUserID`, `content`, `createdAt`) in chronological order. `skip` ≥ 0, `take` 1–100 (400 otherwise); clients infer more history when a page returns exactly `take` items. Does **not** mark the conversation read. 404 for non-participants. |
| POST | `/api/messages/conversations/{conversationId}/messages` | Body: `{ content }` (trimmed server-side, 1–2000 chars after trim). 201 returns the created message. Empty/over-length -> 400; sender not approved/active -> 403; either participant unavailable -> 400; non-participant -> 404. Updates `LastActivityAt` and notifies the other participant (deduplicated, see Notifications). |
| PUT | `/api/messages/conversations/{conversationId}/read` | Marks the conversation read for the caller up to the latest message. 200 returns `{ conversationID, unreadCount }` (0 after marking). 404 for non-participants. |

Unread counts are computed from `ConversationParticipants.LastReadMessageID` (messages with a higher `MessageID` are unread), never from timestamps. Requires migration `002_Messaging` (see `Database/Docs/MigrationLog.md`).

## Administrator registration approval

All three require the `Administrator` role.

| Method | Path | Summary |
|---|---|---|
| GET | `/api/admin/registrations/pending` | No body. Returns pending student registrations: `userID`, `fullName`, `email`, `registrationNo`, `universityCode`, nullable `departmentName`, `createdAt`. |
| PATCH | `/api/admin/registrations/{id}/approve` | No body. Approves only a currently pending student. Returns `userID`, `accountStatus`, `isActive`, `updatedAt`. |
| PATCH | `/api/admin/registrations/{id}/reject` | No body. Rejects a pending student and deactivates. Same decision fields. |
| POST | `/api/admin/representatives` | Body: `userID`, `departmentID`. Assigns an approved active Student as a DepartmentRepresentative for the department. Returns `userID`, `roleName`, `departmentID`, `departmentName`, `updatedAt`. Error statuses: 404 user/department not found, 400 inactive department/mismatch/unapproved/not student role, 409 already representative. |

Behavior: missing user -> 404; decision on non-pending registration -> 409; approval sets `Approved`/active; rejection sets `Rejected`/inactive. Decision + audit-log write are transactional. First admin is provisioned via `dotnet run -- --provision-admin` (CLI), not a public route. (VERIFIED from `AdministratorApprovalService`, `AdministratorProvisioner`.)

## Community

All routes require authentication (`[Authorize]` on controller). Write routes require `Student`.

| Method | Path | Summary |
|---|---|---|
| GET | `/api/community/posts?category=...` | Optional `category`: `Announcements`, `StudyGroups`, `CampusLife`. Returns post `id`, nullable `title`/`category`, `content`, `authorName`, `createdAt`, `likeCount`, `commentCount`, `isLikedByCurrentUser`, `authorUserID`, nullable `imageUrl` (API path or null). Scoped to the user's university; excludes deleted/hidden posts. |
| POST | `/api/community/posts` | Student. JSON: `content` (max 3000), `category` (required regex `Announcements\|StudyGroups\|CampusLife`, default `CampusLife`). Returns created post. 201. |
| POST | `/api/community/posts/{postId}/image` | Student (post owner only). Multipart `File`: one optional JPEG/PNG/WebP image ≤ 5 MB, structurally validated; replaces any previous post image. Returns the updated post. 400 invalid/missing image, 404 post not found/not owned, 413 too large. Requires migration `003_PostImages` (`Posts.ImageUrl`). |
| GET | `/api/community/posts/{postId}/image` | Any authenticated. Returns the post image bytes (`image/jpeg|png|webp`). Same-university, visible Community posts only; 404 otherwise or when the post has no image. |
| PUT | `/api/community/posts/{postId}/likes` | Student; no body. Sets current user's like. Returns `postID`, `likeCount`, `commentCount`, `isLikedByCurrentUser`. Serializable transaction. |
| DELETE | `/api/community/posts/{postId}/likes` | Student; no body. Removes like. Same response shape. |
| GET | `/api/community/posts/{postId}/comments?skip=0&take=50` | Any authenticated. `take` 1-100. Returns comment `id`, `authorName`, `commentText`, `createdAt`, `updatedAt`. |
| POST | `/api/community/posts/{postId}/comments` | Student. JSON: `commentText` (max 1000). Returns created comment. 201. |
| POST | `/api/community/posts/{postId}/reports` | Student. JSON: `reason` (max 500). 202 accepted. A user can report a post once; duplicate -> 409. No report-review/moderation API exists. |

Supported categories: `Announcements`, `StudyGroups`, `CampusLife` (`CommunityPostCategories`). The `Category` column on `Posts` is nullable and added by the `001_CommunityPostCategories.sql` migration; legacy posts without a category stay visible in the unfiltered feed but won't match a category filter. (VERIFIED from `CommunityController`, `CommunityService`, `CommunityPostCategories`, SQL script.)

## Complaints

Student routes: `[Authorize(Roles = "Student")]` on `ComplaintsController`. Representative routes: `[Authorize(Roles = "DepartmentRepresentative")]` on `ComplaintRepresentativesController`. Both share route prefix `/api/complaints`.

| Method | Path | Access | Summary |
|---|---|---|---|
| POST | `/api/complaints` | Student | JSON: `departmentID`, `title` (max 200), `description` (max 3000), `category`. New complaint `Submitted`/`Normal`. Returns `complaintID`, `departmentID`, `departmentName`, `title`, `description`, `category`, `priority`, `status`, `createdAt`. |
| GET | `/api/complaints/my` | Student | Returns current student's complaint summaries. |
| GET | `/api/complaints/{id}` | Student owner | Returns `ComplaintDetailsDto`: complaint fields, `departmentName`, `createdAt`/`updatedAt`, `statusHistory` (list), `officialResponses` (list), `attachments` (list of `attachmentID`, `imageUrl`, `fileType`, `createdAt` for evidence images). Scoped by `university_code` claim. |
| GET | `/api/complaints/department` | DepartmentRep | Returns complaints in the rep's department: `complaintID`, `studentName`, `title`, `description`, `category`, `priority`, `status`, `createdAt`, `attachments` (evidence list as above). Requires active, approved user with `DepartmentRepresentative` role and non-null `departmentID`. |
| PATCH | `/api/complaints/{id}/status` | DepartmentRep (own dept) | JSON: `status`, optional `remarks` (max 1000). Returns `complaintID`, `previousStatus`, `status`, `assignedToUserID`, `updatedAt`. Unchanged status -> 400. First transition to `Assigned` assigns the current rep if no assignee. Status history recorded. |
| POST | `/api/complaints/{id}/responses` | DepartmentRep (own dept) | JSON: `responseText` (max 2000). Returns `responseID`, `complaintID`, `responseText`, `representativeName`, `createdAt`. 201. |
| POST | `/api/complaints/{id}/evidence-image` | Student owner | Multipart `File`: optional evidence image (JPEG/PNG/WebP, max 5 MB, structurally validated). Returns `ComplaintAttachmentDto` (`attachmentID`, `imageUrl`, `fileType`, `createdAt`). 201; 404 if the complaint is missing or not owned by the caller; 413 if over 5 MB; 400 for invalid image content. |
| GET | `/api/complaints/{id}/evidence-images/{attachmentId}` | Student owner or DepartmentRep of the complaint's department | Returns the evidence image bytes (`image/jpeg`/`image/png`/`image/webp`). 404 for anyone else, including cross-university users. |

Allowed categories: `Other`, `Administration`, `Hostel`, `Library`, `Classroom`, `Water`, `Electricity`, `IT`. Allowed statuses: `Submitted`, `UnderReview`, `Assigned`, `InProgress`, `Resolved`, `Closed`. Department must be active and in the student's university. Evidence images are stored on the API host disk under `App_Data/ComplaintEvidence` (storage keys `complaint-evidence/<guid>.<ext>` in `ComplaintAttachments.FileUrl`, content type in `FileType`); the JSON submit route is unchanged (text-only), and evidence is attached afterwards via the multipart route above. No schema change was required (the `ComplaintAttachments` table already existed). (VERIFIED from `ComplaintService`, `ComplaintsController`, `ComplaintRepresentativesController`, `ComplaintEvidenceController`.)

## Marketplace

All routes require authentication. Creation/edit/status/image-upload and `my-listings` require `Student`; owner-only checks apply to modifications.

| Method | Path | Summary |
|---|---|---|
| GET | `/api/marketplace/categories` | Returns active `categoryID`, `categoryName`. |
| GET | `/api/marketplace/listings?categoryId=&search=` | Optional filters. Returns visible available non-deleted listings in active categories, same university: `listingID`, `categoryID`, `title`, `description`, `price`, `itemCondition`, `categoryName`, `sellerName`, `createdAt`, `updatedAt`. Search max 100 chars. |
| GET | `/api/marketplace/listings/{id}` | Same shape for one visible available listing. |
| GET | `/api/marketplace/my-listings` | Student. Own listings: `listingID`, `title`, `price`, `itemCondition`, `categoryName`, `listingStatus`, `createdAt`, nullable `primaryImageUrl`. |
| POST | `/api/marketplace/listings` | Student. JSON: `categoryID`, `title` (1-150), `description` (max 2000), `price` (0.01-9999999999.99), `itemCondition`. New status `Available`. 201. |
| PUT | `/api/marketplace/listings/{id}` | Student owner. Same fields as create. Removed listings cannot be edited (409). |
| PATCH | `/api/marketplace/listings/{id}/status` | Student owner. JSON: `listingStatus`. |
| GET | `/api/marketplace/listings/{id}/images` | Returns `imageID`, `imageUrl`, `displayOrder`, `createdAt`. |
| GET | `/api/marketplace/listings/{id}/images/{imageId}` | Returns image bytes (`image/jpeg`, `image/png`, `image/webp`). |
| POST | `/api/marketplace/listings/{id}/images` | Student owner. Multipart field `File`. Max 5 MiB; JPEG/PNG/WebP. Stored under `App_Data/MarketplaceImages/`. Returns `imageID`, `imageUrl`, `displayOrder`, `createdAt`. 201. |

Conditions: `New`, `LikeNew`, `Good`, `Fair`, `Poor`. Statuses: `Available`, `Reserved`, `Sold`, `Removed`. Price fits `decimal(12,2)`. `ContactPhone` column exists in SQL (`MarketplaceListings`) but is NOT exposed by the current listing DTO/API. Images are local-disk only; shared/replicated storage not verified. No checkout/payment/messaging. (VERIFIED from `MarketplaceController`, `MarketplaceService`, `MarketplaceListing` entity.)

## ProjectMates

All routes require authentication. Project creation, applications, my-applications, my-teams require `Student`. Application-list and accept/reject are authenticated then service-restricted to the project creator.

| Method | Path | Summary |
|---|---|---|
| GET | `/api/projects/skills` | Active `skillID`, `skillName`. |
| GET | `/api/projects?search=&skillId=` | Same-university projects with status `Open` or `InProgress`. Fields: `projectID`, `title`, `description`, `projectType`, `teamCapacity`, `projectStatus`, `creatorName`, `requiredSkills`, `createdAt`, `updatedAt`. Search max 100 chars. |
| POST | `/api/projects` | Student. JSON: `title` (1-180), `description` (1-3000), `projectType`, `teamCapacity` (1-30), `requiredSkillIDs` (max 50 distinct, active). New status `Open`. 201. |
| GET | `/api/projects/{id}` | Project details + required skills for same-university project. |
| POST | `/api/projects/{projectId}/applications` | Student. JSON: optional `applicationMessage` (max 1000). Returns `applicationID`, `projectID`, `projectTitle`, `projectCreatorName`, `applicationMessage`, `applicationStatus`, `appliedAt`. 201. |
| GET | `/api/projects/my-applications` | Student. Current user's applications. |
| GET | `/api/projects/{projectId}/applications` | Project creator. Applicants + details/status. |
| PATCH | `/api/projects/{projectId}/applications/{applicationId}/accept` | Project creator; no body. Accepts pending application, adds team member transactionally (serializable, UPDLOCK/HOLDLOCK). |
| PATCH | `/api/projects/{projectId}/applications/{applicationId}/reject` | Project creator; no body. Rejects pending application. |
| GET | `/api/projects/{projectId}/members` | Authenticated same-university user. Member `userID`, `fullName`, `departmentName`, `joinedAt`, `isProjectCreator`. |
| GET | `/api/projects/my-teams` | Student. Teams the user belongs to (owner or member). |

Project types: `Academic`, `Personal`, `Research`, `Startup`. Applications only for `Open`/`InProgress`, not own project, unique per applicant/project. Accept/reject only `Pending`. Acceptance checks team capacity in a serializable transaction. DB also permits `Completed`/`Cancelled` project states and `Withdrawn` applications, but the API has no routes to set them or withdraw. (VERIFIED from `ProjectsController`, `ProjectService`.)

## Empty / unimplemented backend pieces (VERIFIED)

- `NotificationsController.cs`: empty file (0 lines). No notification endpoints registered.
- `SkillsController.cs`: empty file (0 lines). Project skills are served from `GET /api/projects/skills` via `ProjectService`.
- `NotificationService.cs`: empty file. `Notifications` table + `Notifications` DbSet exist but the service is not registered in `Program.cs` and no controller routes exist.
- `DTOs/Notifications/`: empty folder.
- `Services/Interfaces/`: empty folder.
- `Helpers/CurrentUser.cs`: empty file.

## Authorization requirements summary (VERIFIED)

- Anonymous: `POST /api/auth/register`, `POST /api/auth/login`, `GET /api/departments`.
- Any authenticated: `GET /api/users/me`, `GET /api/community/posts`, `GET /api/community/posts/{id}/comments`, `GET /api/marketplace/*` (browse/images), `GET /api/projects/*` (browse/skills/details/members).
- Student: community writes (`POST posts`, `PUT/DELETE likes`, `POST comments`, `POST reports`), all complaint student routes, all marketplace write routes, all project write routes + `my-applications`/`my-teams`.
- DepartmentRepresentative: `GET /api/complaints/department`, `PATCH /api/complaints/{id}/status`, `POST /api/complaints/{id}/responses`, `GET /api/complaints/{id}/evidence-images/{attachmentId}` (restricted to own department).
- Administrator: `GET/PATCH /api/admin/registrations/*`, `POST /api/admin/representatives`.

## Unknowns

- Live base URL / origin in production (UNKNOWN).
- Whether Swagger is reachable in a deployed environment (Swagger is Development-only; production behavior UNKNOWN).
