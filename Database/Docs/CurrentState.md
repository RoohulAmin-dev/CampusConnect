# Current Database State — CampusConnectDB (verified 2026-12-14, after migrations 002 and 003)

Read-only catalog extraction (`INFORMATION_SCHEMA` + `sys.*`) of the development
database, compared against `Database/Source/CampusConnectDB_Original.sql`,
`CampusConnect.API/Database/Scripts/001_CommunityPostCategories.sql`, and the
EF Core model (`CampusConnectDbContext` + `.Custom.cs`).

## Schema inventory (live)

- **Tables:** 29 user tables — AuditLogs, ComplaintAttachments, ComplaintHistory,
  ComplaintResponses, Complaints, ContentReports, ConversationParticipants,
  Conversations, Departments, ListingImages,
  MarketplaceCategories, MarketplaceListings, Messages, Notifications, PostAttachments,
  PostComments, PostLikes, Posts, ProjectApplications, ProjectMembers,
  ProjectRequiredSkills, Projects, Roles, Skills, StudentProfiles,
  StudentSkills, Universities, UserRoles, Users. (The last three messaging tables
  were added by migration `002_Messaging` on 2026-12-13; the preceding 26-table
  inventory below is otherwise unchanged.)
- **Programmability objects:** none. No views, stored procedures, functions,
  triggers or sequences in `dbo` (3 internal service queues exist as system objects).
- **Columns:** 192 total (191 at the 002 baseline plus `Posts.ImageUrl` from migration `003`). `IDENTITY(1,1)` on 28 PKs (all except
  `StudentProfiles.UserID`, a shared PK/FK).
- **Primary keys:** 29, all single-column clustered `PK_<Table>`.
- **Foreign keys:** 46, all `NO_ACTION` on DELETE/UPDATE, including the two
  original composite keys `FK_Users_Department_University`
  `(DepartmentID, UniversityID) → Departments(DepartmentID, UniversityID)` and
  `FK_Complaints_Assignee_Department`
  `(AssignedToUserID, DepartmentID) → Users(UserID, DepartmentID)`, plus the
  migration-002 composites `FK_Conversations_Participant1_Users` and
  `FK_Conversations_Participant2_Users`
  `(ParticipantXUserID, UniversityID) → Users(UserID, UniversityID)`.
- **Unique constraints:** 19 — the original 17 (`UQ_Users_University_Email`,
  `UQ_Users_University_RegistrationNo`, `UQ_Users_ID_University`,
  `UQ_Users_ID_Department`, `UQ_Departments_University_Code`,
  `UQ_Departments_ID_University`, `UQ_Universities_UniversityCode`,
  `UQ_Roles_RoleName`, `UQ_UserRoles_User_Role`, `UQ_StudentSkills_User_Skill`,
  `UQ_Skills_SkillName`, `UQ_PostLikes_Post_User`,
  `UQ_ContentReports_Post_Reporter`, `UQ_MarketplaceCategories_CategoryName`,
  `UQ_ProjectApplications_Project_Applicant`,
  `UQ_ProjectRequiredSkills_Project_Skill`, `UQ_ProjectMembers_Project_User`)
  plus `UQ_Conversations_Participants` and
  `UQ_ConversationParticipants_Conversation_User` (migration `002`).
- **Check constraints:** 33, matching the original script's row/column definitions
  (status enums, non-empty text, ranges, timestamp ordering) plus
  `CK_Conversations_Participants (Participant1UserID < Participant2UserID)`.
- **Defaults:** 47 `DF_*` constraints (timestamps `sysutcdatetime()`, flag and
  status defaults), matching the original script plus the five migration-002
  defaults (timestamps, `DF_Conversations_*`, `DF_ConversationParticipants_CreatedAt`,
  `DF_ConversationParticipants_LastReadMessageID` default 0, `DF_Messages_CreatedAt`).
- **Indexes:** 15 non-unique indexes (original 13 plus
  `IX_ConversationParticipants_User_Conversation` and
  `IX_Messages_Conversation_MessageID`). `INCLUDE` columns:
  `IX_Posts_CreatedAt (UserID, PostType, IsHidden, IsDeleted)` and
  `IX_MarketplaceListings_Category_Status (Title, Price, SellerUserID, IsDeleted)`.
  Descending keys on the `CreatedAt` tails of `IX_Posts_CreatedAt`,
  `IX_Complaints_User_CreatedAt`, `IX_Complaints_Department_Status`,
  `IX_MarketplaceListings_Category_Status`, `IX_Notifications_User_Read_CreatedAt`,
  `IX_Projects_Status_CreatedAt`, `IX_AuditLogs_Entity`. **No filtered indexes.**
- **EF-vs-database notes (unchanged from prior audits):** the
  `Complaints.AssignedToUserID` navigation is mapped single-column in EF while the
  database enforces the composite FK; `UQ_Users_ID_Department` is mapped as a
  unique index rather than an alternate key; check constraints are database-only.
  `Users.DepartmentID` is nullable in the database and in the effective EF model
  (Custom partial overrides the scaffolded required setting).

## Reference data (verified)

| Table | Rows | Verified content |
|-------|------|------------------|
| Universities | 1 | ID 1, `NU-NOW`, Northern University, Nowshera / Nowshera, active |
| Roles | 3 | 1 Student, 2 Administrator, 3 DepartmentRepresentative (with descriptions) |
| Departments | 8 | CS, ENG, MGT, LAW (original) + MED, BBA, ELIT, MATH (see below), all active |
| MarketplaceCategories | 7 | Books, Electronics, Accessories, Clothing, Hostel Items, Stationery, Other |
| Skills | 10 | C#, Flutter, Python, Java, React, SQL Server, UI/UX Design, Machine Learning, Cybersecurity, HTML/CSS/JavaScript |

Department usage at verification: CS 2 users/2 complaints, ENG 0/0, MGT 0/0,
LAW 2/3, MED 2/1, BBA 0/0, ELIT 1/0, MATH 0/0. Totals: 14 users (7 with a
department), 6 complaints. No user or business records were exported for this audit.

## Differences from the original script (exact list)

1. **`Posts.Category` column** — `nvarchar(20) NULL` exists live; absent from the
   original script. This is the `001_CommunityPostCategories` column step.
2. **`IX_Posts_PostType_Category_CreatedAt`** — defined by migration `001`, absent
   both live and in the original script. (Its absence live is therefore *not* a
   difference from the original; the unknown is its post-`001` history.)
3. **Four additional departments** — MED (5), BBA (6), ELIT (7), MATH (8) exist
   live; the original script seeds only CS/ENG/MGT/LAW. Provenance unknown; MED
   and ELIT carry live user/complaint references.
4. **Three messaging tables** — `Conversations`, `ConversationParticipants`,
   `Messages` added by migration `002_Messaging` (2026-12-13), documented in
   `Docs/MigrationLog.md`. Unrelated to item 3.
5. **Migration `003_PostImages` applied** — nullable `Posts.ImageUrl`
   `NVARCHAR(500)` (post image storage key) added 2026-12-13 and verified live
   (192 columns total); the snapshot baseline includes it and matches the live
   database. See `Docs/MigrationLog.md`.

**Nothing else differs from the 26-table state above.** All other tables, columns, types, nullability, identity
settings, PKs, FKs (including both original composites), unique/check/default constraints
and indexes match the original script exactly. The current baseline capturing
this state is `Database/Snapshots/CampusConnectDB_Current_2026-12-13.sql` with
`Database/Seeds/ReferenceData.sql`; see `Database/Docs/MigrationLog.md` for the
history and its explicit unknowns.
