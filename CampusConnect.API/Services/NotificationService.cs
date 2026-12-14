using CampusConnect.API.Data;
using CampusConnect.API.DTOs.Notifications;
using CampusConnect.API.Entities;
using Microsoft.EntityFrameworkCore;

namespace CampusConnect.API.Services;

public static class NotificationTypes
{
    public const string General = "General";
    public const string ComplaintUpdate = "ComplaintUpdate";
    public const string ProjectApplication = "ProjectApplication";
    public const string ProjectUpdate = "ProjectUpdate";
    public const string Marketplace = "Marketplace";
}

public sealed class NotificationService
{
    private readonly CampusConnectDbContext _dbContext;
    private readonly ILogger<NotificationService> _logger;

    public NotificationService(
        CampusConnectDbContext dbContext,
        ILogger<NotificationService> logger)
    {
        _dbContext = dbContext;
        _logger = logger;
    }

    public async Task<IReadOnlyList<NotificationDto>> GetNotificationsAsync(
        long userId,
        int skip,
        int take,
        CancellationToken cancellationToken)
    {
        return await _dbContext.Notifications
            .AsNoTracking()
            .Where(notification => notification.UserID == userId)
            .OrderByDescending(notification => notification.CreatedAt)
            .ThenByDescending(notification => notification.NotificationID)
            .Skip(skip)
            .Take(take)
            .Select(notification => new NotificationDto(
                notification.NotificationID,
                notification.Title,
                notification.Message,
                notification.NotificationType,
                notification.ReferenceID,
                notification.IsRead,
                notification.CreatedAt))
            .ToListAsync(cancellationToken);
    }

    public async Task<int> GetUnreadCountAsync(
        long userId,
        CancellationToken cancellationToken)
    {
        return await _dbContext.Notifications
            .AsNoTracking()
            .CountAsync(
                notification => notification.UserID == userId && !notification.IsRead,
                cancellationToken);
    }

    public async Task<NotificationDto?> MarkAsReadAsync(
        long userId,
        long notificationId,
        CancellationToken cancellationToken)
    {
        var notification = await _dbContext.Notifications
            .SingleOrDefaultAsync(
                notification => notification.NotificationID == notificationId
                    && notification.UserID == userId,
                cancellationToken);

        if (notification is null)
        {
            return null;
        }

        if (!notification.IsRead)
        {
            notification.IsRead = true;
            await _dbContext.SaveChangesAsync(cancellationToken);
        }

        return new NotificationDto(
            notification.NotificationID,
            notification.Title,
            notification.Message,
            notification.NotificationType,
            notification.ReferenceID,
            notification.IsRead,
            notification.CreatedAt);
    }

    public async Task<int> MarkAllAsReadAsync(
        long userId,
        CancellationToken cancellationToken)
    {
        return await _dbContext.Notifications
            .Where(notification => notification.UserID == userId && !notification.IsRead)
            .ExecuteUpdateAsync(
                setters => setters.SetProperty(
                    notification => notification.IsRead,
                    true),
                cancellationToken);
    }

    public async Task CreateNotificationAsync(
        long userId,
        string notificationType,
        string title,
        string message,
        long? referenceId,
        CancellationToken cancellationToken)
    {
        try
        {
            _dbContext.Notifications.Add(new Notification
            {
                UserID = userId,
                Title = title,
                Message = message,
                NotificationType = notificationType,
                ReferenceID = referenceId,
                IsRead = false,
                CreatedAt = DateTime.UtcNow
            });
            await _dbContext.SaveChangesAsync(cancellationToken);
        }
        catch (Exception exception)
        {
            _logger.LogError(
                exception,
                "Failed to create {NotificationType} notification for user {UserID}.",
                notificationType,
                userId);
        }
    }
}
