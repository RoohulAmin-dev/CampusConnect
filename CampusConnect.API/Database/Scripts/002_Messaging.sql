-- One-to-one messaging foundation: Conversations, ConversationParticipants, Messages.
-- Apply before deploying the API version that reads or writes messages.
USE [CampusConnectDB];
GO

SET XACT_ABORT ON;

IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
    THROW 51010, 'Required table dbo.Users does not exist.', 1;

IF OBJECT_ID(N'dbo.Universities', N'U') IS NULL
    THROW 51011, 'Required table dbo.Universities does not exist.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID(N'dbo.Conversations', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.Conversations
        (
            ConversationID     BIGINT IDENTITY(1,1) NOT NULL,
            Participant1UserID BIGINT NOT NULL,
            Participant2UserID BIGINT NOT NULL,
            UniversityID       BIGINT NOT NULL,
            CreatedAt          DATETIME2(0) NOT NULL CONSTRAINT DF_Conversations_CreatedAt DEFAULT (SYSUTCDATETIME()),
            LastActivityAt     DATETIME2(0) NOT NULL CONSTRAINT DF_Conversations_LastActivityAt DEFAULT (SYSUTCDATETIME()),
            CONSTRAINT PK_Conversations PRIMARY KEY (ConversationID),
            CONSTRAINT UQ_Conversations_Participants UNIQUE (Participant1UserID, Participant2UserID),
            CONSTRAINT CK_Conversations_Participants CHECK (Participant1UserID < Participant2UserID),
            CONSTRAINT FK_Conversations_Universities FOREIGN KEY (UniversityID) REFERENCES dbo.Universities(UniversityID),
            CONSTRAINT FK_Conversations_Participant1_Users FOREIGN KEY (Participant1UserID, UniversityID) REFERENCES dbo.Users(UserID, UniversityID),
            CONSTRAINT FK_Conversations_Participant2_Users FOREIGN KEY (Participant2UserID, UniversityID) REFERENCES dbo.Users(UserID, UniversityID)
        );
    END;

    IF OBJECT_ID(N'dbo.ConversationParticipants', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.ConversationParticipants
        (
            ConversationParticipantID BIGINT IDENTITY(1,1) NOT NULL,
            ConversationID            BIGINT NOT NULL,
            UserID                    BIGINT NOT NULL,
            LastReadMessageID         BIGINT NOT NULL CONSTRAINT DF_ConversationParticipants_LastReadMessageID DEFAULT (0),
            CreatedAt                 DATETIME2(0) NOT NULL CONSTRAINT DF_ConversationParticipants_CreatedAt DEFAULT (SYSUTCDATETIME()),
            CONSTRAINT PK_ConversationParticipants PRIMARY KEY (ConversationParticipantID),
            CONSTRAINT UQ_ConversationParticipants_Conversation_User UNIQUE (ConversationID, UserID),
            CONSTRAINT FK_ConversationParticipants_Conversations FOREIGN KEY (ConversationID) REFERENCES dbo.Conversations(ConversationID),
            CONSTRAINT FK_ConversationParticipants_Users FOREIGN KEY (UserID) REFERENCES dbo.Users(UserID)
        );

        CREATE INDEX IX_ConversationParticipants_User_Conversation
        ON dbo.ConversationParticipants (UserID, ConversationID);
    END;

    IF OBJECT_ID(N'dbo.Messages', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.Messages
        (
            MessageID      BIGINT IDENTITY(1,1) NOT NULL,
            ConversationID BIGINT NOT NULL,
            SenderUserID   BIGINT NOT NULL,
            Content        NVARCHAR(2000) NOT NULL,
            CreatedAt      DATETIME2(0) NOT NULL CONSTRAINT DF_Messages_CreatedAt DEFAULT (SYSUTCDATETIME()),
            CONSTRAINT PK_Messages PRIMARY KEY (MessageID),
            CONSTRAINT FK_Messages_Conversations FOREIGN KEY (ConversationID) REFERENCES dbo.Conversations(ConversationID),
            CONSTRAINT FK_Messages_Users FOREIGN KEY (SenderUserID) REFERENCES dbo.Users(UserID)
        );

        CREATE INDEX IX_Messages_Conversation_MessageID
        ON dbo.Messages (ConversationID, MessageID);
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
