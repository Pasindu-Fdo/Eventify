import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/committee_model.dart';

class CommitteeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Add committee member
  Future<String> addCommitteeMember(CommitteeMember member) async {
    try {
      final docRef = await _firestore
          .collection('committee')
          .add(member.toFirestore());
      return docRef.id;
    } catch (e) {
      throw 'Failed to add committee member: $e';
    }
  }

  // Remove committee member
  Future<void> removeCommitteeMember(String memberId) async {
    try {
      await _firestore.collection('committee').doc(memberId).delete();
    } catch (e) {
      throw 'Failed to remove committee member: $e';
    }
  }

  // Update committee member
  Future<void> updateCommitteeMember(
      String memberId, Map<String, dynamic> data) async {
    try {
      await _firestore.collection('committee').doc(memberId).update(data);
    } catch (e) {
      throw 'Failed to update committee member: $e';
    }
  }

  // Stream event committee members
  Stream<List<CommitteeMember>> streamEventCommittee(String eventId) {
    return _firestore
        .collection('committee')
        .where('eventId', isEqualTo: eventId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CommitteeMember.fromFirestore(doc))
            .toList());
  }

  // Stream user's committee assignments
  Stream<List<CommitteeMember>> streamUserCommitteeAssignments(String userId) {
    return _firestore
        .collection('committee')
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .orderBy('assignedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CommitteeMember.fromFirestore(doc))
            .toList());
  }

  // Get committee member by user and event
  Future<CommitteeMember?> getCommitteeMember(
      String userId, String eventId) async {
    try {
      final snapshot = await _firestore
          .collection('committee')
          .where('userId', isEqualTo: userId)
          .where('eventId', isEqualTo: eventId)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return CommitteeMember.fromFirestore(snapshot.docs.first);
      }
      return null;
    } catch (e) {
      throw 'Failed to get committee member: $e';
    }
  }

  // Check if user has permission for event
  Future<bool> hasPermission(
      String userId, String eventId, String permission) async {
    try {
      final member = await getCommitteeMember(userId, eventId);
      if (member == null) return false;
      return member.permissions.contains(permission);
    } catch (e) {
      return false;
    }
  }

  // Get committee members by role
  Future<List<CommitteeMember>> getCommitteeMembersByRole(
      String eventId, CommitteeRole role) async {
    try {
      final snapshot = await _firestore
          .collection('committee')
          .where('eventId', isEqualTo: eventId)
          .where('role', isEqualTo: role.toString().split('.').last)
          .where('isActive', isEqualTo: true)
          .get();

      return snapshot.docs
          .map((doc) => CommitteeMember.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw 'Failed to get committee members by role: $e';
    }
  }

  // Deactivate committee member (instead of delete)
  Future<void> deactivateCommitteeMember(String memberId) async {
    try {
      await _firestore.collection('committee').doc(memberId).update({
        'isActive': false,
      });
    } catch (e) {
      throw 'Failed to deactivate committee member: $e';
    }
  }

  // Update committee member role
  Future<void> updateCommitteeRole(String memberId, CommitteeRole role) async {
    try {
      await _firestore.collection('committee').doc(memberId).update({
        'role': role.toString().split('.').last,
      });
    } catch (e) {
      throw 'Failed to update committee role: $e';
    }
  }

  // Update committee permissions
  Future<void> updateCommitteePermissions(
      String memberId, List<String> permissions) async {
    try {
      await _firestore.collection('committee').doc(memberId).update({
        'permissions': permissions,
      });
    } catch (e) {
      throw 'Failed to update committee permissions: $e';
    }
  }

  // Get all events where user is committee member
  Future<List<String>> getUserCommitteeEventIds(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('committee')
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .get();

      return snapshot.docs.map((doc) => doc.data()['eventId'] as String).toList();
    } catch (e) {
      throw 'Failed to get user committee event IDs: $e';
    }
  }
}
