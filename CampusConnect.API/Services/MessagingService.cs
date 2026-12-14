using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Messages;
using CampusConnect.API.Entities;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public enum MessagingError
{
    None,
    ConversationNotFound,
    UserNotFound,
    SelfConversation,
    UserUnavailable,
    AccountUnavailable,
    InvalidContent
}

public sealed record StartConversationResult(
    MessagingError Error,
    ConversationDetailsDto? Conversation,
    bool Created);

public sealed record ConversationDetailsResult(
    MessagingError Error,
    ConversationDetailsDto? Conversation);

public sealed record SendMessageResult(
    MessagingError Error,
    MessageDto? Message);

public sealed record MarkConversationReadResult(
    MessagingError Error,
    ConversationReadResponse? Response);

public sealed class MessagingService
{
    private const string ApprovedStatus = "Approved";
    private const string NewMessageTitle = "New message";
    private const int PreviewLength = 100;
    private const int MaximumContentLength = 2000;
    private const int DefaultMessagePageSize = 50;

    private readonly CampusConnectDbContext _dbContext;
    private readonly NotificationService _notificationService;

    public MessagingService(
        CampusConnectDbContext dbContext,
        NotificationService notificationService)
    {
        _dbContext = dbContext;
        _notificationService = notificationService;
    }

    public async Task<IReadOnlyList<ConversationSummaryDto>> GetConversationsAsync(
        long currentUserId,
        CancellationToken cancellationToken)
    {
        var participations = await _dbContext.ConversationParticipants
            .AsNoTracking()
            .Where(participant => participant.UserID == currentUserId)
            .Select(participant => new
            {
                participant.ConversationID,
                participant.LastReadMessageID
            })
            .ToListAsync(cancellationToken);

        if (participations.Count == 0)
        {
            return Array.Empty<ConversationSummaryDto>();
        }

        var conversationIds = participations
            .Select(participation => participation.ConversationID)
            .ToList();

        var conversations = await _dbContext.Conversations
            .AsNoTracking()
            .Where(conversation => conversationIds.Contains(conversation.ConversationID))
            .ToListAsync(cancellationToken);

        var conversationsById = conversations.ToDictionary(
            conversation => conversation.ConversationID);

        var otherUserIds = conversations
            .Select(conversation => GetOtherUserId(conversation, currentUserId))
            .Distinct()
            .ToList();

        var otherUsers = await _dbContext.Users
            .AsNoTracking()
            .Where(user => otherUserIds.Contains(user.UserID))
            .ToListAsync(cancellationToken);

        var otherUsersById = otherUsers.ToDictionary(user => user.UserID);

        var summaries = new List<ConversationSummaryDto>();
        foreach (var participation in participations)
        {
            if (!conversationsById.TryGetValue(participation.ConversationID, out var conversation))
            {
                continue;
            }

            var otherUserId = GetOtherUserId(conversation, currentUserId);
            if (!otherUsersById.TryGetValue(otherUserId, out var otherUser))
            {
                continue;
            }

            var lastMessageContent = await _dbContext.Messages
                .AsNoTracking()
                .Where(message => message.ConversationID == conversation.ConversationID)
                .OrderByDescending(message => message.MessageID)
                .Select(message => message.Content)
                .FirstOrDefaultAsync(cancellationToken);

            var unreadCount = await CountUnreadAsync(
                conversation.ConversationID,
                participation.LastReadMessageID,
                cancellationToken);

            summaries.Add(new ConversationSummaryDto(
                conversation.ConversationID,
                otherUserId,
                otherUser.FullName,
                GetProfileImageUrl(otherUser),
                lastMessageContent is null
                    ? null
                    : TruncatePreview(lastMessageContent),
                conversation.LastActivityAt,
                unreadCount));
        }

        return summaries
            .OrderByDescending(summary => summary.LastActivityAt)
            .ThenByDescending(summary => summary.ConversationID)
            .ToList();
    }

    public async Task<StartConversationResult> StartConversationAsync(
        long currentUserId,
        long otherUserId,
        CancellationToken cancellationToken)
    {
        if (otherUserId == currentUserId)
        {
            return new StartConversationResult(MessagingError.SelfConversation, null, false);
        }

        var currentUser = await _dbContext.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(user => user.UserID == currentUserId, cancellationToken);

        if (currentUser is null || !IsApprovedAndActive(currentUser))
        {
            return new StartConversationResult(MessagingError.AccountUnavailable, null, false);
        }

        var otherUser = await _dbContext.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(user => user.UserID == otherUserId, cancellationToken);

        if (otherUser is null || otherUser.UniversityID != currentUser.UniversityID)
        {
            return new StartConversationResult(MessagingError.UserNotFound, null, false);
        }

        if (!IsApprovedAndActive(otherUser))
        {
            return new StartConversationResult(MessagingError.UserUnavailable, null, false);
        }

        var participant1UserId = Math.Min(currentUserId, otherUserId);
        var participant2UserId = Math.Max(currentUserId, otherUserId);

        var existing = await _dbContext.Conversations
            .AsNoTracking()
            .FirstOrDefaultAsync(
                conversation => conversation.Participant1UserID == participant1UserId
                    && conversation.Participant2UserID == participant2UserId,
                cancellationToken);

        if (existing is not null)
        {
            var existingDetails = await GetConversationAsync(
                currentUserId,
                existing.ConversationID,
                0,
                DefaultMessagePageSize,
                cancellationToken);
            return new StartConversationResult(
                MessagingError.None,
                existingDetails.Conversation,
                false);
        }

        long createdConversationId;
        await using (var transaction = await _dbContext.Database.BeginTransactionAsync(cancellationToken))
        {
            try
            {
                var now = DateTime.UtcNow;
                var conversation = new Conversation
                {
                    Participant1UserID = participant1UserId,
                    Participant2UserID = participant2UserId,
                    UniversityID = currentUser.UniversityID,
                    CreatedAt = now,
                    LastActivityAt = now
                };

                _dbContext.Conversations.Add(conversation);
                _dbContext.ConversationParticipants.Add(new ConversationParticipant
                {
                    Conversation = conversation,
                    UserID = participant1UserId,
                    LastReadMessageID = 0,
                    CreatedAt = now
                });
                _dbContext.ConversationParticipants.Add(new ConversationParticipant
                {
                    Conversation = conversation,
                    UserID = participant2UserId,
                    LastReadMessageID = 0,
                    CreatedAt = now
                });

                await _dbContext.SaveChangesAsync(cancellationToken);
                await transaction.CommitAsync(cancellationToken);
                createdConversationId = conversation.ConversationID;
            }
            catch (DbUpdateException exception) when (IsUniqueViolation(exception))
            {
                await transaction.RollbackAsync(cancellationToken);
                _dbContext.ChangeTracker.Clear();

                var racedConversation = await _dbContext.Conversations
                    .AsNoTracking()
                    .FirstOrDefaultAsync(
                        conversation => conversation.Participant1UserID == participant1UserId
                            && conversation.Participant2UserID == participant2UserId,
                        cancellationToken);

                if (racedConversation is null)
                {
                    throw;
                }

                var racedDetails = await GetConversationAsync(
                    currentUserId,
                    racedConversation.ConversationID,
                    0,
                    DefaultMessagePageSize,
                    cancellationToken);
                return new StartConversationResult(
                    MessagingError.None,
                    racedDetails.Conversation,
                    false);
            }
        }

        var createdDetails = await GetConversationAsync(
            currentUserId,
            createdConversationId,
            0,
            DefaultMessagePageSize,
            cancellationToken);
        return new StartConversationResult(
            MessagingError.None,
            createdDetails.Conversation,
            true);
    }

    public async Task<ConversationDetailsResult> GetConversationAsync(
        long currentUserId,
        long conversationId,
        int skip,
        int take,
        CancellationToken cancellationToken)
    {
        var participation = await _dbContext.ConversationParticipants
            .AsNoTracking()
            .Where(participant => participant.ConversationID == conversationId
                && participant.UserID == currentUserId)
            .Select(participant => new { participant.LastReadMessageID })
            .FirstOrDefaultAsync(cancellationToken);

        if (participation is null)
        {
            return new ConversationDetailsResult(MessagingError.ConversationNotFound, null);
        }

        var conversation = await _dbContext.Conversations
            .AsNoTracking()
            .FirstAsync(
                candidate => candidate.ConversationID == conversationId,
                cancellationToken);

        var otherUserId = GetOtherUserId(conversation, currentUserId);
        var otherUser = await _dbContext.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(user => user.UserID == otherUserId, cancellationToken);

        var messagesDescending = await _dbContext.Messages
            .AsNoTracking()
            .Where(message => message.ConversationID == conversationId)
            .OrderByDescending(message => message.MessageID)
            .Skip(skip)
            .Take(take)
            .ToListAsync(cancellationToken);

        var messages = messagesDescending
            .AsEnumerable()
            .Reverse()
            .Select(message => new MessageDto(
                message.MessageID,
                message.ConversationID,
                message.SenderUserID,
                message.Content,
                message.CreatedAt))
            .ToList();

        var unreadCount = await CountUnreadAsync(
            conversationId,
            participation.LastReadMessageID,
            cancellationToken);

        return new ConversationDetailsResult(
            MessagingError.None,
            new ConversationDetailsDto(
                conversation.ConversationID,
                otherUserId,
                otherUser?.FullName ?? string.Empty,
                otherUser is null ? null : GetProfileImageUrl(otherUser),
                conversation.LastActivityAt,
                unreadCount,
                messages));
    }

    public async Task<SendMessageResult> SendMessageAsync(
        long currentUserId,
        long conversationId,
        string? content,
        CancellationToken cancellationToken)
    {
        var trimmedContent = content?.Trim() ?? string.Empty;
        if (trimmedContent.Length == 0 || trimmedContent.Length > MaximumContentLength)
        {
            return new SendMessageResult(MessagingError.InvalidContent, null);
        }

        var isParticipant = await _dbContext.ConversationParticipants
            .AsNoTracking()
            .AnyAsync(
                participant => participant.ConversationID == conversationId
                    && participant.UserID == currentUserId,
                cancellationToken);

        if (!isParticipant)
        {
            return new SendMessageResult(MessagingError.ConversationNotFound, null);
        }

        var conversation = await _dbContext.Conversations
            .FirstAsync(
                candidate => candidate.ConversationID == conversationId,
                cancellationToken);

        var otherUserId = GetOtherUserId(conversation, currentUserId);

        var sender = await _dbContext.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(user => user.UserID == currentUserId, cancellationToken);

        if (sender is null || !IsApprovedAndActive(sender))
        {
            return new SendMessageResult(MessagingError.AccountUnavailable, null);
        }

        var otherUser = await _dbContext.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(user => user.UserID == otherUserId, cancellationToken);

        if (otherUser is null || !IsApprovedAndActive(otherUser))
        {
            return new SendMessageResult(MessagingError.UserUnavailable, null);
        }

        var createdAt = DateTime.UtcNow;
        var message = new Message
        {
            ConversationID = conversationId,
            SenderUserID = currentUserId,
            Content = trimmedContent,
            CreatedAt = createdAt
        };

        _dbContext.Messages.Add(message);
        conversation.LastActivityAt = createdAt;
        await _dbContext.SaveChangesAsync(cancellationToken);

        var hasUnreadMessageNotification = await _dbContext.Notifications
            .AsNoTracking()
            .AnyAsync(
                notification => notification.UserID == otherUserId
                    && !notification.IsRead
                    && notification.NotificationType == NotificationTypes.General
                    && notification.Title == NewMessageTitle
                    && notification.ReferenceID == conversationId,
                cancellationToken);

        if (!hasUnreadMessageNotification)
        {
            await _notificationService.CreateNotificationAsync(
                otherUserId,
                NotificationTypes.General,
                NewMessageTitle,
                $"{sender.FullName} sent you a message.",
                conversationId,
                cancellationToken);
        }

        return new SendMessageResult(
            MessagingError.None,
            new MessageDto(
                message.MessageID,
                message.ConversationID,
                message.SenderUserID,
                message.Content,
                message.CreatedAt));
    }

    public async Task<MarkConversationReadResult> MarkConversationReadAsync(
        long currentUserId,
        long conversationId,
        CancellationToken cancellationToken)
    {
        var participation = await _dbContext.ConversationParticipants
            .FirstOrDefaultAsync(
                participant => participant.ConversationID == conversationId
                    && participant.UserID == currentUserId,
                cancellationToken);

        if (participation is null)
        {
            return new MarkConversationReadResult(MessagingError.ConversationNotFound, null);
        }

        var latestMessageId = await _dbContext.Messages
            .AsNoTracking()
            .Where(message => message.ConversationID == conversationId)
            .MaxAsync(message => (long?)message.MessageID, cancellationToken) ?? 0;

        if (participation.LastReadMessageID < latestMessageId)
        {
            participation.LastReadMessageID = latestMessageId;
            await _dbContext.SaveChangesAsync(cancellationToken);
        }

        var unreadCount = await CountUnreadAsync(
            conversationId,
            participation.LastReadMessageID,
            cancellationToken);

        return new MarkConversationReadResult(
            MessagingError.None,
            new ConversationReadResponse(conversationId, unreadCount));
    }

    private async Task<int> CountUnreadAsync(
        long conversationId,
        long lastReadMessageId,
        CancellationToken cancellationToken)
    {
        return await _dbContext.Messages
            .AsNoTracking()
            .CountAsync(
                message => message.ConversationID == conversationId
                    && message.MessageID > lastReadMessageId,
                cancellationToken);
    }

    private static long GetOtherUserId(Conversation conversation, long currentUserId)
    {
        return conversation.Participant1UserID == currentUserId
            ? conversation.Participant2UserID
            : conversation.Participant1UserID;
    }

    private static bool IsApprovedAndActive(User user)
    {
        return user.IsActive && user.AccountStatus == ApprovedStatus;
    }

    private static string? GetProfileImageUrl(User user)
    {
        return user.ProfileImageUrl is null
            ? null
            : $"/api/users/{user.UserID}/profile-image";
    }

    private static string TruncatePreview(string content)
    {
        return content.Length <= PreviewLength
            ? content
            : content[..PreviewLength];
    }

    private static bool IsUniqueViolation(DbUpdateException exception)
    {
        for (var inner = exception.InnerException; inner is not null; inner = inner.InnerException)
        {
            if (inner is SqlException sqlException
                && (sqlException.Number == 2601 || sqlException.Number == 2627))
            {
                return true;
            }

            if (inner.Message.Contains("UQ_Conversations_Participants", StringComparison.Ordinal))
            {
                return true;
            }
        }

        return false;
    }
}
