-- Drops the one-to-one messaging tables added by 002_Messaging.sql.
-- WARNING: this deletes all conversations and messages. Only roll back
-- when messaging data can be discarded.
USE [CampusConnectDB];
GO

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID(N'dbo.Messages', N'U') IS NOT NULL
        DROP TABLE dbo.Messages;

    IF OBJECT_ID(N'dbo.ConversationParticipants', N'U') IS NOT NULL
        DROP TABLE dbo.ConversationParticipants;

    IF OBJECT_ID(N'dbo.Conversations', N'U') IS NOT NULL
        DROP TABLE dbo.Conversations;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
