import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../../auth/presentation/session_controller.dart';
import '../data/notification_service.dart';
import '../models/app_notification.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({
    required this.notificationService,
    required this.session,
    super.key,
  });

  final NotificationService notificationService;
  final SessionController session;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static const _pageSize = 50;

  final List<AppNotification> _notifications = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isMarkingAll = false;
  bool _hasMore = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final notifications = await widget.notificationService.getNotifications(
        take: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _notifications
          ..clear()
          ..addAll(notifications);
        _hasMore = notifications.length == _pageSize;
        _isLoading = false;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoading = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    setState(() => _isLoadingMore = true);
    try {
      final notifications = await widget.notificationService.getNotifications(
        skip: _notifications.length,
        take: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _notifications.addAll(notifications);
        _hasMore = notifications.length == _pageSize;
        _isLoadingMore = false;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoadingMore = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoadingMore = false;
      });
    }
  }

  Future<void> _markAllAsRead() async {
    setState(() {
      _isMarkingAll = true;
      _errorMessage = null;
    });
    try {
      await widget.notificationService.markAllAsRead();
      if (!mounted) return;
      setState(() {
        for (var i = 0; i < _notifications.length; i++) {
          _notifications[i] = _notifications[i].copyWith(isRead: true);
        }
        _isMarkingAll = false;
      });
      widget.session.bumpNotificationVersion();
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isMarkingAll = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isMarkingAll = false;
      });
    }
  }

  Future<void> _openNotification(AppNotification notification) async {
    if (!notification.isRead) {
      final index = _notifications.indexWhere(
        (item) => item.notificationId == notification.notificationId,
      );
      if (index >= 0) {
        setState(() {
          _notifications[index] = notification.copyWith(isRead: true);
        });
      }
      try {
        await widget.notificationService.markAsRead(
          notification.notificationId,
        );
        widget.session.bumpNotificationVersion();
      } on ApiException {
        if (index >= 0 && mounted) {
          setState(() {
            _notifications[index] = notification;
          });
        }
      } on FormatException {
        if (index >= 0 && mounted) {
          setState(() {
            _notifications[index] = notification;
          });
        }
      }
    }

    if (!mounted) return;
    final referenceId = notification.referenceId;
    if (notification.notificationType == 'ComplaintUpdate' &&
        referenceId != null) {
      context.go('/complaints/$referenceId');
    } else if ((notification.notificationType == 'ProjectApplication' ||
            notification.notificationType == 'ProjectUpdate') &&
        referenceId != null) {
      context.go('/projectmates/projects/$referenceId');
    } else if (notification.notificationType == 'Marketplace' &&
        referenceId != null) {
      context.go('/marketplace/my-listings');
    } else if (notification.notificationType == 'General' &&
        referenceId != null) {
      context.go('/messages/$referenceId');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CcLoadingIndicator(message: 'Loading notifications…'),
      );
    }

    if (_errorMessage != null && _notifications.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CcInlineError(message: _errorMessage!),
              const SizedBox(height: 12),
              CcButton(
                label: 'Retry',
                style: CcButtonStyle.secondary,
                icon: Icons.refresh,
                onPressed: _load,
              ),
            ],
          ),
        ),
      );
    }

    final hasUnread = _notifications.any((item) => !item.isRead);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Notifications',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (hasUnread)
                  TextButton.icon(
                    onPressed: _isMarkingAll ? null : _markAllAsRead,
                    icon: _isMarkingAll
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.done_all, size: 18),
                    label: const Text('Mark all as read'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_errorMessage != null) ...[
              CcInlineError(message: _errorMessage!),
              const SizedBox(height: 12),
            ],
            if (_notifications.isEmpty)
              CcCard(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'You have no notifications yet.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else ...[
              for (final notification in _notifications) ...[
                _NotificationTile(
                  notification: notification,
                  onTap: () => _openNotification(notification),
                ),
                const SizedBox(height: 10),
              ],
              if (_hasMore)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: CcButton(
                    label: _isLoadingMore ? 'Loading…' : 'Load more',
                    style: CcButtonStyle.secondary,
                    expand: true,
                    onPressed: _isLoadingMore ? null : _loadMore,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    return CcCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: unread
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  notification.message,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    CcStatusChip(
                      label: _typeLabel(notification.notificationType),
                    tone:
                        notification.notificationType == 'ComplaintUpdate' ||
                            notification.notificationType ==
                                'ProjectApplication' ||
                            notification.notificationType == 'ProjectUpdate' ||
                            notification.notificationType == 'Marketplace'
                        ? CcStatusTone.info
                        : CcStatusTone.neutral,
                    ),
                    Text(
                      _formatDateTime(notification.createdAt),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (unread)
                      Text(
                        'Unread',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right,
            size: 18,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  String _typeLabel(String type) {
    return switch (type) {
      'ComplaintUpdate' => 'Complaint update',
      'ProjectApplication' => 'Project application',
      'ProjectUpdate' => 'Project update',
      'Marketplace' => 'Marketplace update',
      'General' => 'General',
      _ => type,
    };
  }

  String _formatDateTime(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final localDate = date.toLocal();
    final hour = localDate.hour % 12 == 0 ? 12 : localDate.hour % 12;
    final minute = localDate.minute.toString().padLeft(2, '0');
    final period = localDate.hour < 12 ? 'AM' : 'PM';
    return '${months[localDate.month - 1]} ${localDate.day}, ${localDate.year} · $hour:$minute $period';
  }
}
