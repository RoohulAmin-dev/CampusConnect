# 04. Database Schema

Database: SQL Server. Database name expected by scripts: `CampusConnectDB`. Connection string name read by the API: `ConnectionStrings:CampusConnectDb`. (VERIFIED from `Program.cs`, SQL script, HANDOVER.)

## Migration state (VERIFIED)

- No EF migration directory exists in the repository. The API does **not** auto-create or auto-migrate the database at startup.
- Initial database setup is in an external SQL file (`C:\Users\Rooh ul Amin\Downloads\CampusConnectDB (1).sql`) that is **not in this repository**. It specifies SQL Server 2016 or later.
- The only checked-in schema scripts are the uncommitted pair under `CampusConnect.API/Database/Scripts/`:
  - `001_CommunityPostCategories.sql` (forward): selects `CampusConnectDB`, guards on `dbo.Posts`, `dbo.PostLikes`, `dbo.PostComments`, `dbo.ContentReports` existence, adds nullable `Posts.Category nvarchar(20)`, creates filtered index `IX_Posts_PostType_Category_CreatedAt` on `(PostType, Category, CreatedAt DESC) WHERE IsDeleted=0 AND IsHidden=0`.
  - `001_CommunityPostCategories.rollback.sql`: drops that index only; intentionally leaves the nullable `Category` column.
- Neither script has been verified against or applied to a live database (UNKNOWN). A prior execution reportedly failed with "Required table dbo.Posts does not exist" (cause unconfirmed).
- `002_Messaging.sql` (forward) + `002_Messaging.rollback.sql` under `CampusConnect.API/Database/Scripts/`: creates `Conversations`, `ConversationParticipants`, and `Messages` in one transaction (rollback drops all three, destructively). Applied to the development database on 2026-12-13 and verified live; the current baseline is 29 tables. See `Database/Docs/MigrationLog.md` and `Database/Docs/CurrentState.md` for the authoritative current state.

## Tables (from the external initial-install script; listed in HANDOVER.md, not independently verified against a live DB)

`Universities`, `Departments`, `Roles`, `Users`, `UserRoles`, `StudentProfiles`, `Posts`, `PostComments`, `PostLikes`, `ContentReports`, `PostAttachments`, `Complaints`, `ComplaintHistory`, `ComplaintResponses`, `ComplaintAttachments`, `MarketplaceCategories`, `MarketplaceListings`, `ListingImages`, `Skills`, `StudentSkills`, `Projects`, `ProjectRequiredSkills`, `ProjectApplications`, `ProjectMembers`, `Notifications`, `AuditLogs`, `Conversations`, `ConversationParticipants`, `Messages` (last three from migration `002_Messaging`, 2026-12-13).

## Entity -> table mapping and key columns (VERIFIED from EF entities + `OnModelCreating`)

| Entity | Key columns (notable) | Relationships |
|---|---|---|
| `University` | `UniversityID`, `UniversityName`, `UniversityCode` (unique, max 30), `Address`, `City`, `IsActive` (default true), `CreatedAt` | owns `Departments`, `Users` |
| `Department` | `DepartmentID`, `UniversityID`, `DepartmentName` (max 120), `DepartmentCode` (max 30), `IsActive` (default true), `CreatedAt` | belongs to `University`; `IX_Departments_ID_University`, `UQ_Departments_University_Code` |
| `Role` | `RoleID`, `RoleName` (max 50, unique), `Description` (max 250) | `UserRoles` |
| `User` | `UserID`, `UniversityID` (required), `DepartmentID` (nullable), `RegistrationNo` (max 40), `FullName` (max 120), `Email` (max 150), `PasswordHash` (max 255), `PhoneNumber` (max 25), `ProfileImageUrl` (max 500), `AccountStatus` (max 20, default `Pending`), `IsActive` (default true), `CreatedAt`, `UpdatedAt` | `University`, `Department` (composite FK `DepartmentID`+`UniversityID`, optional), `UserRoles`, posts, complaints, listings, projects, etc. Indexes: `UQ_Users_ID_Department`, `UQ_Users_ID_University`, `UQ_Users_University_Email`, `UQ_Users_University_RegistrationNo`, `IX_Users_University_Department` |
| `UserRole` | `UserRoleID`, `UserID`, `RoleID`, `AssignedAt`, `AssignedBy` | `User`, `Role`; `UQ_UserRoles_User_Role` |
| `StudentProfile` | `UserID` (PK, never generated), `DegreeProgram` (max 120), `Semester`, `Bio` (max 1000), `GraduationYear`, `CreatedAt`, `UpdatedAt` | one-to-one `User` |
| `StudentSkill` | `StudentSkillID`, `UserID`, `SkillID`, `ProficiencyLevel` (max 15), `CreatedAt` | `User`, `Skill`; `UQ_StudentSkills_User_Skill` |
| `Skill` | `SkillID`, `SkillName` (max 80, unique), `IsActive` (default true) | `ProjectRequiredSkills`, `StudentSkills` |
| `Post` | `PostID`, `UserID`, `PostType` (max 20, default `Community`), `Title` (max 200), `Content` (max 3000), `Category` (max 20, nullable), `IsDeleted`, `IsHidden`, `CreatedAt`, `UpdatedAt` | `User`; `PostComments`, `PostLikes`, `ContentReports`, `PostAttachments`; `IX_Posts_CreatedAt` |
| `PostComment` | `CommentID`, `PostID`, `UserID`, `CommentText` (max 1000), `IsDeleted`, `CreatedAt`, `UpdatedAt` | `Post`, `User`; `IX_PostComments_Post_CreatedAt` |
| `PostLike` | `PostLikeID`, `PostID`, `UserID`, `CreatedAt` | `Post`, `User`; `UQ_PostLikes_Post_User`, `IX_PostLikes_PostID` |
| `PostAttachment` | `AttachmentID`, `PostID`, `FileUrl` (max 1000), `FileType` (max 50), `CreatedAt` | `Post` |
| `ContentReport` | `ReportID`, `PostID`, `ReportedByUserID`, `Reason` (max 500), `ReportStatus` (max 20, default `Pending`), `ReviewedByUserID`, `ReviewedAt`, `CreatedAt` | `Post`, `ReportedByUser`, `ReviewedByUser`; `UQ_ContentReports_Post_Reporter` |
| `Complaint` | `ComplaintID`, `UserID`, `DepartmentID`, `AssignedToUserID`, `Title` (max 200), `Description` (max 3000), `Category` (max 30), `Priority` (max 10, default `Normal`), `Status` (max 20, default `Submitted`), `ResolvedAt`, `ClosedAt`, `CreatedAt`, `UpdatedAt` | `User`, `Department`, assignee (`UserNavigation` by `UserID`); `ComplaintHistories`, `ComplaintResponses`, `ComplaintAttachments`; `IX_Complaints_Department_Status`, `IX_Complaints_User_CreatedAt` |
| `ComplaintHistory` | `HistoryID`, `ComplaintID`, `ChangedByUserID`, `PreviousStatus` (max 20), `NewStatus` (max 20), `Remarks` (max 1000), `ChangedAt` | `Complaint`, `ChangedByUser`; `IX_ComplaintHistory_Complaint_ChangedAt` |
| `ComplaintResponse` | `ResponseID`, `ComplaintID`, `UserID`, `ResponseText` (max 2000), `CreatedAt` | `Complaint`, `User` |
| `ComplaintAttachment` | `AttachmentID`, `ComplaintID`, `FileUrl` (max 1000), `FileType` (max 50), `CreatedAt` | `Complaint` |
| `MarketplaceCategory` | `CategoryID`, `CategoryName` (max 80, unique), `IsActive` (default true) | `MarketplaceListings`; `UQ_MarketplaceCategories_CategoryName` |
| `MarketplaceListing` | `ListingID`, `SellerUserID`, `CategoryID` (int), `Title` (max 150), `Description` (max 2000), `Price` (`decimal(12,2)`), `ItemCondition` (max 10), `ListingStatus` (max 10, default `Available`), `ContactPhone` (max 25), `IsDeleted`, `CreatedAt`, `UpdatedAt` | `SellerUser`, `Category`; `ListingImages`; `IX_MarketplaceListings_Category_Status` |
| `ListingImage` | `ImageID`, `ListingID`, `ImageUrl` (max 1000), `DisplayOrder` (short), `CreatedAt` | `Listing` |
| `Project` | `ProjectID`, `OwnerUserID`, `Title` (max 180), `Description` (max 3000), `ProjectType` (max 15), `TeamCapacity` (byte), `ProjectStatus` (max 15, default `Open`), `CreatedAt`, `UpdatedAt` | `OwnerUser`; `ProjectApplications`, `ProjectMembers`, `ProjectRequiredSkills`; `IX_Projects_Status_CreatedAt` |
| `ProjectRequiredSkill` | `ProjectRequiredSkillID`, `ProjectID`, `SkillID` (int) | `Project`, `Skill`; `UQ_ProjectRequiredSkills_Project_Skill` |
| `ProjectApplication` | `ApplicationID`, `ProjectID`, `ApplicantUserID`, `ApplicationMessage` (max 1000), `ApplicationStatus` (max 12, default `Pending`), `AppliedAt`, `ReviewedAt`, `ReviewedByUserID` | `Project`, `ApplicantUser`, `ReviewedByUser`; `IX_ProjectApplications_Project_Status`, `UQ_ProjectApplications_Project_Applicant` |
| `ProjectMember` | `ProjectMemberID`, `ProjectID`, `UserID`, `JoinedAt`, `MembershipRole` (max 10, default `Member`) | `Project`, `User`; `IX_ProjectMembers_ProjectID`, `UQ_ProjectMembers_Project_User` |
| `Notification` | `NotificationID`, `UserID`, `Title` (max 150), `Message` (max 1000), `NotificationType` (max 40), `ReferenceID`, `IsRead`, `CreatedAt` | `User`; `IX_Notifications_User_Read_CreatedAt` |
| `Conversation` | `ConversationID`, `Participant1UserID`, `Participant2UserID`, `UniversityID`, `CreatedAt`, `LastActivityAt` | `Participant1User`/`Participant2User` (composite FKs to `Users(UserID, UniversityID)`), `University`; `UQ_Conversations_Participants`, `CK_Conversations_Participants` (`Participant1UserID < Participant2UserID`) |
| `ConversationParticipant` | `ConversationParticipantID`, `ConversationID`, `UserID`, `LastReadMessageID` (default 0), `CreatedAt` | `Conversation`, `User`; `UQ_ConversationParticipants_Conversation_User`, `IX_ConversationParticipants_User_Conversation` |
| `Message` | `MessageID`, `ConversationID`, `SenderUserID`, `Content` (max 2000), `CreatedAt` | `Conversation`, `SenderUser`; `IX_Messages_Conversation_MessageID` |
| `AuditLog` | `AuditLogID`, `UserID`, `Action` (max 100), `EntityName` (max 100), `EntityID`, `OldValues`, `NewValues`, `IPAddress` (max 45), `CreatedAt` | `User`; `IX_AuditLogs_Entity` |

## Known schema/API differences (VERIFIED from entities vs. DTOs/controllers)

- `MarketplaceListings.ContactPhone` exists in SQL but is not exposed by the marketplace DTO/API.
- `Post.Attachments` (`PostAttachments`) exist in SQL but are not exposed by the community API.
- `ComplaintAttachments` store complaint evidence images (storage key in `FileUrl`, content type in `FileType`); exposed via the complaints evidence routes. No schema change was needed for that feature.
- `StudentSkills` table exists but no API exposes student skills.
- `Notifications` table + `Notification` entity exist but no notification API/controller routes.
- SQL permits `Withdrawn` application status and `Completed`/`Cancelled` project statuses; the API has no routes to set them or to withdraw an application.

## Verification status

- Table/column definitions above are VERIFIED from EF entity classes and `OnModelCreating` Fluent API configuration.
- Their presence in a live SQL Server database is UNKNOWN (initial-install script is external; not run against a live DB as part of this task).
- The `001_CommunityPostCategories` forward/rollback scripts are present but UNVERIFIED against a live database.
