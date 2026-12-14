/*
  CampusConnectDB - Current-state schema snapshot
  Generated: 2026-12-13
  Method: Read-only SMO scripting (SQL Server PowerShell) against the verified
          development database CampusConnectDB. Schema only - no data.
  Scope: All 29 tables with columns, identity properties, defaults, primary
         keys, unique constraints, check constraints, indexes and foreign
         keys (composite keys and constraint names preserved).
         Updated 2026-12-13 after migration 002_Messaging (Conversations,
         ConversationParticipants, Messages) was applied to the development
         database; new-table sections were scripted via SMO in the same
         style and re-verified against the live catalog (29 tables, 29 PKs,
         46 FKs, 19 unique, 33 checks, 47 defaults, 15 plain indexes,
         28 identity columns, 191 columns).
         Also includes Posts.ImageUrl from migration 003_PostImages
         (2026-12-13), applied to the development database and verified
         live (COL_LENGTH = 500; 192 columns total). Other databases must
         apply 003 explicitly before using the post-image API version.
  Notes:
  - Includes Posts.Category (present in the live database).
  - Intentionally does NOT include IX_Posts_PostType_Category_CreatedAt:
    that index is absent from the live database at extraction time.
  - Contains no logins, credentials, connection strings or application data.
*/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
SET ANSI_PADDING ON
GO
CREATE TABLE [dbo].[AuditLogs](
	[AuditLogID] [bigint] IDENTITY(1,1) NOT NULL,
	[UserID] [bigint] NULL,
	[Action] [nvarchar](100) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[EntityName] [nvarchar](100) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[EntityID] [bigint] NULL,
	[OldValues] [nvarchar](max) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[NewValues] [nvarchar](max) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[IPAddress] [nvarchar](45) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

GO
ALTER TABLE [dbo].[AuditLogs] ADD  CONSTRAINT [PK_AuditLogs] PRIMARY KEY CLUSTERED 
(
	[AuditLogID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[AuditLogs] ADD  CONSTRAINT [DF_AuditLogs_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO

CREATE NONCLUSTERED INDEX [IX_AuditLogs_Entity] ON [dbo].[AuditLogs]
(
	[EntityName] ASC,
	[EntityID] ASC,
	[CreatedAt] DESC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[ComplaintAttachments](
	[AttachmentID] [bigint] IDENTITY(1,1) NOT NULL,
	[ComplaintID] [bigint] NOT NULL,
	[FileUrl] [nvarchar](1000) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[FileType] [nvarchar](50) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[ComplaintAttachments] ADD  CONSTRAINT [PK_ComplaintAttachments] PRIMARY KEY CLUSTERED 
(
	[AttachmentID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ComplaintAttachments] ADD  CONSTRAINT [DF_ComplaintAttachments_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE TABLE [dbo].[ComplaintHistory](
	[HistoryID] [bigint] IDENTITY(1,1) NOT NULL,
	[ComplaintID] [bigint] NOT NULL,
	[ChangedByUserID] [bigint] NOT NULL,
	[PreviousStatus] [nvarchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[NewStatus] [nvarchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Remarks] [nvarchar](1000) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ChangedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[ComplaintHistory] ADD  CONSTRAINT [PK_ComplaintHistory] PRIMARY KEY CLUSTERED 
(
	[HistoryID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ComplaintHistory]  WITH CHECK ADD  CONSTRAINT [CK_ComplaintHistory_NewStatus] CHECK  (([NewStatus]=N'Closed' OR [NewStatus]=N'Resolved' OR [NewStatus]=N'InProgress' OR [NewStatus]=N'Assigned' OR [NewStatus]=N'UnderReview' OR [NewStatus]=N'Submitted'))
ALTER TABLE [dbo].[ComplaintHistory] CHECK CONSTRAINT [CK_ComplaintHistory_NewStatus]
GO
ALTER TABLE [dbo].[ComplaintHistory]  WITH CHECK ADD  CONSTRAINT [CK_ComplaintHistory_PreviousStatus] CHECK  (([PreviousStatus] IS NULL OR ([PreviousStatus]=N'Closed' OR [PreviousStatus]=N'Resolved' OR [PreviousStatus]=N'InProgress' OR [PreviousStatus]=N'Assigned' OR [PreviousStatus]=N'UnderReview' OR [PreviousStatus]=N'Submitted')))
ALTER TABLE [dbo].[ComplaintHistory] CHECK CONSTRAINT [CK_ComplaintHistory_PreviousStatus]
GO
ALTER TABLE [dbo].[ComplaintHistory] ADD  CONSTRAINT [DF_ComplaintHistory_ChangedAt]  DEFAULT (sysutcdatetime()) FOR [ChangedAt]
GO
CREATE NONCLUSTERED INDEX [IX_ComplaintHistory_Complaint_ChangedAt] ON [dbo].[ComplaintHistory]
(
	[ComplaintID] ASC,
	[ChangedAt] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[ComplaintResponses](
	[ResponseID] [bigint] IDENTITY(1,1) NOT NULL,
	[ComplaintID] [bigint] NOT NULL,
	[UserID] [bigint] NOT NULL,
	[ResponseText] [nvarchar](2000) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[ComplaintResponses] ADD  CONSTRAINT [PK_ComplaintResponses] PRIMARY KEY CLUSTERED 
(
	[ResponseID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ComplaintResponses]  WITH CHECK ADD  CONSTRAINT [CK_ComplaintResponses_Text] CHECK  ((len(ltrim(rtrim([ResponseText])))>(0)))
ALTER TABLE [dbo].[ComplaintResponses] CHECK CONSTRAINT [CK_ComplaintResponses_Text]
GO
ALTER TABLE [dbo].[ComplaintResponses] ADD  CONSTRAINT [DF_ComplaintResponses_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE TABLE [dbo].[Complaints](
	[ComplaintID] [bigint] IDENTITY(1,1) NOT NULL,
	[UserID] [bigint] NOT NULL,
	[DepartmentID] [bigint] NOT NULL,
	[AssignedToUserID] [bigint] NULL,
	[Title] [nvarchar](200) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Description] [nvarchar](3000) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Category] [nvarchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Priority] [nvarchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Status] [nvarchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL,
	[UpdatedAt] [datetime2](0) NULL,
	[ResolvedAt] [datetime2](0) NULL,
	[ClosedAt] [datetime2](0) NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Complaints] ADD  CONSTRAINT [PK_Complaints] PRIMARY KEY CLUSTERED 
(
	[ComplaintID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Complaints]  WITH CHECK ADD  CONSTRAINT [CK_Complaints_Category] CHECK  (([Category]=N'Other' OR [Category]=N'Administration' OR [Category]=N'Hostel' OR [Category]=N'Library' OR [Category]=N'Classroom' OR [Category]=N'Water' OR [Category]=N'Electricity' OR [Category]=N'IT'))
ALTER TABLE [dbo].[Complaints] CHECK CONSTRAINT [CK_Complaints_Category]
GO
ALTER TABLE [dbo].[Complaints]  WITH CHECK ADD  CONSTRAINT [CK_Complaints_ClosedAt] CHECK  (([ClosedAt] IS NULL OR [ClosedAt]>=[CreatedAt]))
ALTER TABLE [dbo].[Complaints] CHECK CONSTRAINT [CK_Complaints_ClosedAt]
GO
ALTER TABLE [dbo].[Complaints]  WITH CHECK ADD  CONSTRAINT [CK_Complaints_Description] CHECK  ((len(ltrim(rtrim([Description])))>(0)))
ALTER TABLE [dbo].[Complaints] CHECK CONSTRAINT [CK_Complaints_Description]
GO
ALTER TABLE [dbo].[Complaints]  WITH CHECK ADD  CONSTRAINT [CK_Complaints_Priority] CHECK  (([Priority]=N'Urgent' OR [Priority]=N'High' OR [Priority]=N'Normal' OR [Priority]=N'Low'))
ALTER TABLE [dbo].[Complaints] CHECK CONSTRAINT [CK_Complaints_Priority]
GO
ALTER TABLE [dbo].[Complaints]  WITH CHECK ADD  CONSTRAINT [CK_Complaints_ResolvedAt] CHECK  (([ResolvedAt] IS NULL OR [ResolvedAt]>=[CreatedAt]))
ALTER TABLE [dbo].[Complaints] CHECK CONSTRAINT [CK_Complaints_ResolvedAt]
GO
ALTER TABLE [dbo].[Complaints]  WITH CHECK ADD  CONSTRAINT [CK_Complaints_Status] CHECK  (([Status]=N'Closed' OR [Status]=N'Resolved' OR [Status]=N'InProgress' OR [Status]=N'Assigned' OR [Status]=N'UnderReview' OR [Status]=N'Submitted'))
ALTER TABLE [dbo].[Complaints] CHECK CONSTRAINT [CK_Complaints_Status]
GO
ALTER TABLE [dbo].[Complaints]  WITH CHECK ADD  CONSTRAINT [CK_Complaints_Title] CHECK  ((len(ltrim(rtrim([Title])))>(0)))
ALTER TABLE [dbo].[Complaints] CHECK CONSTRAINT [CK_Complaints_Title]
GO
ALTER TABLE [dbo].[Complaints] ADD  CONSTRAINT [DF_Complaints_Priority]  DEFAULT (N'Normal') FOR [Priority]
GO
ALTER TABLE [dbo].[Complaints] ADD  CONSTRAINT [DF_Complaints_Status]  DEFAULT (N'Submitted') FOR [Status]
GO
ALTER TABLE [dbo].[Complaints] ADD  CONSTRAINT [DF_Complaints_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO

CREATE NONCLUSTERED INDEX [IX_Complaints_Department_Status] ON [dbo].[Complaints]
(
	[DepartmentID] ASC,
	[Status] ASC,
	[CreatedAt] DESC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE NONCLUSTERED INDEX [IX_Complaints_User_CreatedAt] ON [dbo].[Complaints]
(
	[UserID] ASC,
	[CreatedAt] DESC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[ContentReports](
	[ReportID] [bigint] IDENTITY(1,1) NOT NULL,
	[PostID] [bigint] NOT NULL,
	[ReportedByUserID] [bigint] NOT NULL,
	[Reason] [nvarchar](500) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[ReportStatus] [nvarchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[ReviewedByUserID] [bigint] NULL,
	[ReviewedAt] [datetime2](0) NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[ContentReports] ADD  CONSTRAINT [PK_ContentReports] PRIMARY KEY CLUSTERED 
(
	[ReportID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ContentReports] ADD  CONSTRAINT [UQ_ContentReports_Post_Reporter] UNIQUE NONCLUSTERED 
(
	[PostID] ASC,
	[ReportedByUserID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ContentReports]  WITH CHECK ADD  CONSTRAINT [CK_ContentReports_Reason] CHECK  ((len(ltrim(rtrim([Reason])))>(0)))
ALTER TABLE [dbo].[ContentReports] CHECK CONSTRAINT [CK_ContentReports_Reason]
GO
ALTER TABLE [dbo].[ContentReports]  WITH CHECK ADD  CONSTRAINT [CK_ContentReports_Status] CHECK  (([ReportStatus]=N'ActionTaken' OR [ReportStatus]=N'Dismissed' OR [ReportStatus]=N'Reviewed' OR [ReportStatus]=N'Pending'))
ALTER TABLE [dbo].[ContentReports] CHECK CONSTRAINT [CK_ContentReports_Status]
GO
ALTER TABLE [dbo].[ContentReports] ADD  CONSTRAINT [DF_ContentReports_Status]  DEFAULT (N'Pending') FOR [ReportStatus]
GO
ALTER TABLE [dbo].[ContentReports] ADD  CONSTRAINT [DF_ContentReports_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE TABLE [dbo].[ConversationParticipants](
	[ConversationParticipantID] [bigint] IDENTITY(1,1) NOT NULL,
	[ConversationID] [bigint] NOT NULL,
	[UserID] [bigint] NOT NULL,
	[LastReadMessageID] [bigint] NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[ConversationParticipants] ADD  CONSTRAINT [PK_ConversationParticipants] PRIMARY KEY CLUSTERED 
(
	[ConversationParticipantID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ConversationParticipants] ADD  CONSTRAINT [UQ_ConversationParticipants_Conversation_User] UNIQUE NONCLUSTERED 
(
	[ConversationID] ASC,
	[UserID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ConversationParticipants] ADD  CONSTRAINT [DF_ConversationParticipants_LastReadMessageID]  DEFAULT ((0)) FOR [LastReadMessageID]
GO
ALTER TABLE [dbo].[ConversationParticipants] ADD  CONSTRAINT [DF_ConversationParticipants_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE NONCLUSTERED INDEX [IX_ConversationParticipants_User_Conversation] ON [dbo].[ConversationParticipants]
(
	[UserID] ASC,
	[ConversationID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[Conversations](
	[ConversationID] [bigint] IDENTITY(1,1) NOT NULL,
	[Participant1UserID] [bigint] NOT NULL,
	[Participant2UserID] [bigint] NOT NULL,
	[UniversityID] [bigint] NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL,
	[LastActivityAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Conversations] ADD  CONSTRAINT [PK_Conversations] PRIMARY KEY CLUSTERED 
(
	[ConversationID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Conversations] ADD  CONSTRAINT [UQ_Conversations_Participants] UNIQUE NONCLUSTERED 
(
	[Participant1UserID] ASC,
	[Participant2UserID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Conversations]  WITH CHECK ADD  CONSTRAINT [CK_Conversations_Participants] CHECK  (([Participant1UserID]<[Participant2UserID]))
ALTER TABLE [dbo].[Conversations] CHECK CONSTRAINT [CK_Conversations_Participants]
GO
ALTER TABLE [dbo].[Conversations] ADD  CONSTRAINT [DF_Conversations_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Conversations] ADD  CONSTRAINT [DF_Conversations_LastActivityAt]  DEFAULT (sysutcdatetime()) FOR [LastActivityAt]
GO
CREATE TABLE [dbo].[Departments](
	[DepartmentID] [bigint] IDENTITY(1,1) NOT NULL,
	[UniversityID] [bigint] NOT NULL,
	[DepartmentName] [nvarchar](120) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[DepartmentCode] [nvarchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[IsActive] [bit] NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Departments] ADD  CONSTRAINT [PK_Departments] PRIMARY KEY CLUSTERED 
(
	[DepartmentID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Departments] ADD  CONSTRAINT [UQ_Departments_ID_University] UNIQUE NONCLUSTERED 
(
	[DepartmentID] ASC,
	[UniversityID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO

ALTER TABLE [dbo].[Departments] ADD  CONSTRAINT [UQ_Departments_University_Code] UNIQUE NONCLUSTERED 
(
	[UniversityID] ASC,
	[DepartmentCode] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Departments] ADD  CONSTRAINT [DF_Departments_IsActive]  DEFAULT ((1)) FOR [IsActive]
GO
ALTER TABLE [dbo].[Departments] ADD  CONSTRAINT [DF_Departments_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE TABLE [dbo].[ListingImages](
	[ImageID] [bigint] IDENTITY(1,1) NOT NULL,
	[ListingID] [bigint] NOT NULL,
	[ImageUrl] [nvarchar](1000) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[DisplayOrder] [smallint] NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[ListingImages] ADD  CONSTRAINT [PK_ListingImages] PRIMARY KEY CLUSTERED 
(
	[ImageID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ListingImages]  WITH CHECK ADD  CONSTRAINT [CK_ListingImages_DisplayOrder] CHECK  (([DisplayOrder]>=(0)))
ALTER TABLE [dbo].[ListingImages] CHECK CONSTRAINT [CK_ListingImages_DisplayOrder]
GO
ALTER TABLE [dbo].[ListingImages] ADD  CONSTRAINT [DF_ListingImages_DisplayOrder]  DEFAULT ((0)) FOR [DisplayOrder]
GO
ALTER TABLE [dbo].[ListingImages] ADD  CONSTRAINT [DF_ListingImages_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE TABLE [dbo].[MarketplaceCategories](
	[CategoryID] [int] IDENTITY(1,1) NOT NULL,
	[CategoryName] [nvarchar](80) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[IsActive] [bit] NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[MarketplaceCategories] ADD  CONSTRAINT [PK_MarketplaceCategories] PRIMARY KEY CLUSTERED 
(
	[CategoryID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO

ALTER TABLE [dbo].[MarketplaceCategories] ADD  CONSTRAINT [UQ_MarketplaceCategories_CategoryName] UNIQUE NONCLUSTERED 
(
	[CategoryName] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[MarketplaceCategories] ADD  CONSTRAINT [DF_MarketplaceCategories_IsActive]  DEFAULT ((1)) FOR [IsActive]
GO
CREATE TABLE [dbo].[MarketplaceListings](
	[ListingID] [bigint] IDENTITY(1,1) NOT NULL,
	[SellerUserID] [bigint] NOT NULL,
	[CategoryID] [int] NOT NULL,
	[Title] [nvarchar](150) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Description] [nvarchar](2000) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[Price] [decimal](12, 2) NOT NULL,
	[ItemCondition] [nvarchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[ListingStatus] [nvarchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[ContactPhone] [nvarchar](25) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[CreatedAt] [datetime2](0) NOT NULL,
	[UpdatedAt] [datetime2](0) NULL,
	[IsDeleted] [bit] NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[MarketplaceListings] ADD  CONSTRAINT [PK_MarketplaceListings] PRIMARY KEY CLUSTERED 
(
	[ListingID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[MarketplaceListings]  WITH CHECK ADD  CONSTRAINT [CK_MarketplaceListings_Condition] CHECK  (([ItemCondition]=N'Poor' OR [ItemCondition]=N'Fair' OR [ItemCondition]=N'Good' OR [ItemCondition]=N'LikeNew' OR [ItemCondition]=N'New'))
ALTER TABLE [dbo].[MarketplaceListings] CHECK CONSTRAINT [CK_MarketplaceListings_Condition]
GO
ALTER TABLE [dbo].[MarketplaceListings]  WITH CHECK ADD  CONSTRAINT [CK_MarketplaceListings_Price] CHECK  (([Price]>=(0)))
ALTER TABLE [dbo].[MarketplaceListings] CHECK CONSTRAINT [CK_MarketplaceListings_Price]
GO
ALTER TABLE [dbo].[MarketplaceListings]  WITH CHECK ADD  CONSTRAINT [CK_MarketplaceListings_Status] CHECK  (([ListingStatus]=N'Removed' OR [ListingStatus]=N'Sold' OR [ListingStatus]=N'Reserved' OR [ListingStatus]=N'Available'))
ALTER TABLE [dbo].[MarketplaceListings] CHECK CONSTRAINT [CK_MarketplaceListings_Status]
GO
ALTER TABLE [dbo].[MarketplaceListings]  WITH CHECK ADD  CONSTRAINT [CK_MarketplaceListings_Title] CHECK  ((len(ltrim(rtrim([Title])))>(0)))
ALTER TABLE [dbo].[MarketplaceListings] CHECK CONSTRAINT [CK_MarketplaceListings_Title]
GO
ALTER TABLE [dbo].[MarketplaceListings] ADD  CONSTRAINT [DF_MarketplaceListings_Status]  DEFAULT (N'Available') FOR [ListingStatus]
GO
ALTER TABLE [dbo].[MarketplaceListings] ADD  CONSTRAINT [DF_MarketplaceListings_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[MarketplaceListings] ADD  CONSTRAINT [DF_MarketplaceListings_IsDeleted]  DEFAULT ((0)) FOR [IsDeleted]
GO

CREATE NONCLUSTERED INDEX [IX_MarketplaceListings_Category_Status] ON [dbo].[MarketplaceListings]
(
	[CategoryID] ASC,
	[ListingStatus] ASC,
	[CreatedAt] DESC
)
INCLUDE([Title],[Price],[SellerUserID],[IsDeleted]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[Messages](
	[MessageID] [bigint] IDENTITY(1,1) NOT NULL,
	[ConversationID] [bigint] NOT NULL,
	[SenderUserID] [bigint] NOT NULL,
	[Content] [nvarchar](2000) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Messages] ADD  CONSTRAINT [PK_Messages] PRIMARY KEY CLUSTERED 
(
	[MessageID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Messages] ADD  CONSTRAINT [DF_Messages_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE NONCLUSTERED INDEX [IX_Messages_Conversation_MessageID] ON [dbo].[Messages]
(
	[ConversationID] ASC,
	[MessageID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[Notifications](
	[NotificationID] [bigint] IDENTITY(1,1) NOT NULL,
	[UserID] [bigint] NOT NULL,
	[Title] [nvarchar](150) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Message] [nvarchar](1000) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[NotificationType] [nvarchar](40) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[ReferenceID] [bigint] NULL,
	[IsRead] [bit] NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Notifications] ADD  CONSTRAINT [PK_Notifications] PRIMARY KEY CLUSTERED 
(
	[NotificationID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Notifications]  WITH CHECK ADD  CONSTRAINT [CK_Notifications_Type] CHECK  (([NotificationType]=N'General' OR [NotificationType]=N'Marketplace' OR [NotificationType]=N'ProjectUpdate' OR [NotificationType]=N'ProjectApplication' OR [NotificationType]=N'ComplaintUpdate' OR [NotificationType]=N'Announcement'))
ALTER TABLE [dbo].[Notifications] CHECK CONSTRAINT [CK_Notifications_Type]
GO
ALTER TABLE [dbo].[Notifications] ADD  CONSTRAINT [DF_Notifications_IsRead]  DEFAULT ((0)) FOR [IsRead]
GO
ALTER TABLE [dbo].[Notifications] ADD  CONSTRAINT [DF_Notifications_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE NONCLUSTERED INDEX [IX_Notifications_User_Read_CreatedAt] ON [dbo].[Notifications]
(
	[UserID] ASC,
	[IsRead] ASC,
	[CreatedAt] DESC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[PostAttachments](
	[AttachmentID] [bigint] IDENTITY(1,1) NOT NULL,
	[PostID] [bigint] NOT NULL,
	[FileUrl] [nvarchar](1000) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[FileType] [nvarchar](50) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[PostAttachments] ADD  CONSTRAINT [PK_PostAttachments] PRIMARY KEY CLUSTERED 
(
	[AttachmentID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[PostAttachments] ADD  CONSTRAINT [DF_PostAttachments_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE TABLE [dbo].[PostComments](
	[CommentID] [bigint] IDENTITY(1,1) NOT NULL,
	[PostID] [bigint] NOT NULL,
	[UserID] [bigint] NOT NULL,
	[CommentText] [nvarchar](1000) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL,
	[UpdatedAt] [datetime2](0) NULL,
	[IsDeleted] [bit] NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[PostComments] ADD  CONSTRAINT [PK_PostComments] PRIMARY KEY CLUSTERED 
(
	[CommentID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[PostComments]  WITH CHECK ADD  CONSTRAINT [CK_PostComments_Text] CHECK  ((len(ltrim(rtrim([CommentText])))>(0)))
ALTER TABLE [dbo].[PostComments] CHECK CONSTRAINT [CK_PostComments_Text]
GO
ALTER TABLE [dbo].[PostComments] ADD  CONSTRAINT [DF_PostComments_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[PostComments] ADD  CONSTRAINT [DF_PostComments_IsDeleted]  DEFAULT ((0)) FOR [IsDeleted]
GO
CREATE NONCLUSTERED INDEX [IX_PostComments_Post_CreatedAt] ON [dbo].[PostComments]
(
	[PostID] ASC,
	[CreatedAt] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[PostLikes](
	[PostLikeID] [bigint] IDENTITY(1,1) NOT NULL,
	[PostID] [bigint] NOT NULL,
	[UserID] [bigint] NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[PostLikes] ADD  CONSTRAINT [PK_PostLikes] PRIMARY KEY CLUSTERED 
(
	[PostLikeID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[PostLikes] ADD  CONSTRAINT [UQ_PostLikes_Post_User] UNIQUE NONCLUSTERED 
(
	[PostID] ASC,
	[UserID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[PostLikes] ADD  CONSTRAINT [DF_PostLikes_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE NONCLUSTERED INDEX [IX_PostLikes_PostID] ON [dbo].[PostLikes]
(
	[PostID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[Posts](
	[PostID] [bigint] IDENTITY(1,1) NOT NULL,
	[UserID] [bigint] NOT NULL,
	[PostType] [nvarchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Title] [nvarchar](200) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[Content] [nvarchar](3000) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL,
	[UpdatedAt] [datetime2](0) NULL,
	[IsDeleted] [bit] NOT NULL,
	[IsHidden] [bit] NOT NULL,
	[Category] [nvarchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ImageUrl] [nvarchar](500) COLLATE SQL_Latin1_General_CP1_CI_AS NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Posts] ADD  CONSTRAINT [PK_Posts] PRIMARY KEY CLUSTERED 
(
	[PostID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Posts]  WITH CHECK ADD  CONSTRAINT [CK_Posts_Content] CHECK  ((len(ltrim(rtrim([Content])))>(0)))
ALTER TABLE [dbo].[Posts] CHECK CONSTRAINT [CK_Posts_Content]
GO
ALTER TABLE [dbo].[Posts]  WITH CHECK ADD  CONSTRAINT [CK_Posts_PostType] CHECK  (([PostType]=N'Announcement' OR [PostType]=N'Community'))
ALTER TABLE [dbo].[Posts] CHECK CONSTRAINT [CK_Posts_PostType]
GO
ALTER TABLE [dbo].[Posts] ADD  CONSTRAINT [DF_Posts_PostType]  DEFAULT (N'Community') FOR [PostType]
GO
ALTER TABLE [dbo].[Posts] ADD  CONSTRAINT [DF_Posts_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
ALTER TABLE [dbo].[Posts] ADD  CONSTRAINT [DF_Posts_IsDeleted]  DEFAULT ((0)) FOR [IsDeleted]
GO
ALTER TABLE [dbo].[Posts] ADD  CONSTRAINT [DF_Posts_IsHidden]  DEFAULT ((0)) FOR [IsHidden]
GO
CREATE NONCLUSTERED INDEX [IX_Posts_CreatedAt] ON [dbo].[Posts]
(
	[CreatedAt] DESC
)
INCLUDE([UserID],[PostType],[IsHidden],[IsDeleted]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[ProjectApplications](
	[ApplicationID] [bigint] IDENTITY(1,1) NOT NULL,
	[ProjectID] [bigint] NOT NULL,
	[ApplicantUserID] [bigint] NOT NULL,
	[ApplicationMessage] [nvarchar](1000) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ApplicationStatus] [nvarchar](12) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[AppliedAt] [datetime2](0) NOT NULL,
	[ReviewedAt] [datetime2](0) NULL,
	[ReviewedByUserID] [bigint] NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[ProjectApplications] ADD  CONSTRAINT [PK_ProjectApplications] PRIMARY KEY CLUSTERED 
(
	[ApplicationID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ProjectApplications] ADD  CONSTRAINT [UQ_ProjectApplications_Project_Applicant] UNIQUE NONCLUSTERED 
(
	[ProjectID] ASC,
	[ApplicantUserID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ProjectApplications]  WITH CHECK ADD  CONSTRAINT [CK_ProjectApplications_Status] CHECK  (([ApplicationStatus]=N'Withdrawn' OR [ApplicationStatus]=N'Rejected' OR [ApplicationStatus]=N'Accepted' OR [ApplicationStatus]=N'Pending'))
ALTER TABLE [dbo].[ProjectApplications] CHECK CONSTRAINT [CK_ProjectApplications_Status]
GO
ALTER TABLE [dbo].[ProjectApplications] ADD  CONSTRAINT [DF_ProjectApplications_Status]  DEFAULT (N'Pending') FOR [ApplicationStatus]
GO
ALTER TABLE [dbo].[ProjectApplications] ADD  CONSTRAINT [DF_ProjectApplications_AppliedAt]  DEFAULT (sysutcdatetime()) FOR [AppliedAt]
GO

CREATE NONCLUSTERED INDEX [IX_ProjectApplications_Project_Status] ON [dbo].[ProjectApplications]
(
	[ProjectID] ASC,
	[ApplicationStatus] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[ProjectMembers](
	[ProjectMemberID] [bigint] IDENTITY(1,1) NOT NULL,
	[ProjectID] [bigint] NOT NULL,
	[UserID] [bigint] NOT NULL,
	[JoinedAt] [datetime2](0) NOT NULL,
	[MembershipRole] [nvarchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[ProjectMembers] ADD  CONSTRAINT [PK_ProjectMembers] PRIMARY KEY CLUSTERED 
(
	[ProjectMemberID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ProjectMembers] ADD  CONSTRAINT [UQ_ProjectMembers_Project_User] UNIQUE NONCLUSTERED 
(
	[ProjectID] ASC,
	[UserID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ProjectMembers]  WITH CHECK ADD  CONSTRAINT [CK_ProjectMembers_Role] CHECK  (([MembershipRole]=N'Member' OR [MembershipRole]=N'Owner'))
ALTER TABLE [dbo].[ProjectMembers] CHECK CONSTRAINT [CK_ProjectMembers_Role]
GO
ALTER TABLE [dbo].[ProjectMembers] ADD  CONSTRAINT [DF_ProjectMembers_JoinedAt]  DEFAULT (sysutcdatetime()) FOR [JoinedAt]
GO
ALTER TABLE [dbo].[ProjectMembers] ADD  CONSTRAINT [DF_ProjectMembers_Role]  DEFAULT (N'Member') FOR [MembershipRole]
GO
CREATE NONCLUSTERED INDEX [IX_ProjectMembers_ProjectID] ON [dbo].[ProjectMembers]
(
	[ProjectID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[ProjectRequiredSkills](
	[ProjectRequiredSkillID] [bigint] IDENTITY(1,1) NOT NULL,
	[ProjectID] [bigint] NOT NULL,
	[SkillID] [int] NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[ProjectRequiredSkills] ADD  CONSTRAINT [PK_ProjectRequiredSkills] PRIMARY KEY CLUSTERED 
(
	[ProjectRequiredSkillID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[ProjectRequiredSkills] ADD  CONSTRAINT [UQ_ProjectRequiredSkills_Project_Skill] UNIQUE NONCLUSTERED 
(
	[ProjectID] ASC,
	[SkillID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[Projects](
	[ProjectID] [bigint] IDENTITY(1,1) NOT NULL,
	[OwnerUserID] [bigint] NOT NULL,
	[Title] [nvarchar](180) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Description] [nvarchar](3000) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[ProjectType] [nvarchar](15) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[TeamCapacity] [tinyint] NOT NULL,
	[ProjectStatus] [nvarchar](15) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL,
	[UpdatedAt] [datetime2](0) NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Projects] ADD  CONSTRAINT [PK_Projects] PRIMARY KEY CLUSTERED 
(
	[ProjectID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Projects]  WITH CHECK ADD  CONSTRAINT [CK_Projects_Description] CHECK  ((len(ltrim(rtrim([Description])))>(0)))
ALTER TABLE [dbo].[Projects] CHECK CONSTRAINT [CK_Projects_Description]
GO
ALTER TABLE [dbo].[Projects]  WITH CHECK ADD  CONSTRAINT [CK_Projects_Status] CHECK  (([ProjectStatus]=N'Cancelled' OR [ProjectStatus]=N'Completed' OR [ProjectStatus]=N'InProgress' OR [ProjectStatus]=N'Open'))
ALTER TABLE [dbo].[Projects] CHECK CONSTRAINT [CK_Projects_Status]
GO
ALTER TABLE [dbo].[Projects]  WITH CHECK ADD  CONSTRAINT [CK_Projects_TeamCapacity] CHECK  (([TeamCapacity]>=(1) AND [TeamCapacity]<=(30)))
ALTER TABLE [dbo].[Projects] CHECK CONSTRAINT [CK_Projects_TeamCapacity]
GO
ALTER TABLE [dbo].[Projects]  WITH CHECK ADD  CONSTRAINT [CK_Projects_Title] CHECK  ((len(ltrim(rtrim([Title])))>(0)))
ALTER TABLE [dbo].[Projects] CHECK CONSTRAINT [CK_Projects_Title]
GO
ALTER TABLE [dbo].[Projects]  WITH CHECK ADD  CONSTRAINT [CK_Projects_Type] CHECK  (([ProjectType]=N'Startup' OR [ProjectType]=N'Research' OR [ProjectType]=N'Personal' OR [ProjectType]=N'Academic'))
ALTER TABLE [dbo].[Projects] CHECK CONSTRAINT [CK_Projects_Type]
GO
ALTER TABLE [dbo].[Projects] ADD  CONSTRAINT [DF_Projects_Status]  DEFAULT (N'Open') FOR [ProjectStatus]
GO
ALTER TABLE [dbo].[Projects] ADD  CONSTRAINT [DF_Projects_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO

CREATE NONCLUSTERED INDEX [IX_Projects_Status_CreatedAt] ON [dbo].[Projects]
(
	[ProjectStatus] ASC,
	[CreatedAt] DESC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[Roles](
	[RoleID] [int] IDENTITY(1,1) NOT NULL,
	[RoleName] [nvarchar](50) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Description] [nvarchar](250) COLLATE SQL_Latin1_General_CP1_CI_AS NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Roles] ADD  CONSTRAINT [PK_Roles] PRIMARY KEY CLUSTERED 
(
	[RoleID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO

ALTER TABLE [dbo].[Roles] ADD  CONSTRAINT [UQ_Roles_RoleName] UNIQUE NONCLUSTERED 
(
	[RoleName] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
CREATE TABLE [dbo].[Skills](
	[SkillID] [int] IDENTITY(1,1) NOT NULL,
	[SkillName] [nvarchar](80) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[IsActive] [bit] NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Skills] ADD  CONSTRAINT [PK_Skills] PRIMARY KEY CLUSTERED 
(
	[SkillID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO

ALTER TABLE [dbo].[Skills] ADD  CONSTRAINT [UQ_Skills_SkillName] UNIQUE NONCLUSTERED 
(
	[SkillName] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Skills] ADD  CONSTRAINT [DF_Skills_IsActive]  DEFAULT ((1)) FOR [IsActive]
GO
CREATE TABLE [dbo].[StudentProfiles](
	[UserID] [bigint] NOT NULL,
	[DegreeProgram] [nvarchar](120) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[Semester] [tinyint] NULL,
	[Bio] [nvarchar](1000) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[GraduationYear] [smallint] NULL,
	[CreatedAt] [datetime2](0) NOT NULL,
	[UpdatedAt] [datetime2](0) NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[StudentProfiles] ADD  CONSTRAINT [PK_StudentProfiles] PRIMARY KEY CLUSTERED 
(
	[UserID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[StudentProfiles]  WITH CHECK ADD  CONSTRAINT [CK_StudentProfiles_GraduationYear] CHECK  (([GraduationYear] IS NULL OR [GraduationYear]>=(2000) AND [GraduationYear]<=(2100)))
ALTER TABLE [dbo].[StudentProfiles] CHECK CONSTRAINT [CK_StudentProfiles_GraduationYear]
GO
ALTER TABLE [dbo].[StudentProfiles]  WITH CHECK ADD  CONSTRAINT [CK_StudentProfiles_Semester] CHECK  (([Semester] IS NULL OR [Semester]>=(1) AND [Semester]<=(8)))
ALTER TABLE [dbo].[StudentProfiles] CHECK CONSTRAINT [CK_StudentProfiles_Semester]
GO
ALTER TABLE [dbo].[StudentProfiles] ADD  CONSTRAINT [DF_StudentProfiles_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE TABLE [dbo].[StudentSkills](
	[StudentSkillID] [bigint] IDENTITY(1,1) NOT NULL,
	[UserID] [bigint] NOT NULL,
	[SkillID] [int] NOT NULL,
	[ProficiencyLevel] [nvarchar](15) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[StudentSkills] ADD  CONSTRAINT [PK_StudentSkills] PRIMARY KEY CLUSTERED 
(
	[StudentSkillID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[StudentSkills] ADD  CONSTRAINT [UQ_StudentSkills_User_Skill] UNIQUE NONCLUSTERED 
(
	[UserID] ASC,
	[SkillID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[StudentSkills]  WITH CHECK ADD  CONSTRAINT [CK_StudentSkills_Proficiency] CHECK  (([ProficiencyLevel]=N'Advanced' OR [ProficiencyLevel]=N'Intermediate' OR [ProficiencyLevel]=N'Beginner'))
ALTER TABLE [dbo].[StudentSkills] CHECK CONSTRAINT [CK_StudentSkills_Proficiency]
GO
ALTER TABLE [dbo].[StudentSkills] ADD  CONSTRAINT [DF_StudentSkills_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE TABLE [dbo].[Universities](
	[UniversityID] [bigint] IDENTITY(1,1) NOT NULL,
	[UniversityName] [nvarchar](150) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[UniversityCode] [nvarchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Address] [nvarchar](250) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[City] [nvarchar](100) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[IsActive] [bit] NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Universities] ADD  CONSTRAINT [PK_Universities] PRIMARY KEY CLUSTERED 
(
	[UniversityID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO

ALTER TABLE [dbo].[Universities] ADD  CONSTRAINT [UQ_Universities_UniversityCode] UNIQUE NONCLUSTERED 
(
	[UniversityCode] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Universities] ADD  CONSTRAINT [DF_Universities_IsActive]  DEFAULT ((1)) FOR [IsActive]
GO
ALTER TABLE [dbo].[Universities] ADD  CONSTRAINT [DF_Universities_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE TABLE [dbo].[UserRoles](
	[UserRoleID] [bigint] IDENTITY(1,1) NOT NULL,
	[UserID] [bigint] NOT NULL,
	[RoleID] [int] NOT NULL,
	[AssignedAt] [datetime2](0) NOT NULL,
	[AssignedBy] [bigint] NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[UserRoles] ADD  CONSTRAINT [PK_UserRoles] PRIMARY KEY CLUSTERED 
(
	[UserRoleID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[UserRoles] ADD  CONSTRAINT [UQ_UserRoles_User_Role] UNIQUE NONCLUSTERED 
(
	[UserID] ASC,
	[RoleID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[UserRoles] ADD  CONSTRAINT [DF_UserRoles_AssignedAt]  DEFAULT (sysutcdatetime()) FOR [AssignedAt]
GO
CREATE TABLE [dbo].[Users](
	[UserID] [bigint] IDENTITY(1,1) NOT NULL,
	[UniversityID] [bigint] NOT NULL,
	[DepartmentID] [bigint] NULL,
	[RegistrationNo] [nvarchar](40) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[FullName] [nvarchar](120) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Email] [nvarchar](150) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[PasswordHash] [nvarchar](255) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[PhoneNumber] [nvarchar](25) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ProfileImageUrl] [nvarchar](500) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[AccountStatus] [nvarchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[IsActive] [bit] NOT NULL,
	[CreatedAt] [datetime2](0) NOT NULL,
	[UpdatedAt] [datetime2](0) NULL
) ON [PRIMARY]

GO
ALTER TABLE [dbo].[Users] ADD  CONSTRAINT [PK_Users] PRIMARY KEY CLUSTERED 
(
	[UserID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Users] ADD  CONSTRAINT [UQ_Users_ID_Department] UNIQUE NONCLUSTERED 
(
	[UserID] ASC,
	[DepartmentID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Users] ADD  CONSTRAINT [UQ_Users_ID_University] UNIQUE NONCLUSTERED 
(
	[UserID] ASC,
	[UniversityID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO

ALTER TABLE [dbo].[Users] ADD  CONSTRAINT [UQ_Users_University_Email] UNIQUE NONCLUSTERED 
(
	[UniversityID] ASC,
	[Email] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO

ALTER TABLE [dbo].[Users] ADD  CONSTRAINT [UQ_Users_University_RegistrationNo] UNIQUE NONCLUSTERED 
(
	[UniversityID] ASC,
	[RegistrationNo] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Users]  WITH CHECK ADD  CONSTRAINT [CK_Users_AccountStatus] CHECK  (([AccountStatus]=N'Suspended' OR [AccountStatus]=N'Rejected' OR [AccountStatus]=N'Approved' OR [AccountStatus]=N'Pending'))
ALTER TABLE [dbo].[Users] CHECK CONSTRAINT [CK_Users_AccountStatus]
GO
ALTER TABLE [dbo].[Users] ADD  CONSTRAINT [DF_Users_AccountStatus]  DEFAULT (N'Pending') FOR [AccountStatus]
GO
ALTER TABLE [dbo].[Users] ADD  CONSTRAINT [DF_Users_IsActive]  DEFAULT ((1)) FOR [IsActive]
GO
ALTER TABLE [dbo].[Users] ADD  CONSTRAINT [DF_Users_CreatedAt]  DEFAULT (sysutcdatetime()) FOR [CreatedAt]
GO
CREATE NONCLUSTERED INDEX [IX_Users_University_Department] ON [dbo].[Users]
(
	[UniversityID] ASC,
	[DepartmentID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/* Foreign keys (scripted after all tables so parent tables exist) */
ALTER TABLE [dbo].[AuditLogs]  WITH CHECK ADD  CONSTRAINT [FK_AuditLogs_Users] FOREIGN KEY([UserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[AuditLogs] CHECK CONSTRAINT [FK_AuditLogs_Users]
GO
ALTER TABLE [dbo].[ComplaintAttachments]  WITH CHECK ADD  CONSTRAINT [FK_ComplaintAttachments_Complaints] FOREIGN KEY([ComplaintID])
REFERENCES [dbo].[Complaints] ([ComplaintID])
ALTER TABLE [dbo].[ComplaintAttachments] CHECK CONSTRAINT [FK_ComplaintAttachments_Complaints]
GO
ALTER TABLE [dbo].[ComplaintHistory]  WITH CHECK ADD  CONSTRAINT [FK_ComplaintHistory_Complaints] FOREIGN KEY([ComplaintID])
REFERENCES [dbo].[Complaints] ([ComplaintID])
ALTER TABLE [dbo].[ComplaintHistory] CHECK CONSTRAINT [FK_ComplaintHistory_Complaints]
GO
ALTER TABLE [dbo].[ComplaintHistory]  WITH CHECK ADD  CONSTRAINT [FK_ComplaintHistory_Users] FOREIGN KEY([ChangedByUserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[ComplaintHistory] CHECK CONSTRAINT [FK_ComplaintHistory_Users]
GO
ALTER TABLE [dbo].[ComplaintResponses]  WITH CHECK ADD  CONSTRAINT [FK_ComplaintResponses_Complaints] FOREIGN KEY([ComplaintID])
REFERENCES [dbo].[Complaints] ([ComplaintID])
ALTER TABLE [dbo].[ComplaintResponses] CHECK CONSTRAINT [FK_ComplaintResponses_Complaints]
GO
ALTER TABLE [dbo].[ComplaintResponses]  WITH CHECK ADD  CONSTRAINT [FK_ComplaintResponses_Users] FOREIGN KEY([UserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[ComplaintResponses] CHECK CONSTRAINT [FK_ComplaintResponses_Users]
GO
ALTER TABLE [dbo].[Complaints]  WITH CHECK ADD  CONSTRAINT [FK_Complaints_Assignee_Department] FOREIGN KEY([AssignedToUserID], [DepartmentID])
REFERENCES [dbo].[Users] ([UserID], [DepartmentID])
ALTER TABLE [dbo].[Complaints] CHECK CONSTRAINT [FK_Complaints_Assignee_Department]
GO
ALTER TABLE [dbo].[Complaints]  WITH CHECK ADD  CONSTRAINT [FK_Complaints_Departments] FOREIGN KEY([DepartmentID])
REFERENCES [dbo].[Departments] ([DepartmentID])
ALTER TABLE [dbo].[Complaints] CHECK CONSTRAINT [FK_Complaints_Departments]
GO
ALTER TABLE [dbo].[Complaints]  WITH CHECK ADD  CONSTRAINT [FK_Complaints_Users] FOREIGN KEY([UserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[Complaints] CHECK CONSTRAINT [FK_Complaints_Users]
GO
ALTER TABLE [dbo].[ContentReports]  WITH CHECK ADD  CONSTRAINT [FK_ContentReports_Posts] FOREIGN KEY([PostID])
REFERENCES [dbo].[Posts] ([PostID])
ALTER TABLE [dbo].[ContentReports] CHECK CONSTRAINT [FK_ContentReports_Posts]
GO
ALTER TABLE [dbo].[ContentReports]  WITH CHECK ADD  CONSTRAINT [FK_ContentReports_Reporter] FOREIGN KEY([ReportedByUserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[ContentReports] CHECK CONSTRAINT [FK_ContentReports_Reporter]
GO
ALTER TABLE [dbo].[ContentReports]  WITH CHECK ADD  CONSTRAINT [FK_ContentReports_Reviewer] FOREIGN KEY([ReviewedByUserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[ContentReports] CHECK CONSTRAINT [FK_ContentReports_Reviewer]
GO
ALTER TABLE [dbo].[ConversationParticipants]  WITH CHECK ADD  CONSTRAINT [FK_ConversationParticipants_Conversations] FOREIGN KEY([ConversationID])
REFERENCES [dbo].[Conversations] ([ConversationID])
ALTER TABLE [dbo].[ConversationParticipants] CHECK CONSTRAINT [FK_ConversationParticipants_Conversations]
GO
ALTER TABLE [dbo].[ConversationParticipants]  WITH CHECK ADD  CONSTRAINT [FK_ConversationParticipants_Users] FOREIGN KEY([UserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[ConversationParticipants] CHECK CONSTRAINT [FK_ConversationParticipants_Users]
GO
ALTER TABLE [dbo].[Conversations]  WITH CHECK ADD  CONSTRAINT [FK_Conversations_Participant1_Users] FOREIGN KEY([Participant1UserID], [UniversityID])
REFERENCES [dbo].[Users] ([UserID], [UniversityID])
ALTER TABLE [dbo].[Conversations] CHECK CONSTRAINT [FK_Conversations_Participant1_Users]
GO
ALTER TABLE [dbo].[Conversations]  WITH CHECK ADD  CONSTRAINT [FK_Conversations_Participant2_Users] FOREIGN KEY([Participant2UserID], [UniversityID])
REFERENCES [dbo].[Users] ([UserID], [UniversityID])
ALTER TABLE [dbo].[Conversations] CHECK CONSTRAINT [FK_Conversations_Participant2_Users]
GO
ALTER TABLE [dbo].[Conversations]  WITH CHECK ADD  CONSTRAINT [FK_Conversations_Universities] FOREIGN KEY([UniversityID])
REFERENCES [dbo].[Universities] ([UniversityID])
ALTER TABLE [dbo].[Conversations] CHECK CONSTRAINT [FK_Conversations_Universities]
GO
ALTER TABLE [dbo].[Departments]  WITH CHECK ADD  CONSTRAINT [FK_Departments_Universities] FOREIGN KEY([UniversityID])
REFERENCES [dbo].[Universities] ([UniversityID])
ALTER TABLE [dbo].[Departments] CHECK CONSTRAINT [FK_Departments_Universities]
GO
ALTER TABLE [dbo].[ListingImages]  WITH CHECK ADD  CONSTRAINT [FK_ListingImages_Listings] FOREIGN KEY([ListingID])
REFERENCES [dbo].[MarketplaceListings] ([ListingID])
ALTER TABLE [dbo].[ListingImages] CHECK CONSTRAINT [FK_ListingImages_Listings]
GO
ALTER TABLE [dbo].[MarketplaceListings]  WITH CHECK ADD  CONSTRAINT [FK_MarketplaceListings_Categories] FOREIGN KEY([CategoryID])
REFERENCES [dbo].[MarketplaceCategories] ([CategoryID])
ALTER TABLE [dbo].[MarketplaceListings] CHECK CONSTRAINT [FK_MarketplaceListings_Categories]
GO
ALTER TABLE [dbo].[MarketplaceListings]  WITH CHECK ADD  CONSTRAINT [FK_MarketplaceListings_Users] FOREIGN KEY([SellerUserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[MarketplaceListings] CHECK CONSTRAINT [FK_MarketplaceListings_Users]
GO
ALTER TABLE [dbo].[Messages]  WITH CHECK ADD  CONSTRAINT [FK_Messages_Conversations] FOREIGN KEY([ConversationID])
REFERENCES [dbo].[Conversations] ([ConversationID])
ALTER TABLE [dbo].[Messages] CHECK CONSTRAINT [FK_Messages_Conversations]
GO
ALTER TABLE [dbo].[Messages]  WITH CHECK ADD  CONSTRAINT [FK_Messages_Users] FOREIGN KEY([SenderUserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[Messages] CHECK CONSTRAINT [FK_Messages_Users]
GO
ALTER TABLE [dbo].[Notifications]  WITH CHECK ADD  CONSTRAINT [FK_Notifications_Users] FOREIGN KEY([UserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[Notifications] CHECK CONSTRAINT [FK_Notifications_Users]
GO
ALTER TABLE [dbo].[PostAttachments]  WITH CHECK ADD  CONSTRAINT [FK_PostAttachments_Posts] FOREIGN KEY([PostID])
REFERENCES [dbo].[Posts] ([PostID])
ALTER TABLE [dbo].[PostAttachments] CHECK CONSTRAINT [FK_PostAttachments_Posts]
GO
ALTER TABLE [dbo].[PostComments]  WITH CHECK ADD  CONSTRAINT [FK_PostComments_Posts] FOREIGN KEY([PostID])
REFERENCES [dbo].[Posts] ([PostID])
ALTER TABLE [dbo].[PostComments] CHECK CONSTRAINT [FK_PostComments_Posts]
GO
ALTER TABLE [dbo].[PostComments]  WITH CHECK ADD  CONSTRAINT [FK_PostComments_Users] FOREIGN KEY([UserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[PostComments] CHECK CONSTRAINT [FK_PostComments_Users]
GO
ALTER TABLE [dbo].[PostLikes]  WITH CHECK ADD  CONSTRAINT [FK_PostLikes_Posts] FOREIGN KEY([PostID])
REFERENCES [dbo].[Posts] ([PostID])
ALTER TABLE [dbo].[PostLikes] CHECK CONSTRAINT [FK_PostLikes_Posts]
GO
ALTER TABLE [dbo].[PostLikes]  WITH CHECK ADD  CONSTRAINT [FK_PostLikes_Users] FOREIGN KEY([UserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[PostLikes] CHECK CONSTRAINT [FK_PostLikes_Users]
GO
ALTER TABLE [dbo].[Posts]  WITH CHECK ADD  CONSTRAINT [FK_Posts_Users] FOREIGN KEY([UserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[Posts] CHECK CONSTRAINT [FK_Posts_Users]
GO
ALTER TABLE [dbo].[ProjectApplications]  WITH CHECK ADD  CONSTRAINT [FK_ProjectApplications_Applicant] FOREIGN KEY([ApplicantUserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[ProjectApplications] CHECK CONSTRAINT [FK_ProjectApplications_Applicant]
GO
ALTER TABLE [dbo].[ProjectApplications]  WITH CHECK ADD  CONSTRAINT [FK_ProjectApplications_Projects] FOREIGN KEY([ProjectID])
REFERENCES [dbo].[Projects] ([ProjectID])
ALTER TABLE [dbo].[ProjectApplications] CHECK CONSTRAINT [FK_ProjectApplications_Projects]
GO
ALTER TABLE [dbo].[ProjectApplications]  WITH CHECK ADD  CONSTRAINT [FK_ProjectApplications_Reviewer] FOREIGN KEY([ReviewedByUserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[ProjectApplications] CHECK CONSTRAINT [FK_ProjectApplications_Reviewer]
GO
ALTER TABLE [dbo].[ProjectMembers]  WITH CHECK ADD  CONSTRAINT [FK_ProjectMembers_Projects] FOREIGN KEY([ProjectID])
REFERENCES [dbo].[Projects] ([ProjectID])
ALTER TABLE [dbo].[ProjectMembers] CHECK CONSTRAINT [FK_ProjectMembers_Projects]
GO
ALTER TABLE [dbo].[ProjectMembers]  WITH CHECK ADD  CONSTRAINT [FK_ProjectMembers_Users] FOREIGN KEY([UserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[ProjectMembers] CHECK CONSTRAINT [FK_ProjectMembers_Users]
GO
ALTER TABLE [dbo].[ProjectRequiredSkills]  WITH CHECK ADD  CONSTRAINT [FK_ProjectRequiredSkills_Projects] FOREIGN KEY([ProjectID])
REFERENCES [dbo].[Projects] ([ProjectID])
ALTER TABLE [dbo].[ProjectRequiredSkills] CHECK CONSTRAINT [FK_ProjectRequiredSkills_Projects]
GO
ALTER TABLE [dbo].[ProjectRequiredSkills]  WITH CHECK ADD  CONSTRAINT [FK_ProjectRequiredSkills_Skills] FOREIGN KEY([SkillID])
REFERENCES [dbo].[Skills] ([SkillID])
ALTER TABLE [dbo].[ProjectRequiredSkills] CHECK CONSTRAINT [FK_ProjectRequiredSkills_Skills]
GO
ALTER TABLE [dbo].[Projects]  WITH CHECK ADD  CONSTRAINT [FK_Projects_Owner] FOREIGN KEY([OwnerUserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[Projects] CHECK CONSTRAINT [FK_Projects_Owner]
GO
ALTER TABLE [dbo].[StudentProfiles]  WITH CHECK ADD  CONSTRAINT [FK_StudentProfiles_Users] FOREIGN KEY([UserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[StudentProfiles] CHECK CONSTRAINT [FK_StudentProfiles_Users]
GO
ALTER TABLE [dbo].[StudentSkills]  WITH CHECK ADD  CONSTRAINT [FK_StudentSkills_Skills] FOREIGN KEY([SkillID])
REFERENCES [dbo].[Skills] ([SkillID])
ALTER TABLE [dbo].[StudentSkills] CHECK CONSTRAINT [FK_StudentSkills_Skills]
GO
ALTER TABLE [dbo].[StudentSkills]  WITH CHECK ADD  CONSTRAINT [FK_StudentSkills_Users] FOREIGN KEY([UserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[StudentSkills] CHECK CONSTRAINT [FK_StudentSkills_Users]
GO
ALTER TABLE [dbo].[UserRoles]  WITH CHECK ADD  CONSTRAINT [FK_UserRoles_AssignedBy] FOREIGN KEY([AssignedBy])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[UserRoles] CHECK CONSTRAINT [FK_UserRoles_AssignedBy]
GO
ALTER TABLE [dbo].[UserRoles]  WITH CHECK ADD  CONSTRAINT [FK_UserRoles_Roles] FOREIGN KEY([RoleID])
REFERENCES [dbo].[Roles] ([RoleID])
ALTER TABLE [dbo].[UserRoles] CHECK CONSTRAINT [FK_UserRoles_Roles]
GO
ALTER TABLE [dbo].[UserRoles]  WITH CHECK ADD  CONSTRAINT [FK_UserRoles_Users] FOREIGN KEY([UserID])
REFERENCES [dbo].[Users] ([UserID])
ALTER TABLE [dbo].[UserRoles] CHECK CONSTRAINT [FK_UserRoles_Users]
GO
ALTER TABLE [dbo].[Users]  WITH CHECK ADD  CONSTRAINT [FK_Users_Department_University] FOREIGN KEY([DepartmentID], [UniversityID])
REFERENCES [dbo].[Departments] ([DepartmentID], [UniversityID])
ALTER TABLE [dbo].[Users] CHECK CONSTRAINT [FK_Users_Department_University]
GO
ALTER TABLE [dbo].[Users]  WITH CHECK ADD  CONSTRAINT [FK_Users_Universities] FOREIGN KEY([UniversityID])
REFERENCES [dbo].[Universities] ([UniversityID])
ALTER TABLE [dbo].[Users] CHECK CONSTRAINT [FK_Users_Universities]
GO
