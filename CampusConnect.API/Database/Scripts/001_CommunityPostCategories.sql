-- Apply before deploying the API version that reads or writes post categories.
USE [CampusConnectDB];
GO

SET XACT_ABORT ON;

IF OBJECT_ID(N'dbo.Posts', N'U') IS NULL
    THROW 51000, 'Required table dbo.Posts does not exist.', 1;

IF OBJECT_ID(N'dbo.PostLikes', N'U') IS NULL
    THROW 51001, 'Required table dbo.PostLikes does not exist.', 1;

IF OBJECT_ID(N'dbo.PostComments', N'U') IS NULL
    THROW 51002, 'Required table dbo.PostComments does not exist.', 1;

IF OBJECT_ID(N'dbo.ContentReports', N'U') IS NULL
    THROW 51003, 'Required table dbo.ContentReports does not exist.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    IF COL_LENGTH(N'dbo.Posts', N'Category') IS NULL
    BEGIN
        ALTER TABLE dbo.Posts
            ADD Category nvarchar(20) NULL;
    END;

    IF NOT EXISTS
    (
        SELECT 1
        FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'dbo.Posts')
            AND name = N'IX_Posts_PostType_Category_CreatedAt'
    )
    BEGIN
        EXEC(N'
            CREATE INDEX IX_Posts_PostType_Category_CreatedAt
            ON dbo.Posts (PostType, Category, CreatedAt DESC)
            WHERE IsDeleted = 0 AND IsHidden = 0;
        ');
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
