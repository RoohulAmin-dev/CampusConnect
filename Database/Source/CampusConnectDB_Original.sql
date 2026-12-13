/*
    CampusConnectDB.sql
    Target: Microsoft SQL Server 2016+ (tested design uses standard T-SQL)
    Purpose: Initial relational database for the CampusConnect MVP.

    IMPORTANT:
    - Review the seed department names before running.
    - Run this script in SSMS using a login allowed to create databases.
    - This is an initial-install script. It creates a new database and tables;
      it is not a migration script for an existing CampusConnect database.
    - Store uploaded files in file/object storage; store only their URLs/keys here.
*/

USE master;
GO

IF DB_ID(N'CampusConnectDB') IS NULL
BEGIN
    CREATE DATABASE CampusConnectDB;
END;
GO

USE CampusConnectDB;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* =========================================================
   1. CORE / IDENTITY TABLES
   ========================================================= */

CREATE TABLE dbo.Universities
(
    UniversityID       BIGINT IDENTITY(1,1) NOT NULL,
    UniversityName     NVARCHAR(150) NOT NULL,
    UniversityCode     NVARCHAR(30) NOT NULL,
    Address            NVARCHAR(250) NULL,
    City               NVARCHAR(100) NULL,
    IsActive           BIT NOT NULL CONSTRAINT DF_Universities_IsActive DEFAULT (1),
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_Universities_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_Universities PRIMARY KEY (UniversityID),
    CONSTRAINT UQ_Universities_UniversityCode UNIQUE (UniversityCode)
);
GO

CREATE TABLE dbo.Departments
(
    DepartmentID       BIGINT IDENTITY(1,1) NOT NULL,
    UniversityID       BIGINT NOT NULL,
    DepartmentName     NVARCHAR(120) NOT NULL,
    DepartmentCode     NVARCHAR(30) NOT NULL,
    IsActive           BIT NOT NULL CONSTRAINT DF_Departments_IsActive DEFAULT (1),
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_Departments_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_Departments PRIMARY KEY (DepartmentID),
    CONSTRAINT FK_Departments_Universities
        FOREIGN KEY (UniversityID) REFERENCES dbo.Universities(UniversityID),
    CONSTRAINT UQ_Departments_University_Code UNIQUE (UniversityID, DepartmentCode),
    CONSTRAINT UQ_Departments_ID_University UNIQUE (DepartmentID, UniversityID)
);
GO

CREATE TABLE dbo.Roles
(
    RoleID             INT IDENTITY(1,1) NOT NULL,
    RoleName           NVARCHAR(50) NOT NULL,
    Description        NVARCHAR(250) NULL,
    CONSTRAINT PK_Roles PRIMARY KEY (RoleID),
    CONSTRAINT UQ_Roles_RoleName UNIQUE (RoleName)
);
GO

CREATE TABLE dbo.Users
(
    UserID             BIGINT IDENTITY(1,1) NOT NULL,
    UniversityID       BIGINT NOT NULL,
    DepartmentID       BIGINT NULL,
    RegistrationNo     NVARCHAR(40) NOT NULL,
    FullName           NVARCHAR(120) NOT NULL,
    Email              NVARCHAR(150) NOT NULL,
    PasswordHash       NVARCHAR(255) NOT NULL,
    PhoneNumber        NVARCHAR(25) NULL,
    ProfileImageUrl    NVARCHAR(500) NULL,
    AccountStatus      NVARCHAR(20) NOT NULL CONSTRAINT DF_Users_AccountStatus DEFAULT (N'Pending'),
    IsActive           BIT NOT NULL CONSTRAINT DF_Users_IsActive DEFAULT (1),
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT (SYSUTCDATETIME()),
    UpdatedAt          DATETIME2(0) NULL,
    CONSTRAINT PK_Users PRIMARY KEY (UserID),
    CONSTRAINT FK_Users_Universities
        FOREIGN KEY (UniversityID) REFERENCES dbo.Universities(UniversityID),
    CONSTRAINT FK_Users_Department_University
        FOREIGN KEY (DepartmentID, UniversityID)
        REFERENCES dbo.Departments(DepartmentID, UniversityID),
    CONSTRAINT UQ_Users_University_RegistrationNo UNIQUE (UniversityID, RegistrationNo),
    CONSTRAINT UQ_Users_University_Email UNIQUE (UniversityID, Email),
    CONSTRAINT UQ_Users_ID_Department UNIQUE (UserID, DepartmentID),
    CONSTRAINT UQ_Users_ID_University UNIQUE (UserID, UniversityID),
    CONSTRAINT CK_Users_AccountStatus
        CHECK (AccountStatus IN (N'Pending', N'Approved', N'Rejected', N'Suspended'))
);
GO

CREATE TABLE dbo.UserRoles
(
    UserRoleID         BIGINT IDENTITY(1,1) NOT NULL,
    UserID             BIGINT NOT NULL,
    RoleID             INT NOT NULL,
    AssignedAt         DATETIME2(0) NOT NULL CONSTRAINT DF_UserRoles_AssignedAt DEFAULT (SYSUTCDATETIME()),
    AssignedBy         BIGINT NULL,
    CONSTRAINT PK_UserRoles PRIMARY KEY (UserRoleID),
    CONSTRAINT FK_UserRoles_Users
        FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT FK_UserRoles_Roles
        FOREIGN KEY (RoleID) REFERENCES dbo.Roles(RoleID),
    CONSTRAINT FK_UserRoles_AssignedBy
        FOREIGN KEY (AssignedBy) REFERENCES dbo.Users(UserID),
    CONSTRAINT UQ_UserRoles_User_Role UNIQUE (UserID, RoleID)
);
GO

CREATE TABLE dbo.StudentProfiles
(
    UserID             BIGINT NOT NULL,
    DegreeProgram      NVARCHAR(120) NULL,
    Semester           TINYINT NULL,
    Bio                NVARCHAR(1000) NULL,
    GraduationYear     SMALLINT NULL,
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_StudentProfiles_CreatedAt DEFAULT (SYSUTCDATETIME()),
    UpdatedAt          DATETIME2(0) NULL,
    CONSTRAINT PK_StudentProfiles PRIMARY KEY (UserID),
    CONSTRAINT FK_StudentProfiles_Users
        FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT CK_StudentProfiles_Semester
        CHECK (Semester IS NULL OR Semester BETWEEN 1 AND 8),
    CONSTRAINT CK_StudentProfiles_GraduationYear
        CHECK (GraduationYear IS NULL OR GraduationYear BETWEEN 2000 AND 2100)
);
GO

/* =========================================================
   2. COMMUNITY
   ========================================================= */

CREATE TABLE dbo.Posts
(
    PostID             BIGINT IDENTITY(1,1) NOT NULL,
    UserID             BIGINT NOT NULL,
    PostType           NVARCHAR(20) NOT NULL CONSTRAINT DF_Posts_PostType DEFAULT (N'Community'),
    Title              NVARCHAR(200) NULL,
    Content            NVARCHAR(3000) NOT NULL,
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_Posts_CreatedAt DEFAULT (SYSUTCDATETIME()),
    UpdatedAt          DATETIME2(0) NULL,
    IsDeleted          BIT NOT NULL CONSTRAINT DF_Posts_IsDeleted DEFAULT (0),
    IsHidden           BIT NOT NULL CONSTRAINT DF_Posts_IsHidden DEFAULT (0),
    CONSTRAINT PK_Posts PRIMARY KEY (PostID),
    CONSTRAINT FK_Posts_Users FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT CK_Posts_PostType CHECK (PostType IN (N'Community', N'Announcement')),
    CONSTRAINT CK_Posts_Content CHECK (LEN(LTRIM(RTRIM(Content))) > 0)
);
GO

CREATE TABLE dbo.PostComments
(
    CommentID          BIGINT IDENTITY(1,1) NOT NULL,
    PostID             BIGINT NOT NULL,
    UserID             BIGINT NOT NULL,
    CommentText        NVARCHAR(1000) NOT NULL,
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_PostComments_CreatedAt DEFAULT (SYSUTCDATETIME()),
    UpdatedAt          DATETIME2(0) NULL,
    IsDeleted          BIT NOT NULL CONSTRAINT DF_PostComments_IsDeleted DEFAULT (0),
    CONSTRAINT PK_PostComments PRIMARY KEY (CommentID),
    CONSTRAINT FK_PostComments_Posts FOREIGN KEY (PostID) REFERENCES dbo.Posts(PostID),
    CONSTRAINT FK_PostComments_Users FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT CK_PostComments_Text CHECK (LEN(LTRIM(RTRIM(CommentText))) > 0)
);
GO

CREATE TABLE dbo.PostLikes
(
    PostLikeID         BIGINT IDENTITY(1,1) NOT NULL,
    PostID             BIGINT NOT NULL,
    UserID             BIGINT NOT NULL,
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_PostLikes_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_PostLikes PRIMARY KEY (PostLikeID),
    CONSTRAINT FK_PostLikes_Posts FOREIGN KEY (PostID) REFERENCES dbo.Posts(PostID),
    CONSTRAINT FK_PostLikes_Users FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT UQ_PostLikes_Post_User UNIQUE (PostID, UserID)
);
GO

CREATE TABLE dbo.ContentReports
(
    ReportID           BIGINT IDENTITY(1,1) NOT NULL,
    PostID             BIGINT NOT NULL,
    ReportedByUserID   BIGINT NOT NULL,
    Reason             NVARCHAR(500) NOT NULL,
    ReportStatus       NVARCHAR(20) NOT NULL CONSTRAINT DF_ContentReports_Status DEFAULT (N'Pending'),
    ReviewedByUserID   BIGINT NULL,
    ReviewedAt         DATETIME2(0) NULL,
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_ContentReports_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_ContentReports PRIMARY KEY (ReportID),
    CONSTRAINT FK_ContentReports_Posts FOREIGN KEY (PostID) REFERENCES dbo.Posts(PostID),
    CONSTRAINT FK_ContentReports_Reporter FOREIGN KEY (ReportedByUserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT FK_ContentReports_Reviewer FOREIGN KEY (ReviewedByUserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT UQ_ContentReports_Post_Reporter UNIQUE (PostID, ReportedByUserID),
    CONSTRAINT CK_ContentReports_Status
        CHECK (ReportStatus IN (N'Pending', N'Reviewed', N'Dismissed', N'ActionTaken')),
    CONSTRAINT CK_ContentReports_Reason CHECK (LEN(LTRIM(RTRIM(Reason))) > 0)
);
GO

CREATE TABLE dbo.PostAttachments
(
    AttachmentID       BIGINT IDENTITY(1,1) NOT NULL,
    PostID             BIGINT NOT NULL,
    FileUrl            NVARCHAR(1000) NOT NULL,
    FileType           NVARCHAR(50) NULL,
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_PostAttachments_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_PostAttachments PRIMARY KEY (AttachmentID),
    CONSTRAINT FK_PostAttachments_Posts FOREIGN KEY (PostID) REFERENCES dbo.Posts(PostID)
);
GO

/* =========================================================
   3. COMPLAINT MANAGEMENT
   ========================================================= */

CREATE TABLE dbo.Complaints
(
    ComplaintID        BIGINT IDENTITY(1,1) NOT NULL,
    UserID             BIGINT NOT NULL,
    DepartmentID       BIGINT NOT NULL,
    AssignedToUserID   BIGINT NULL,
    Title              NVARCHAR(200) NOT NULL,
    Description        NVARCHAR(3000) NOT NULL,
    Category           NVARCHAR(30) NOT NULL,
    Priority           NVARCHAR(10) NOT NULL CONSTRAINT DF_Complaints_Priority DEFAULT (N'Normal'),
    Status             NVARCHAR(20) NOT NULL CONSTRAINT DF_Complaints_Status DEFAULT (N'Submitted'),
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_Complaints_CreatedAt DEFAULT (SYSUTCDATETIME()),
    UpdatedAt          DATETIME2(0) NULL,
    ResolvedAt         DATETIME2(0) NULL,
    ClosedAt           DATETIME2(0) NULL,
    CONSTRAINT PK_Complaints PRIMARY KEY (ComplaintID),
    CONSTRAINT FK_Complaints_Users FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT FK_Complaints_Departments FOREIGN KEY (DepartmentID) REFERENCES dbo.Departments(DepartmentID),
    CONSTRAINT FK_Complaints_Assignee_Department
        FOREIGN KEY (AssignedToUserID, DepartmentID)
        REFERENCES dbo.Users(UserID, DepartmentID),
    CONSTRAINT CK_Complaints_Category
        CHECK (Category IN (N'IT', N'Electricity', N'Water', N'Classroom', N'Library', N'Hostel', N'Administration', N'Other')),
    CONSTRAINT CK_Complaints_Priority
        CHECK (Priority IN (N'Low', N'Normal', N'High', N'Urgent')),
    CONSTRAINT CK_Complaints_Status
        CHECK (Status IN (N'Submitted', N'UnderReview', N'Assigned', N'InProgress', N'Resolved', N'Closed')),
    CONSTRAINT CK_Complaints_Title CHECK (LEN(LTRIM(RTRIM(Title))) > 0),
    CONSTRAINT CK_Complaints_Description CHECK (LEN(LTRIM(RTRIM(Description))) > 0),
    CONSTRAINT CK_Complaints_ResolvedAt CHECK (ResolvedAt IS NULL OR ResolvedAt >= CreatedAt),
    CONSTRAINT CK_Complaints_ClosedAt CHECK (ClosedAt IS NULL OR ClosedAt >= CreatedAt)
);
GO

CREATE TABLE dbo.ComplaintHistory
(
    HistoryID          BIGINT IDENTITY(1,1) NOT NULL,
    ComplaintID        BIGINT NOT NULL,
    ChangedByUserID    BIGINT NOT NULL,
    PreviousStatus     NVARCHAR(20) NULL,
    NewStatus          NVARCHAR(20) NOT NULL,
    Remarks            NVARCHAR(1000) NULL,
    ChangedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_ComplaintHistory_ChangedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_ComplaintHistory PRIMARY KEY (HistoryID),
    CONSTRAINT FK_ComplaintHistory_Complaints FOREIGN KEY (ComplaintID) REFERENCES dbo.Complaints(ComplaintID),
    CONSTRAINT FK_ComplaintHistory_Users FOREIGN KEY (ChangedByUserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT CK_ComplaintHistory_PreviousStatus
        CHECK (PreviousStatus IS NULL OR PreviousStatus IN (N'Submitted', N'UnderReview', N'Assigned', N'InProgress', N'Resolved', N'Closed')),
    CONSTRAINT CK_ComplaintHistory_NewStatus
        CHECK (NewStatus IN (N'Submitted', N'UnderReview', N'Assigned', N'InProgress', N'Resolved', N'Closed'))
);
GO

CREATE TABLE dbo.ComplaintResponses
(
    ResponseID         BIGINT IDENTITY(1,1) NOT NULL,
    ComplaintID        BIGINT NOT NULL,
    UserID             BIGINT NOT NULL,
    ResponseText       NVARCHAR(2000) NOT NULL,
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_ComplaintResponses_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_ComplaintResponses PRIMARY KEY (ResponseID),
    CONSTRAINT FK_ComplaintResponses_Complaints FOREIGN KEY (ComplaintID) REFERENCES dbo.Complaints(ComplaintID),
    CONSTRAINT FK_ComplaintResponses_Users FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT CK_ComplaintResponses_Text CHECK (LEN(LTRIM(RTRIM(ResponseText))) > 0)
);
GO

CREATE TABLE dbo.ComplaintAttachments
(
    AttachmentID       BIGINT IDENTITY(1,1) NOT NULL,
    ComplaintID        BIGINT NOT NULL,
    FileUrl            NVARCHAR(1000) NOT NULL,
    FileType           NVARCHAR(50) NULL,
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_ComplaintAttachments_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_ComplaintAttachments PRIMARY KEY (AttachmentID),
    CONSTRAINT FK_ComplaintAttachments_Complaints FOREIGN KEY (ComplaintID) REFERENCES dbo.Complaints(ComplaintID)
);
GO

/* =========================================================
   4. MARKETPLACE
   ========================================================= */

CREATE TABLE dbo.MarketplaceCategories
(
    CategoryID         INT IDENTITY(1,1) NOT NULL,
    CategoryName       NVARCHAR(80) NOT NULL,
    IsActive           BIT NOT NULL CONSTRAINT DF_MarketplaceCategories_IsActive DEFAULT (1),
    CONSTRAINT PK_MarketplaceCategories PRIMARY KEY (CategoryID),
    CONSTRAINT UQ_MarketplaceCategories_CategoryName UNIQUE (CategoryName)
);
GO

CREATE TABLE dbo.MarketplaceListings
(
    ListingID          BIGINT IDENTITY(1,1) NOT NULL,
    SellerUserID       BIGINT NOT NULL,
    CategoryID         INT NOT NULL,
    Title              NVARCHAR(150) NOT NULL,
    Description        NVARCHAR(2000) NULL,
    Price              DECIMAL(12,2) NOT NULL,
    ItemCondition      NVARCHAR(10) NOT NULL,
    ListingStatus      NVARCHAR(10) NOT NULL CONSTRAINT DF_MarketplaceListings_Status DEFAULT (N'Available'),
    ContactPhone       NVARCHAR(25) NULL,
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_MarketplaceListings_CreatedAt DEFAULT (SYSUTCDATETIME()),
    UpdatedAt          DATETIME2(0) NULL,
    IsDeleted          BIT NOT NULL CONSTRAINT DF_MarketplaceListings_IsDeleted DEFAULT (0),
    CONSTRAINT PK_MarketplaceListings PRIMARY KEY (ListingID),
    CONSTRAINT FK_MarketplaceListings_Users FOREIGN KEY (SellerUserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT FK_MarketplaceListings_Categories FOREIGN KEY (CategoryID) REFERENCES dbo.MarketplaceCategories(CategoryID),
    CONSTRAINT CK_MarketplaceListings_Price CHECK (Price >= 0),
    CONSTRAINT CK_MarketplaceListings_Condition
        CHECK (ItemCondition IN (N'New', N'LikeNew', N'Good', N'Fair', N'Poor')),
    CONSTRAINT CK_MarketplaceListings_Status
        CHECK (ListingStatus IN (N'Available', N'Reserved', N'Sold', N'Removed')),
    CONSTRAINT CK_MarketplaceListings_Title CHECK (LEN(LTRIM(RTRIM(Title))) > 0)
);
GO

CREATE TABLE dbo.ListingImages
(
    ImageID            BIGINT IDENTITY(1,1) NOT NULL,
    ListingID          BIGINT NOT NULL,
    ImageUrl           NVARCHAR(1000) NOT NULL,
    DisplayOrder       SMALLINT NOT NULL CONSTRAINT DF_ListingImages_DisplayOrder DEFAULT (0),
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_ListingImages_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_ListingImages PRIMARY KEY (ImageID),
    CONSTRAINT FK_ListingImages_Listings FOREIGN KEY (ListingID) REFERENCES dbo.MarketplaceListings(ListingID),
    CONSTRAINT CK_ListingImages_DisplayOrder CHECK (DisplayOrder >= 0)
);
GO

/* =========================================================
   5. PROJECTMATES
   ========================================================= */

CREATE TABLE dbo.Skills
(
    SkillID            INT IDENTITY(1,1) NOT NULL,
    SkillName          NVARCHAR(80) NOT NULL,
    IsActive           BIT NOT NULL CONSTRAINT DF_Skills_IsActive DEFAULT (1),
    CONSTRAINT PK_Skills PRIMARY KEY (SkillID),
    CONSTRAINT UQ_Skills_SkillName UNIQUE (SkillName)
);
GO

CREATE TABLE dbo.StudentSkills
(
    StudentSkillID     BIGINT IDENTITY(1,1) NOT NULL,
    UserID             BIGINT NOT NULL,
    SkillID            INT NOT NULL,
    ProficiencyLevel   NVARCHAR(15) NOT NULL,
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_StudentSkills_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_StudentSkills PRIMARY KEY (StudentSkillID),
    CONSTRAINT FK_StudentSkills_Users FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT FK_StudentSkills_Skills FOREIGN KEY (SkillID) REFERENCES dbo.Skills(SkillID),
    CONSTRAINT UQ_StudentSkills_User_Skill UNIQUE (UserID, SkillID),
    CONSTRAINT CK_StudentSkills_Proficiency
        CHECK (ProficiencyLevel IN (N'Beginner', N'Intermediate', N'Advanced'))
);
GO

CREATE TABLE dbo.Projects
(
    ProjectID          BIGINT IDENTITY(1,1) NOT NULL,
    OwnerUserID        BIGINT NOT NULL,
    Title              NVARCHAR(180) NOT NULL,
    Description        NVARCHAR(3000) NOT NULL,
    ProjectType        NVARCHAR(15) NOT NULL,
    TeamCapacity       TINYINT NOT NULL,
    ProjectStatus      NVARCHAR(15) NOT NULL CONSTRAINT DF_Projects_Status DEFAULT (N'Open'),
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_Projects_CreatedAt DEFAULT (SYSUTCDATETIME()),
    UpdatedAt          DATETIME2(0) NULL,
    CONSTRAINT PK_Projects PRIMARY KEY (ProjectID),
    CONSTRAINT FK_Projects_Owner FOREIGN KEY (OwnerUserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT CK_Projects_Type CHECK (ProjectType IN (N'Academic', N'Personal', N'Research', N'Startup')),
    CONSTRAINT CK_Projects_TeamCapacity CHECK (TeamCapacity BETWEEN 1 AND 30),
    CONSTRAINT CK_Projects_Status CHECK (ProjectStatus IN (N'Open', N'InProgress', N'Completed', N'Cancelled')),
    CONSTRAINT CK_Projects_Title CHECK (LEN(LTRIM(RTRIM(Title))) > 0),
    CONSTRAINT CK_Projects_Description CHECK (LEN(LTRIM(RTRIM(Description))) > 0)
);
GO

CREATE TABLE dbo.ProjectRequiredSkills
(
    ProjectRequiredSkillID BIGINT IDENTITY(1,1) NOT NULL,
    ProjectID          BIGINT NOT NULL,
    SkillID            INT NOT NULL,
    CONSTRAINT PK_ProjectRequiredSkills PRIMARY KEY (ProjectRequiredSkillID),
    CONSTRAINT FK_ProjectRequiredSkills_Projects FOREIGN KEY (ProjectID) REFERENCES dbo.Projects(ProjectID),
    CONSTRAINT FK_ProjectRequiredSkills_Skills FOREIGN KEY (SkillID) REFERENCES dbo.Skills(SkillID),
    CONSTRAINT UQ_ProjectRequiredSkills_Project_Skill UNIQUE (ProjectID, SkillID)
);
GO

CREATE TABLE dbo.ProjectApplications
(
    ApplicationID      BIGINT IDENTITY(1,1) NOT NULL,
    ProjectID          BIGINT NOT NULL,
    ApplicantUserID    BIGINT NOT NULL,
    ApplicationMessage NVARCHAR(1000) NULL,
    ApplicationStatus  NVARCHAR(12) NOT NULL CONSTRAINT DF_ProjectApplications_Status DEFAULT (N'Pending'),
    AppliedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_ProjectApplications_AppliedAt DEFAULT (SYSUTCDATETIME()),
    ReviewedAt         DATETIME2(0) NULL,
    ReviewedByUserID   BIGINT NULL,
    CONSTRAINT PK_ProjectApplications PRIMARY KEY (ApplicationID),
    CONSTRAINT FK_ProjectApplications_Projects FOREIGN KEY (ProjectID) REFERENCES dbo.Projects(ProjectID),
    CONSTRAINT FK_ProjectApplications_Applicant FOREIGN KEY (ApplicantUserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT FK_ProjectApplications_Reviewer FOREIGN KEY (ReviewedByUserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT UQ_ProjectApplications_Project_Applicant UNIQUE (ProjectID, ApplicantUserID),
    CONSTRAINT CK_ProjectApplications_Status
        CHECK (ApplicationStatus IN (N'Pending', N'Accepted', N'Rejected', N'Withdrawn'))
);
GO

CREATE TABLE dbo.ProjectMembers
(
    ProjectMemberID    BIGINT IDENTITY(1,1) NOT NULL,
    ProjectID          BIGINT NOT NULL,
    UserID             BIGINT NOT NULL,
    JoinedAt           DATETIME2(0) NOT NULL CONSTRAINT DF_ProjectMembers_JoinedAt DEFAULT (SYSUTCDATETIME()),
    MembershipRole     NVARCHAR(10) NOT NULL CONSTRAINT DF_ProjectMembers_Role DEFAULT (N'Member'),
    CONSTRAINT PK_ProjectMembers PRIMARY KEY (ProjectMemberID),
    CONSTRAINT FK_ProjectMembers_Projects FOREIGN KEY (ProjectID) REFERENCES dbo.Projects(ProjectID),
    CONSTRAINT FK_ProjectMembers_Users FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT UQ_ProjectMembers_Project_User UNIQUE (ProjectID, UserID),
    CONSTRAINT CK_ProjectMembers_Role CHECK (MembershipRole IN (N'Owner', N'Member'))
);
GO

/* =========================================================
   6. SHARED SERVICES
   ========================================================= */

CREATE TABLE dbo.Notifications
(
    NotificationID     BIGINT IDENTITY(1,1) NOT NULL,
    UserID             BIGINT NOT NULL,
    Title              NVARCHAR(150) NOT NULL,
    Message            NVARCHAR(1000) NOT NULL,
    NotificationType   NVARCHAR(40) NOT NULL,
    ReferenceID        BIGINT NULL,
    IsRead             BIT NOT NULL CONSTRAINT DF_Notifications_IsRead DEFAULT (0),
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_Notifications_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_Notifications PRIMARY KEY (NotificationID),
    CONSTRAINT FK_Notifications_Users FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID),
    CONSTRAINT CK_Notifications_Type
        CHECK (NotificationType IN (N'Announcement', N'ComplaintUpdate', N'ProjectApplication', N'ProjectUpdate', N'Marketplace', N'General'))
);
GO

CREATE TABLE dbo.AuditLogs
(
    AuditLogID         BIGINT IDENTITY(1,1) NOT NULL,
    UserID             BIGINT NULL,
    Action             NVARCHAR(100) NOT NULL,
    EntityName         NVARCHAR(100) NOT NULL,
    EntityID           BIGINT NULL,
    OldValues          NVARCHAR(MAX) NULL,
    NewValues          NVARCHAR(MAX) NULL,
    IPAddress          NVARCHAR(45) NULL,
    CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_AuditLogs_CreatedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_AuditLogs PRIMARY KEY (AuditLogID),
    CONSTRAINT FK_AuditLogs_Users FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID)
);
GO

/* =========================================================
   7. INDEXES
   Note: UNIQUE constraints above already create unique indexes.
   ========================================================= */

CREATE INDEX IX_Users_University_Department
    ON dbo.Users(UniversityID, DepartmentID);

CREATE INDEX IX_Posts_CreatedAt
    ON dbo.Posts(CreatedAt DESC)
    INCLUDE (UserID, PostType, IsHidden, IsDeleted);

CREATE INDEX IX_PostComments_Post_CreatedAt
    ON dbo.PostComments(PostID, CreatedAt);

CREATE INDEX IX_PostLikes_PostID
    ON dbo.PostLikes(PostID);

CREATE INDEX IX_Complaints_User_CreatedAt
    ON dbo.Complaints(UserID, CreatedAt DESC);

CREATE INDEX IX_Complaints_Department_Status
    ON dbo.Complaints(DepartmentID, Status, CreatedAt DESC);

CREATE INDEX IX_ComplaintHistory_Complaint_ChangedAt
    ON dbo.ComplaintHistory(ComplaintID, ChangedAt);

CREATE INDEX IX_MarketplaceListings_Category_Status
    ON dbo.MarketplaceListings(CategoryID, ListingStatus, CreatedAt DESC)
    INCLUDE (Title, Price, SellerUserID, IsDeleted);

CREATE INDEX IX_Projects_Status_CreatedAt
    ON dbo.Projects(ProjectStatus, CreatedAt DESC);

CREATE INDEX IX_ProjectApplications_Project_Status
    ON dbo.ProjectApplications(ProjectID, ApplicationStatus);

CREATE INDEX IX_ProjectMembers_ProjectID
    ON dbo.ProjectMembers(ProjectID);

CREATE INDEX IX_Notifications_User_Read_CreatedAt
    ON dbo.Notifications(UserID, IsRead, CreatedAt DESC);

CREATE INDEX IX_AuditLogs_Entity
    ON dbo.AuditLogs(EntityName, EntityID, CreatedAt DESC);
GO

/* =========================================================
   8. SEED DATA
   ========================================================= */

IF NOT EXISTS (SELECT 1 FROM dbo.Universities WHERE UniversityCode = N'NU-NOW')
BEGIN
    INSERT INTO dbo.Universities (UniversityName, UniversityCode, Address, City)
    VALUES (N'Northern University', N'NU-NOW', N'Nowshera', N'Nowshera');
END;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleName = N'Student')
    INSERT INTO dbo.Roles (RoleName, Description) VALUES (N'Student', N'Registered student account');
IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleName = N'Administrator')
    INSERT INTO dbo.Roles (RoleName, Description) VALUES (N'Administrator', N'CampusConnect system administrator');
IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleName = N'DepartmentRepresentative')
    INSERT INTO dbo.Roles (RoleName, Description) VALUES (N'DepartmentRepresentative', N'Authorized department complaint representative');
GO

/* Replace/extend these with the university's official department names/codes. */
DECLARE @UniversityID BIGINT =
(
    SELECT UniversityID FROM dbo.Universities WHERE UniversityCode = N'NU-NOW'
);

IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE UniversityID = @UniversityID AND DepartmentCode = N'CS')
    INSERT INTO dbo.Departments (UniversityID, DepartmentName, DepartmentCode)
    VALUES (@UniversityID, N'Computer Science', N'CS');

IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE UniversityID = @UniversityID AND DepartmentCode = N'ENG')
    INSERT INTO dbo.Departments (UniversityID, DepartmentName, DepartmentCode)
    VALUES (@UniversityID, N'Engineering', N'ENG');

IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE UniversityID = @UniversityID AND DepartmentCode = N'MGT')
    INSERT INTO dbo.Departments (UniversityID, DepartmentName, DepartmentCode)
    VALUES (@UniversityID, N'Management Sciences', N'MGT');

IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE UniversityID = @UniversityID AND DepartmentCode = N'LAW')
    INSERT INTO dbo.Departments (UniversityID, DepartmentName, DepartmentCode)
    VALUES (@UniversityID, N'Law', N'LAW');
GO

INSERT INTO dbo.MarketplaceCategories (CategoryName)
SELECT v.CategoryName
FROM (VALUES
    (N'Books'), (N'Electronics'), (N'Accessories'), (N'Clothing'),
    (N'Hostel Items'), (N'Stationery'), (N'Other')
) AS v(CategoryName)
WHERE NOT EXISTS
(
    SELECT 1 FROM dbo.MarketplaceCategories c WHERE c.CategoryName = v.CategoryName
);
GO

INSERT INTO dbo.Skills (SkillName)
SELECT v.SkillName
FROM (VALUES
    (N'C#'), (N'Flutter'), (N'Python'), (N'Java'), (N'React'),
    (N'SQL Server'), (N'UI/UX Design'), (N'Machine Learning'),
    (N'Cybersecurity'), (N'HTML/CSS/JavaScript')
) AS v(SkillName)
WHERE NOT EXISTS
(
    SELECT 1 FROM dbo.Skills s WHERE s.SkillName = v.SkillName
);
GO

/* =========================================================
   9. QUICK DATABASE CHECKS
   ========================================================= */

SELECT N'Tables created' AS CheckName, COUNT(*) AS Result
FROM sys.tables
WHERE schema_id = SCHEMA_ID(N'dbo');

SELECT UniversityID, UniversityName, UniversityCode
FROM dbo.Universities;

SELECT RoleID, RoleName
FROM dbo.Roles
ORDER BY RoleID;

SELECT DepartmentID, DepartmentName, DepartmentCode
FROM dbo.Departments
ORDER BY DepartmentName;

SELECT CategoryID, CategoryName
FROM dbo.MarketplaceCategories
ORDER BY CategoryName;

SELECT SkillID, SkillName
FROM dbo.Skills
ORDER BY SkillName;
GO

/* =========================================================
   10. OPTIONAL INTEGRITY TESTS
   Run these separately after creating at least one valid user.
   Each test is intentionally invalid and should raise an error.
   Do NOT uncomment/run all tests as part of the installation.
   ========================================================= */

/*
-- TEST A: Duplicate registration number in the same university.
-- Expected: UNIQUE constraint violation.
DECLARE @U BIGINT = (SELECT TOP (1) UniversityID FROM dbo.Universities);
INSERT INTO dbo.Users
    (UniversityID, RegistrationNo, FullName, Email, PasswordHash)
VALUES
    (@U, N'TEST-001', N'Test Student A', N'test-a@example.edu', N'NOT_A_REAL_HASH');

INSERT INTO dbo.Users
    (UniversityID, RegistrationNo, FullName, Email, PasswordHash)
VALUES
    (@U, N'TEST-001', N'Test Student B', N'test-b@example.edu', N'NOT_A_REAL_HASH');
*/

/*
-- TEST B: Negative marketplace price.
-- Expected: CHECK constraint violation.
-- Replace 1 with an existing SellerUserID and CategoryID.
INSERT INTO dbo.MarketplaceListings
    (SellerUserID, CategoryID, Title, Price, ItemCondition)
VALUES
    (1, 1, N'Invalid negative price item', -100.00, N'Good');
*/

/*
-- TEST C: Duplicate like by the same user on the same post.
-- Expected: UNIQUE constraint violation.
-- Replace IDs with existing records.
INSERT INTO dbo.PostLikes (PostID, UserID) VALUES (1, 1);
INSERT INTO dbo.PostLikes (PostID, UserID) VALUES (1, 1);
*/

/*
-- TEST D: Invalid foreign key.
-- Expected: FOREIGN KEY constraint violation.
INSERT INTO dbo.PostComments (PostID, UserID, CommentText)
VALUES (999999999, 999999999, N'This should fail');
*/

/*
-- TEST E: Invalid project team capacity.
-- Expected: CHECK constraint violation.
INSERT INTO dbo.Projects
    (OwnerUserID, Title, Description, ProjectType, TeamCapacity)
VALUES
    (1, N'Invalid capacity project', N'Test row', N'Academic', 0);
*/

/* =========================================================
   IMPLEMENTATION NOTES
   =========================================================
   1. PasswordHash must contain a securely generated password hash,
      never a plain-text password. Prefer ASP.NET Core Identity.
   2. Account approval, role authorization, announcement permissions,
      and response permissions must be enforced in the API/service layer.
   3. The API must create the owner row in ProjectMembers when creating
      a project. Set MembershipRole = 'Owner'.
   4. Accepting a project application must be one database transaction:
      verify project is Open, verify capacity, mark application Accepted,
      insert ProjectMembers row, and commit. Use appropriate locking/
      concurrency handling so two simultaneous acceptances cannot exceed
      TeamCapacity.
   5. Complaint status changes must be validated by the application and
      written to Complaints + ComplaintHistory in one transaction.
   6. Notifications.ReferenceID is intentionally polymorphic and therefore
      cannot have a conventional FK to several different tables. Validate
      its target in the application, or redesign as typed nullable FKs.
   7. The database cannot by itself guarantee that only administrators
      create Announcement posts or that only department representatives
      respond to complaints; enforce those permissions in the API.
   8. A complaint's AssignedToUserID must belong to the same DepartmentID
      as the complaint, enforced by the composite FK above. A complaint
      submitter/receiving department university match should also be
      validated by the API (or strengthened with additional composite keys).
   9. Use UTC for timestamps. Convert to local time only for display.
   10. Use soft deletion for posts/listings and preserve complaint history
       and audit records rather than physically deleting important records.
*/
