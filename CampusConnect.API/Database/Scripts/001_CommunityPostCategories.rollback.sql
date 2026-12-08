-- Keep the nullable column so existing category data and older API versions remain safe.
USE [CampusConnectDB];
GO

SET XACT_ABORT ON;

IF OBJECT_ID(N'dbo.Posts', N'U') IS NULL
    THROW 51000, 'Required table dbo.Posts does not exist.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    IF EXISTS
    (
        SELECT 1
        FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'dbo.Posts')
            AND name = N'IX_Posts_PostType_Category_CreatedAt'
    )
    BEGIN
        DROP INDEX IX_Posts_PostType_Category_CreatedAt ON dbo.Posts;
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
