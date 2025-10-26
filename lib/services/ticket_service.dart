import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/ticket_model.dart';

class TicketService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  // Purchase/Register for event
  Future<String> createTicket(TicketModel ticket) async {
    try {
      final docRef = await _firestore.collection('tickets').add(ticket.toFirestore());
      return docRef.id;
    } catch (e) {
      throw 'Failed to create ticket: $e';
    }
  }

  // Get ticket by ID
  Future<TicketModel?> getTicketById(String ticketId) async {
    try {
      final doc = await _firestore.collection('tickets').doc(ticketId).get();
      if (doc.exists) {
        return TicketModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw 'Failed to get ticket: $e';
    }
  }

  // Get ticket by QR code
  Future<TicketModel?> getTicketByQRCode(String qrCode) async {
    try {
      final snapshot = await _firestore
          .collection('tickets')
          .where('qrCode', isEqualTo: qrCode)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return TicketModel.fromFirestore(snapshot.docs.first);
      }
      return null;
    } catch (e) {
      throw 'Failed to get ticket by QR code: $e';
    }
  }

  // Stream user tickets
  Stream<List<TicketModel>> streamUserTickets(String userId) {
    return _firestore
        .collection('tickets')
        .where('userId', isEqualTo: userId)
        .orderBy('purchaseDate', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => TicketModel.fromFirestore(doc)).toList());
  }

  // Stream event tickets
  Stream<List<TicketModel>> streamEventTickets(String eventId) {
    return _firestore
        .collection('tickets')
        .where('eventId', isEqualTo: eventId)
        .orderBy('purchaseDate', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => TicketModel.fromFirestore(doc)).toList());
  }

  // Get user's ticket for specific event
  Future<TicketModel?> getUserEventTicket(String userId, String eventId) async {
    try {
      final snapshot = await _firestore
          .collection('tickets')
          .where('userId', isEqualTo: userId)
          .where('eventId', isEqualTo: eventId)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return TicketModel.fromFirestore(snapshot.docs.first);
      }
      return null;
    } catch (e) {
      throw 'Failed to get user event ticket: $e';
    }
  }

  // Update ticket status
  Future<void> updateTicketStatus(String ticketId, TicketStatus status) async {
    try {
      await _firestore.collection('tickets').doc(ticketId).update({
        'status': status.toString().split('.').last,
      });
    } catch (e) {
      throw 'Failed to update ticket status: $e';
    }
  }

  // Check in ticket
  Future<void> checkInTicket(String ticketId, String checkedInBy) async {
    try {
      await _firestore.collection('tickets').doc(ticketId).update({
        'status': 'checkedIn',
        'checkInDate': Timestamp.fromDate(DateTime.now()),
        'checkInBy': checkedInBy,
      });
    } catch (e) {
      throw 'Failed to check in ticket: $e';
    }
  }

  // Cancel ticket
  Future<void> cancelTicket(String ticketId) async {
    try {
      await _firestore.collection('tickets').doc(ticketId).update({
        'status': 'cancelled',
      });
    } catch (e) {
      throw 'Failed to cancel ticket: $e';
    }
  }

  // Get event attendee count
  Future<int> getEventAttendeeCount(String eventId) async {
    try {
      final snapshot = await _firestore
          .collection('tickets')
          .where('eventId', isEqualTo: eventId)
          .where('status', whereIn: ['confirmed', 'checkedIn'])
          .get();
      return snapshot.docs.length;
    } catch (e) {
      throw 'Failed to get attendee count: $e';
    }
  }

  // Get checked-in count
  Future<int> getCheckedInCount(String eventId) async {
    try {
      final snapshot = await _firestore
          .collection('tickets')
          .where('eventId', isEqualTo: eventId)
          .where('status', isEqualTo: 'checkedIn')
          .get();
      return snapshot.docs.length;
    } catch (e) {
      throw 'Failed to get checked-in count: $e';
    }
  }

  // Generate unique QR code
  String generateQRCode(String eventId, String userId) {
    return '${_uuid.v4()}-$eventId-$userId';
  }

  // Get ticket statistics for event
  Future<Map<String, int>> getTicketStatistics(String eventId) async {
    try {
      final allTickets = await _firestore
          .collection('tickets')
          .where('eventId', isEqualTo: eventId)
          .get();

      final confirmed = allTickets.docs
          .where((doc) => doc.data()['status'] == 'confirmed')
          .length;
      final checkedIn = allTickets.docs
          .where((doc) => doc.data()['status'] == 'checkedIn')
          .length;
      final cancelled = allTickets.docs
          .where((doc) => doc.data()['status'] == 'cancelled')
          .length;

      return {
        'total': allTickets.docs.length,
        'confirmed': confirmed,
        'checkedIn': checkedIn,
        'cancelled': cancelled,
      };
    } catch (e) {
      throw 'Failed to get ticket statistics: $e';
    }
  }

  // Export attendees list
  Future<List<Map<String, dynamic>>> exportAttendeesList(String eventId) async {
    try {
      final snapshot = await _firestore
          .collection('tickets')
          .where('eventId', isEqualTo: eventId)
          .where('status', whereIn: ['confirmed', 'checkedIn'])
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'name': data['userName'],
          'email': data['userEmail'],
          'status': data['status'],
          'purchaseDate': data['purchaseDate'],
          'checkInDate': data['checkInDate'],
        };
      }).toList();
    } catch (e) {
      throw 'Failed to export attendees list: $e';
    }
  }
}
