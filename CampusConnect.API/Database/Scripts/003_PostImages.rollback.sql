-- Removes the dbo.Posts.ImageUrl column added by 003_PostImages.sql.
-- WARNING: this discards every post-image reference. Image files under
-- App_Data/CommunityImages are NOT deleted by this script and must be
-- cleaned up manually if the rollback is ever used.
USE [CampusConnectDB];
GO

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    IF COL_LENGTH(N'dbo.Posts', N'ImageUrl') IS NOT NULL
    BEGIN
        ALTER TABLE dbo.Posts
        DROP COLUMN ImageUrl;
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
