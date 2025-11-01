import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/event_model.dart';

class EventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Create event (organizer)
  Future<String> createEvent(EventModel event) async {
    try {
      final docRef = await _firestore.collection('events').add(event.toFirestore());
      return docRef.id;
    } catch (e) {
      throw 'Failed to create event: $e';
    }
  }

  // Update event
  Future<void> updateEvent(String eventId, Map<String, dynamic> data) async {
    try {
      data['updatedAt'] = Timestamp.fromDate(DateTime.now());
      await _firestore.collection('events').doc(eventId).update(data);
    } catch (e) {
      throw 'Failed to update event: $e';
    }
  }

  // Delete event
  Future<void> deleteEvent(String eventId) async {
    try {
      await _firestore.collection('events').doc(eventId).delete();
    } catch (e) {
      throw 'Failed to delete event: $e';
    }
  }

  // Get event by ID
  Future<EventModel?> getEventById(String eventId) async {
    try {
      final doc = await _firestore.collection('events').doc(eventId).get();
      if (doc.exists) {
        return EventModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw 'Failed to get event: $e';
    }
  }

  // Stream event by ID
  Stream<EventModel?> streamEventById(String eventId) {
    return _firestore.collection('events').doc(eventId).snapshots().map((doc) {
      if (doc.exists) {
        return EventModel.fromFirestore(doc);
      }
      return null;
    });
  }

  // Stream all approved events
  Stream<List<EventModel>> streamApprovedEvents() {
    return _firestore
        .collection('events')
        .where('status', isEqualTo: 'approved')
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => EventModel.fromFirestore(doc)).toList());
  }

  // Stream pending events (Admin)
  Stream<List<EventModel>> streamPendingEvents() {
    return _firestore
        .collection('events')
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => EventModel.fromFirestore(doc)).toList());
  }

  // Stream events by organizer
  Stream<List<EventModel>> streamEventsByOrganizer(String organizerId) {
    return _firestore
        .collection('events')
        .where('organizerId', isEqualTo: organizerId)
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => EventModel.fromFirestore(doc)).toList());
  }

  // Stream events by category
  Stream<List<EventModel>> streamEventsByCategory(String categoryId) {
    return _firestore
        .collection('events')
        .where('categoryId', isEqualTo: categoryId)
        .where('status', isEqualTo: 'approved')
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => EventModel.fromFirestore(doc)).toList());
  }

  // Stream events by status
  Stream<List<EventModel>> streamEventsByStatus(EventStatus status) {
    return _firestore
        .collection('events')
        .where('status', isEqualTo: status.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => EventModel.fromFirestore(doc)).toList());
  }

  // Stream all events (Admin)
  Stream<List<EventModel>> streamAllEvents() {
    return _firestore
        .collection('events')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => EventModel.fromFirestore(doc)).toList());
  }

  // Approve event (Admin)
  Future<void> approveEvent(String eventId) async {
    try {
      await _firestore.collection('events').doc(eventId).update({
        'status': 'approved',
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      throw 'Failed to approve event: $e';
    }
  }

  // Reject event (Admin)
  Future<void> rejectEvent(String eventId, String reason) async {
    try {
      await _firestore.collection('events').doc(eventId).update({
        'status': 'rejected',
        'rejectionReason': reason,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      throw 'Failed to reject event: $e';
    }
  }

  // Cancel event
  Future<void> cancelEvent(String eventId) async {
    try {
      await _firestore.collection('events').doc(eventId).update({
        'status': 'cancelled',
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      throw 'Failed to cancel event: $e';
    }
  }

  // Mark event as completed
  Future<void> completeEvent(String eventId) async {
    try {
      await _firestore.collection('events').doc(eventId).update({
        'status': 'completed',
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      throw 'Failed to complete event: $e';
    }
  }

  // Search events
  Future<List<EventModel>> searchEvents(String query) async {
    try {
      final snapshot = await _firestore
          .collection('events')
          .where('status', isEqualTo: 'approved')
          .get();

      final events = snapshot.docs
          .map((doc) => EventModel.fromFirestore(doc))
          .where((event) =>
              event.title.toLowerCase().contains(query.toLowerCase()) ||
              event.description.toLowerCase().contains(query.toLowerCase()) ||
              event.tags.any((tag) => tag.toLowerCase().contains(query.toLowerCase())))
          .toList();

      return events;
    } catch (e) {
      throw 'Failed to search events: $e';
    }
  }

  // Get upcoming events
  Future<List<EventModel>> getUpcomingEvents() async {
    try {
      final now = DateTime.now();
      final snapshot = await _firestore
          .collection('events')
          .where('status', isEqualTo: 'approved')
          .where('startDate', isGreaterThan: Timestamp.fromDate(now))
          .orderBy('startDate', descending: false)
          .limit(10)
          .get();

      return snapshot.docs
          .map((doc) => EventModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw 'Failed to get upcoming events: $e';
    }
  }

  // Get event statistics (Admin)
  Future<Map<String, int>> getEventStatistics() async {
    try {
      final allEvents = await _firestore.collection('events').get();
      final pending = allEvents.docs
          .where((doc) => doc.data()['status'] == 'pending')
          .length;
      final approved = allEvents.docs
          .where((doc) => doc.data()['status'] == 'approved')
          .length;
      final completed = allEvents.docs
          .where((doc) => doc.data()['status'] == 'completed')
          .length;

      return {
        'total': allEvents.docs.length,
        'pending': pending,
        'approved': approved,
        'completed': completed,
      };
    } catch (e) {
      throw 'Failed to get event statistics: $e';
    }
  }

  // Increment attendee count
  Future<void> incrementAttendeeCount(String eventId) async {
    try {
      await _firestore.collection('events').doc(eventId).update({
        'currentAttendees': FieldValue.increment(1),
      });
    } catch (e) {
      throw 'Failed to increment attendee count: $e';
    }
  }

  // Decrement attendee count
  Future<void> decrementAttendeeCount(String eventId) async {
    try {
      await _firestore.collection('events').doc(eventId).update({
        'currentAttendees': FieldValue.increment(-1),
      });
    } catch (e) {
      throw 'Failed to decrement attendee count: $e';
    }
  }

  // Auto-update event statuses based on dates
  Future<void> autoUpdateEventStatuses() async {
    try {
      final now = DateTime.now();
      
      // Get all approved events that have ended but not marked as completed
      final snapshot = await _firestore
          .collection('events')
          .where('status', isEqualTo: 'approved')
          .where('endDate', isLessThan: Timestamp.fromDate(now))
          .get();

      // Update each to completed
      final batch = _firestore.batch();
      for (var doc in snapshot.docs) {
        batch.update(doc.reference, {
          'status': 'completed',
          'updatedAt': Timestamp.fromDate(now),
        });
      }
      
      await batch.commit();
    } catch (e) {
      // Silent fail - this is a background task
      print('Failed to auto-update event statuses: $e');
    }
  }

  // Check and update single event status if needed
  Future<void> checkAndUpdateEventStatus(String eventId) async {
    try {
      final event = await getEventById(eventId);
      if (event == null) return;
      
      final now = DateTime.now();
      
      // If event has ended and is still approved, mark as completed
      if (event.status == EventStatus.approved && now.isAfter(event.endDate)) {
        await completeEvent(eventId);
      }
    } catch (e) {
      // Silent fail
      print('Failed to check event status: $e');
    }
  }
}
