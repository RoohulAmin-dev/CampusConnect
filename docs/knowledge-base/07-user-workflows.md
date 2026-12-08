# 07. User Workflows

Role-specific workflows documented below. Each step references the actual endpoint or route. All API calls require a valid JWT except login/register. (VERIFIED from controllers, services, and Flutter router unless marked INFERRED.)

## Shared: authentication

1. Register: `POST /api/auth/register` (`universityCode`, `registrationNo`, `fullName`, `email`, `password`). Creates a `Pending` `Student` account.
2. Administrator approves: `PATCH /api/admin/registrations/{id}/approve` (Administrator only).
3. Login: `POST /api/auth/login` (`universityCode`, `email`, `password`). Only active + approved + supported-role accounts succeed. Returns JWT.
4. Client stores token + expiry in `flutter_secure_storage`; `SessionController` restores via `GET /api/users/me`. Expired/401 sessions are cleared; user must sign in again. No refresh token.
5. Sign-out: clears secure storage, redirects to `/auth/login`.

## Student workflows

### Community feed
- Browse: `GET /api/community/posts?category=...` (any authenticated). Categories: `Announcements`, `StudyGroups`, `CampusLife`. Scoped to the student's university; excludes deleted/hidden posts.
- Create post: `POST /api/community/posts` (`content` max 3000, `category`). Student only.
- Like/unlike: `PUT`/`DELETE /api/community/posts/{postId}/likes`. Student only.
- Comment: `GET` comments (`?skip=&take=`, take 1-100); `POST /api/community/posts/{postId}/comments` (`commentText` max 1000). Student only to create.
- Report: `POST /api/community/posts/{postId}/reports` (`reason` max 500). One report per user per post; duplicates conflict. No review workflow exists.

### Complaints (student)
- Submit: `POST /api/complaints` (`departmentID`, `title`, `description`, `category`). Department must be active and in the student's university. New status `Submitted`, priority `Normal`.
- View my complaints: `GET /api/complaints/my`.
- View details: `GET /api/complaints/{id}` (owner only). Includes status history and official responses.
- Categories: `Other`, `Administration`, `Hostel`, `Library`, `Classroom`, `Water`, `Electricity`, `IT`. Statuses: `Submitted`, `UnderReview`, `Assigned`, `InProgress`, `Resolved`, `Closed`.

### Marketplace (student)
- Browse: `GET /api/marketplace/listings?categoryId=&search=` (available, non-deleted, same university, active categories).
- View listing/images: `GET /api/marketplace/listings/{id}`, `GET /api/marketplace/listings/{id}/images`, image bytes at `/images/{imageId}`.
- Create: `POST /api/marketplace/listings` (`categoryID`, `title`, `description`, `price`, `itemCondition`). Status `Available`.
- Upload images: `POST /api/marketplace/listings/{id}/images` (multipart `File`, max 5 MiB, JPEG/PNG/WebP).
- Edit own: `PUT /api/marketplace/listings/{id}` (owner; removed listings cannot be edited).
- Update status: `PATCH /api/marketplace/listings/{id}/status` (`Available`, `Reserved`, `Sold`, `Removed`).
- My listings: `GET /api/marketplace/my-listings`.
- No purchase/payment/messaging.

### ProjectMates (student)
- Browse: `GET /api/projects?search=&skillId=` (status `Open`/`InProgress`, same university).
- Skills: `GET /api/projects/skills`.
- View details: `GET /api/projects/{id}` (required skills included).
- Create: `POST /api/projects` (`title`, `description`, `projectType`, `teamCapacity` 1-30, `requiredSkillIDs` max 50). Status `Open`.
- Apply: `POST /api/projects/{projectId}/applications` (optional `applicationMessage` max 1000). Not own project; unique per applicant/project; only `Open`/`InProgress`.
- My applications: `GET /api/projects/my-applications`.
- My teams: `GET /api/projects/my-teams`.
- View members: `GET /api/projects/{projectId}/members`.
- No application withdrawal; no project status management (Completed/Cancelled not settable via API).

### Profile / Settings (student)
- Profile: `GET /api/users/me` (read-only display).
- Settings: theme toggle (in-memory, not persisted), sign-out. No edit API.

## Department Representative workflows

- Requires an active, approved account with `DepartmentRepresentative` role and a non-null `departmentID`.
- Router redirects representatives from `/complaints` to `/complaints/department`.
- View department queue: `GET /api/complaints/department` (complaints in the rep's department).
- Update status: `PATCH /api/complaints/{id}/status` (`status`, optional `remarks` max 1000). Only own department's complaints. Unchanged status rejected. First transition to `Assigned` assigns the current rep if no assignee. Status history recorded.
- Add official response: `POST /api/complaints/{id}/responses` (`responseText` max 2000). Only own department's complaints.

## Administrator workflows

- First administrator provisioned via `dotnet run --project CampusConnect.API -- --provision-admin`, reading env vars `CAMPUSCONNECT_ADMIN_UNIVERSITY_CODE`, `CAMPUSCONNECT_ADMIN_REGISTRATION_NO`, `CAMPUSCONNECT_ADMIN_FULL_NAME`, `CAMPUSCONNECT_ADMIN_EMAIL`, `CAMPUSCONNECT_ADMIN_PASSWORD`. Creates the `Administrator` role if missing, then an active/approved Administrator account. Not a public route.
- Router sends administrators to `/admin`; they cannot access `/overview`.
- View pending registrations: `GET /api/admin/registrations/pending`.
- Approve: `PATCH /api/admin/registrations/{id}/approve` (sets `Approved`/active).
- Reject: `PATCH /api/admin/registrations/{id}/reject` (sets `Rejected`/inactive).
- Decision + audit-log write transactional. Missing user -> 404; non-pending -> 409.
- Broader administration, report moderation, content management not implemented.

## Cross-cutting authorization notes

- Flutter router performs UX redirection by role; ASP.NET Core `[Authorize]` / `[Authorize(Roles=...)]` enforces on the server. API is authoritative.
- All reads/writes are scoped to the user's university (via `university_code` JWT claim or `UniversityID`).
- Complaint representative actions are further scoped to the representative's department.
