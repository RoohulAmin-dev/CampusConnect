-- Optional single image per Community post: adds dbo.Posts.ImageUrl.
-- Stores the storage key (community-images/<guid>.<ext>) of the image file
-- kept outside wwwroot under App_Data/CommunityImages; NULL for text-only posts.
-- Apply before deploying the API version that reads or writes post images.
USE [CampusConnectDB];
GO

SET XACT_ABORT ON;

IF OBJECT_ID(N'dbo.Posts', N'U') IS NULL
    THROW 51012, 'Required table dbo.Posts does not exist.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    IF COL_LENGTH(N'dbo.Posts', N'ImageUrl') IS NULL
    BEGIN
        ALTER TABLE dbo.Posts
        ADD ImageUrl NVARCHAR(500) NULL;
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
