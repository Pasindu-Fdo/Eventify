import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/notification_model.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // Initialize notifications
  Future<void> initialize() async {
    try {
      // Request permission
      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // Get FCM token
      final token = await _messaging.getToken();
      if (token != null) {
        // Save token to user document
        // This will be called when user logs in
      }
    } catch (e) {
      print('Failed to initialize notifications: $e');
    }
  }

  // Save FCM token to user document
  Future<void> saveFCMToken(String userId, String token) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'fcmToken': token,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      print('Failed to save FCM token: $e');
    }
  }

  // Create notification
  Future<String> createNotification(NotificationModel notification) async {
    try {
      final docRef = await _firestore
          .collection('notifications')
          .add(notification.toFirestore());
      return docRef.id;
    } catch (e) {
      throw 'Failed to create notification: $e';
    }
  }

  // Stream user notifications
  Stream<List<NotificationModel>> streamUserNotifications(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => NotificationModel.fromFirestore(doc))
            .toList());
  }

  // Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': true,
        'readAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      throw 'Failed to mark notification as read: $e';
    }
  }

  // Mark all notifications as read
  Future<void> markAllAsRead(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      final batch = _firestore.batch();
      for (var doc in snapshot.docs) {
        batch.update(doc.reference, {
          'isRead': true,
          'readAt': Timestamp.fromDate(DateTime.now()),
        });
      }
      await batch.commit();
    } catch (e) {
      throw 'Failed to mark all notifications as read: $e';
    }
  }

  // Get unread count
  Future<int> getUnreadCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  // Delete notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).delete();
    } catch (e) {
      throw 'Failed to delete notification: $e';
    }
  }

  // Send notification to user
  Future<void> sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
    required NotificationType type,
    String? eventId,
    String? imageUrl,
    Map<String, dynamic>? data,
  }) async {
    try {
      final notification = NotificationModel(
        id: '',
        userId: userId,
        title: title,
        body: body,
        type: type,
        eventId: eventId,
        imageUrl: imageUrl,
        data: data,
        createdAt: DateTime.now(),
      );

      await createNotification(notification);
    } catch (e) {
      print('Failed to send notification: $e');
    }
  }

  // Send notification to all users (Admin)
  Future<void> sendNotificationToAllUsers({
    required String title,
    required String body,
    required NotificationType type,
    String? eventId,
    String? imageUrl,
    Map<String, dynamic>? data,
  }) async {
    try {
      final users = await _firestore.collection('users').get();
      final batch = _firestore.batch();

      for (var userDoc in users.docs) {
        final notification = NotificationModel(
          id: '',
          userId: userDoc.id,
          title: title,
          body: body,
          type: type,
          eventId: eventId,
          imageUrl: imageUrl,
          data: data,
          createdAt: DateTime.now(),
        );

        final docRef = _firestore.collection('notifications').doc();
        batch.set(docRef, notification.toFirestore());
      }

      await batch.commit();
    } catch (e) {
      throw 'Failed to send notification to all users: $e';
    }
  }

  // Send notification to event attendees
  Future<void> sendNotificationToEventAttendees({
    required String eventId,
    required String title,
    required String body,
    required NotificationType type,
    String? imageUrl,
    Map<String, dynamic>? data,
  }) async {
    try {
      final tickets = await _firestore
          .collection('tickets')
          .where('eventId', isEqualTo: eventId)
          .where('status', whereIn: ['confirmed', 'checkedIn']).get();

      final batch = _firestore.batch();
      final userIds = <String>{};

      for (var ticketDoc in tickets.docs) {
        final userId = ticketDoc.data()['userId'] as String;
        if (!userIds.contains(userId)) {
          userIds.add(userId);

          final notification = NotificationModel(
            id: '',
            userId: userId,
            title: title,
            body: body,
            type: type,
            eventId: eventId,
            imageUrl: imageUrl,
            data: data,
            createdAt: DateTime.now(),
          );

          final docRef = _firestore.collection('notifications').doc();
          batch.set(docRef, notification.toFirestore());
        }
      }

      await batch.commit();
    } catch (e) {
      throw 'Failed to send notification to event attendees: $e';
    }
  }
}
