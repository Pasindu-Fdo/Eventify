import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/notification_model.dart';
import '../../services/notification_service.dart';
import '../../services/auth_service.dart';
import '../../core/constants/app_constants.dart';
import '../shared/empty_state_widget.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  IconData _getNotificationIcon(NotificationType type) {
    switch (type) {
      case NotificationType.eventApproved:
        return Icons.check_circle;
      case NotificationType.eventRejected:
        return Icons.cancel;
      case NotificationType.eventReminder:
        return Icons.alarm;
      case NotificationType.committeeAssigned:
        return Icons.group_add;
      case NotificationType.ticketConfirmed:
        return Icons.confirmation_number;
      case NotificationType.announcement:
        return Icons.campaign;
      case NotificationType.eventUpdate:
        return Icons.update;
    }
  }

  Color _getNotificationColor(NotificationType type) {
    switch (type) {
      case NotificationType.eventApproved:
        return AppColors.success;
      case NotificationType.eventRejected:
        return AppColors.error;
      case NotificationType.eventReminder:
        return AppColors.warning;
      case NotificationType.committeeAssigned:
        return AppColors.primary;
      case NotificationType.ticketConfirmed:
        return AppColors.success;
      case NotificationType.announcement:
        return AppColors.info;
      case NotificationType.eventUpdate:
        return AppColors.primary;
    }
  }

  Future<void> _markAsRead(BuildContext context, String notificationId) async {
    final notificationService = Provider.of<NotificationService>(context, listen: false);
    try {
      await notificationService.markAsRead(notificationId);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error marking notification as read: $e')),
        );
      }
    }
  }

  Future<void> _deleteNotification(BuildContext context, String notificationId) async {
    final notificationService = Provider.of<NotificationService>(context, listen: false);
    try {
      await notificationService.deleteNotification(notificationId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notification deleted')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting notification: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final notificationService = Provider.of<NotificationService>(context);
    final currentUser = authService.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please login to view notifications')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            onPressed: () async {
              try {
                await notificationService.markAllAsRead(currentUser.uid);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('All notifications marked as read')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            tooltip: 'Mark all as read',
          ),
        ],
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: notificationService.streamUserNotifications(currentUser.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading notifications: ${snapshot.error}'),
            );
          }

          final notifications = snapshot.data ?? [];

          if (notifications.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.notifications_none,
              title: 'No Notifications',
              message: 'You\'ll see notifications here when you have them',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index];
              final icon = _getNotificationIcon(notification.type);
              final color = _getNotificationColor(notification.type);

              return Dismissible(
                key: Key(notification.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: AppDimensions.paddingM),
                  color: AppColors.error,
                  child: const Icon(
                    Icons.delete,
                    color: Colors.white,
                  ),
                ),
                onDismissed: (direction) {
                  _deleteNotification(context, notification.id);
                },
                child: Card(
                  margin: const EdgeInsets.only(bottom: AppDimensions.paddingM),
                  color: notification.isRead
                      ? null
                      : AppColors.primary.withOpacity(0.05),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withOpacity(0.1),
                      child: Icon(icon, color: color),
                    ),
                    title: Text(
                      notification.title,
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: notification.isRead
                            ? FontWeight.normal
                            : FontWeight.bold,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: AppDimensions.paddingXS),
                        Text(
                          notification.body,
                          style: AppTextStyles.bodyMedium,
                        ),
                        const SizedBox(height: AppDimensions.paddingXS),
                        Text(
                          DateFormat('MMM dd, yyyy • hh:mm a').format(notification.createdAt),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    trailing: !notification.isRead
                        ? IconButton(
                            icon: const Icon(Icons.mark_email_read),
                            onPressed: () => _markAsRead(context, notification.id),
                            tooltip: 'Mark as read',
                          )
                        : null,
                    onTap: () {
                      if (!notification.isRead) {
                        _markAsRead(context, notification.id);
                      }
                      
                      // Navigate to related screen if data contains event/ticket ID
                      if (notification.data != null) {
                        final eventId = notification.data!['eventId'];
                        final ticketId = notification.data!['ticketId'];
                        
                        if (eventId != null) {
                          Navigator.pushNamed(
                            context,
                            '/event-details',
                            arguments: eventId,
                          );
                        } else if (ticketId != null) {
                          Navigator.pushNamed(
                            context,
                            '/my-tickets',
                          );
                        }
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
