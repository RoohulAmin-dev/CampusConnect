/*
  CampusConnectDB - Reference data seed
  Verified against the development database on 2026-12-13.

  Contents (reference data only - no user or business records):
    - Universities:          1 row  (ID 1)
    - Roles:                 3 rows (IDs 1-3)
    - Departments:           8 rows (IDs 1-8)
    - MarketplaceCategories: 7 rows (IDs 1-7)
    - Skills:               10 rows (IDs 1-10)

  Properties:
    - Idempotent: each row is inserted only when neither its primary key nor
      its natural unique key already exists. Safe to run repeatedly.
    - Non-destructive: this script never updates or deletes existing records.
    - Verified IDs are preserved via IDENTITY_INSERT, and each identity column
      is reseeded to its verified maximum afterwards.
    - CreatedAt columns are omitted so database defaults (sysutcdatetime())
      apply on fresh inserts.

  Usage: run against a database whose schema already exists
         (see Database/Snapshots/CampusConnectDB_Current_2026-12-13.sql
          or Database/Source/CampusConnectDB_Original.sql).
*/

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

/* ------------------------------------------------------------------ */
/* Universities (1 row)                                                */
/* ------------------------------------------------------------------ */
IF NOT EXISTS (SELECT 1 FROM dbo.Universities WHERE UniversityID = 1 OR UniversityCode = N'NU-NOW')
BEGIN
    SET IDENTITY_INSERT dbo.Universities ON;
    INSERT INTO dbo.Universities (UniversityID, UniversityName, UniversityCode, Address, City, IsActive)
    VALUES (1, N'Northern University', N'NU-NOW', N'Nowshera', N'Nowshera', 1);
    SET IDENTITY_INSERT dbo.Universities OFF;
END
DBCC CHECKIDENT ('dbo.Universities', RESEED, 1);
GO

/* ------------------------------------------------------------------ */
/* Roles (3 rows)                                                      */
/* ------------------------------------------------------------------ */
SET IDENTITY_INSERT dbo.Roles ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleID = 1 OR RoleName = N'Student')
    INSERT INTO dbo.Roles (RoleID, RoleName, Description)
    VALUES (1, N'Student', N'Registered student account');
IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleID = 2 OR RoleName = N'Administrator')
    INSERT INTO dbo.Roles (RoleID, RoleName, Description)
    VALUES (2, N'Administrator', N'CampusConnect system administrator');
IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleID = 3 OR RoleName = N'DepartmentRepresentative')
    INSERT INTO dbo.Roles (RoleID, RoleName, Description)
    VALUES (3, N'DepartmentRepresentative', N'Authorized department complaint representative');
SET IDENTITY_INSERT dbo.Roles OFF;
DBCC CHECKIDENT ('dbo.Roles', RESEED, 3);
GO

/* ------------------------------------------------------------------ */
/* Departments (8 rows, all under UniversityID 1)                      */
/* IDs 1-4 from the original install script; IDs 5-8 verified present */
/* in the live database on 2026-12-13 (provenance unknown - see       */
/* Database/Docs/MigrationLog.md).                                     */
/* ------------------------------------------------------------------ */
SET IDENTITY_INSERT dbo.Departments ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE DepartmentID = 1 OR (UniversityID = 1 AND DepartmentCode = N'CS'))
    INSERT INTO dbo.Departments (DepartmentID, UniversityID, DepartmentName, DepartmentCode, IsActive)
    VALUES (1, 1, N'Computer Science', N'CS', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE DepartmentID = 2 OR (UniversityID = 1 AND DepartmentCode = N'ENG'))
    INSERT INTO dbo.Departments (DepartmentID, UniversityID, DepartmentName, DepartmentCode, IsActive)
    VALUES (2, 1, N'Engineering', N'ENG', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE DepartmentID = 3 OR (UniversityID = 1 AND DepartmentCode = N'MGT'))
    INSERT INTO dbo.Departments (DepartmentID, UniversityID, DepartmentName, DepartmentCode, IsActive)
    VALUES (3, 1, N'Management Sciences', N'MGT', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE DepartmentID = 4 OR (UniversityID = 1 AND DepartmentCode = N'LAW'))
    INSERT INTO dbo.Departments (DepartmentID, UniversityID, DepartmentName, DepartmentCode, IsActive)
    VALUES (4, 1, N'Law', N'LAW', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE DepartmentID = 5 OR (UniversityID = 1 AND DepartmentCode = N'MED'))
    INSERT INTO dbo.Departments (DepartmentID, UniversityID, DepartmentName, DepartmentCode, IsActive)
    VALUES (5, 1, N'Medical Sciences', N'MED', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE DepartmentID = 6 OR (UniversityID = 1 AND DepartmentCode = N'BBA'))
    INSERT INTO dbo.Departments (DepartmentID, UniversityID, DepartmentName, DepartmentCode, IsActive)
    VALUES (6, 1, N'Business Administration', N'BBA', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE DepartmentID = 7 OR (UniversityID = 1 AND DepartmentCode = N'ELIT'))
    INSERT INTO dbo.Departments (DepartmentID, UniversityID, DepartmentName, DepartmentCode, IsActive)
    VALUES (7, 1, N'English Literature', N'ELIT', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE DepartmentID = 8 OR (UniversityID = 1 AND DepartmentCode = N'MATH'))
    INSERT INTO dbo.Departments (DepartmentID, UniversityID, DepartmentName, DepartmentCode, IsActive)
    VALUES (8, 1, N'Mathematics', N'MATH', 1);
SET IDENTITY_INSERT dbo.Departments OFF;
DBCC CHECKIDENT ('dbo.Departments', RESEED, 8);
GO

/* ------------------------------------------------------------------ */
/* MarketplaceCategories (7 rows)                                      */
/* ------------------------------------------------------------------ */
SET IDENTITY_INSERT dbo.MarketplaceCategories ON;
IF NOT EXISTS (SELECT 1 FROM dbo.MarketplaceCategories WHERE CategoryID = 1 OR CategoryName = N'Books')
    INSERT INTO dbo.MarketplaceCategories (CategoryID, CategoryName, IsActive) VALUES (1, N'Books', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.MarketplaceCategories WHERE CategoryID = 2 OR CategoryName = N'Electronics')
    INSERT INTO dbo.MarketplaceCategories (CategoryID, CategoryName, IsActive) VALUES (2, N'Electronics', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.MarketplaceCategories WHERE CategoryID = 3 OR CategoryName = N'Accessories')
    INSERT INTO dbo.MarketplaceCategories (CategoryID, CategoryName, IsActive) VALUES (3, N'Accessories', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.MarketplaceCategories WHERE CategoryID = 4 OR CategoryName = N'Clothing')
    INSERT INTO dbo.MarketplaceCategories (CategoryID, CategoryName, IsActive) VALUES (4, N'Clothing', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.MarketplaceCategories WHERE CategoryID = 5 OR CategoryName = N'Hostel Items')
    INSERT INTO dbo.MarketplaceCategories (CategoryID, CategoryName, IsActive) VALUES (5, N'Hostel Items', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.MarketplaceCategories WHERE CategoryID = 6 OR CategoryName = N'Stationery')
    INSERT INTO dbo.MarketplaceCategories (CategoryID, CategoryName, IsActive) VALUES (6, N'Stationery', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.MarketplaceCategories WHERE CategoryID = 7 OR CategoryName = N'Other')
    INSERT INTO dbo.MarketplaceCategories (CategoryID, CategoryName, IsActive) VALUES (7, N'Other', 1);
SET IDENTITY_INSERT dbo.MarketplaceCategories OFF;
DBCC CHECKIDENT ('dbo.MarketplaceCategories', RESEED, 7);
GO

/* ------------------------------------------------------------------ */
/* Skills (10 rows)                                                    */
/* ------------------------------------------------------------------ */
SET IDENTITY_INSERT dbo.Skills ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Skills WHERE SkillID = 1 OR SkillName = N'C#')
    INSERT INTO dbo.Skills (SkillID, SkillName, IsActive) VALUES (1, N'C#', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Skills WHERE SkillID = 2 OR SkillName = N'Flutter')
    INSERT INTO dbo.Skills (SkillID, SkillName, IsActive) VALUES (2, N'Flutter', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Skills WHERE SkillID = 3 OR SkillName = N'Python')
    INSERT INTO dbo.Skills (SkillID, SkillName, IsActive) VALUES (3, N'Python', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Skills WHERE SkillID = 4 OR SkillName = N'Java')
    INSERT INTO dbo.Skills (SkillID, SkillName, IsActive) VALUES (4, N'Java', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Skills WHERE SkillID = 5 OR SkillName = N'React')
    INSERT INTO dbo.Skills (SkillID, SkillName, IsActive) VALUES (5, N'React', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Skills WHERE SkillID = 6 OR SkillName = N'SQL Server')
    INSERT INTO dbo.Skills (SkillID, SkillName, IsActive) VALUES (6, N'SQL Server', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Skills WHERE SkillID = 7 OR SkillName = N'UI/UX Design')
    INSERT INTO dbo.Skills (SkillID, SkillName, IsActive) VALUES (7, N'UI/UX Design', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Skills WHERE SkillID = 8 OR SkillName = N'Machine Learning')
    INSERT INTO dbo.Skills (SkillID, SkillName, IsActive) VALUES (8, N'Machine Learning', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Skills WHERE SkillID = 9 OR SkillName = N'Cybersecurity')
    INSERT INTO dbo.Skills (SkillID, SkillName, IsActive) VALUES (9, N'Cybersecurity', 1);
IF NOT EXISTS (SELECT 1 FROM dbo.Skills WHERE SkillID = 10 OR SkillName = N'HTML/CSS/JavaScript')
    INSERT INTO dbo.Skills (SkillID, SkillName, IsActive) VALUES (10, N'HTML/CSS/JavaScript', 1);
SET IDENTITY_INSERT dbo.Skills OFF;
DBCC CHECKIDENT ('dbo.Skills', RESEED, 10);
GO
