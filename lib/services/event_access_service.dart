import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/event_model.dart';
import 'committee_service.dart';

/// Service to manage event access control
/// - Organizers have full access to their events
/// - Committee members have access only to assigned events
/// - Admins have access to all events
class EventAccessService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CommitteeService _committeeService = CommitteeService();

  /// Check if user can access event as organizer/admin
  Future<bool> canAccessEvent(String userId, String eventId, UserRole userRole) async {
    // Admins can access all events
    if (userRole == UserRole.admin) {
      return true;
    }

    // Check if user is the organizer
    final event = await _getEvent(eventId);
    if (event != null && event.organizerId == userId) {
      return true;
    }

    // Check if user is a committee member for this event
    final committeeMember = await _committeeService.getCommitteeMember(userId, eventId);
    if (committeeMember != null && committeeMember.isActive) {
      return true;
    }

    return false;
  }

  /// Check if user can manage event (edit/delete)
  Future<bool> canManageEvent(String userId, String eventId, UserRole userRole) async {
    // Admins can manage all events
    if (userRole == UserRole.admin) {
      return true;
    }

    // Check if user is the organizer
    final event = await _getEvent(eventId);
    if (event != null && event.organizerId == userId) {
      return true;
    }

    // Committee members cannot delete events, only organizer can
    return false;
  }

  /// Check if user can edit event details
  Future<bool> canEditEvent(String userId, String eventId, UserRole userRole) async {
    // Admins can edit all events
    if (userRole == UserRole.admin) {
      return true;
    }

    // Check if user is the organizer
    final event = await _getEvent(eventId);
    if (event != null && event.organizerId == userId) {
      return true;
    }

    // Check if committee member has edit permission
    final committeeMember = await _committeeService.getCommitteeMember(userId, eventId);
    if (committeeMember != null && 
        committeeMember.isActive && 
        (committeeMember.permissions.contains('edit') || 
         committeeMember.permissions.contains('manage_all'))) {
      return true;
    }

    return false;
  }

  /// Check if user can view attendees
  Future<bool> canViewAttendees(String userId, String eventId, UserRole userRole) async {
    return await canAccessEvent(userId, eventId, userRole);
  }

  /// Check if user can check-in attendees
  Future<bool> canCheckInAttendees(String userId, String eventId, UserRole userRole) async {
    // Admins can check-in
    if (userRole == UserRole.admin) {
      return true;
    }

    // Organizers can check-in
    final event = await _getEvent(eventId);
    if (event != null && event.organizerId == userId) {
      return true;
    }

    // Committee members with registration role can check-in
    final committeeMember = await _committeeService.getCommitteeMember(userId, eventId);
    if (committeeMember != null && committeeMember.isActive) {
      return true; // All committee members can help with check-in
    }

    return false;
  }

  /// Check if user can manage committee
  Future<bool> canManageCommittee(String userId, String eventId, UserRole userRole) async {
    // Only admins and organizers can manage committee
    if (userRole == UserRole.admin) {
      return true;
    }

    final event = await _getEvent(eventId);
    return event != null && event.organizerId == userId;
  }

  /// Get all events accessible by user (organizer view + committee assignments)
  Stream<List<EventModel>> streamAccessibleEvents(String userId, UserRole userRole) {
    // Admins see all events
    if (userRole == UserRole.admin) {
      return _firestore
          .collection('events')
          .orderBy('startDate', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => EventModel.fromFirestore(doc))
              .toList());
    }

    // Organizers see their own events
    if (userRole == UserRole.organizer) {
      return _firestore
          .collection('events')
          .where('organizerId', isEqualTo: userId)
          .orderBy('startDate', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => EventModel.fromFirestore(doc))
              .toList());
    }

    // For regular users who might be committee members,
    // we need to get their committee assignments and fetch those events
    return _streamCommitteeAccessibleEvents(userId);
  }

  /// Stream events where user is a committee member
  Stream<List<EventModel>> _streamCommitteeAccessibleEvents(String userId) async* {
    await for (final assignments in _committeeService.streamUserCommitteeAssignments(userId)) {
      if (assignments.isEmpty) {
        yield [];
        continue;
      }

      final eventIds = assignments.map((a) => a.eventId).toList();
      
      // Firestore 'in' query supports up to 10 items
      final events = <EventModel>[];
      for (var i = 0; i < eventIds.length; i += 10) {
        final batch = eventIds.skip(i).take(10).toList();
        final snapshot = await _firestore
            .collection('events')
            .where(FieldPath.documentId, whereIn: batch)
            .get();
        
        events.addAll(snapshot.docs.map((doc) => EventModel.fromFirestore(doc)));
      }

      yield events;
    }
  }

  /// Get event from Firestore
  Future<EventModel?> _getEvent(String eventId) async {
    try {
      final doc = await _firestore.collection('events').doc(eventId).get();
      if (doc.exists) {
        return EventModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Check if user has any organizer/committee access
  Future<bool> hasOrganizerAccess(String userId, UserRole userRole) async {
    // Admins always have access
    if (userRole == UserRole.admin) {
      return true;
    }

    // Organizers have access
    if (userRole == UserRole.organizer) {
      return true;
    }

    // Check if user is committee member for any event
    final snapshot = await _firestore
        .collection('committee')
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    return snapshot.docs.isNotEmpty;
  }
}
