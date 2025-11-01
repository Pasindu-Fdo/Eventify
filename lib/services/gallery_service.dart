import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/gallery_model.dart';

class GalleryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Add image to gallery
  Future<String> addGalleryImage(GalleryImage image) async {
    try {
      final docRef = await _firestore
          .collection('gallery')
          .add(image.toFirestore());
      return docRef.id;
    } catch (e) {
      throw 'Failed to add image to gallery: $e';
    }
  }

  // Get event gallery images (approved only for public viewing)
  Stream<List<GalleryImage>> streamEventGallery(String eventId, {bool approvedOnly = true}) {
    try {
      Query query = _firestore
          .collection('gallery')
          .where('eventId', isEqualTo: eventId);
      
      if (approvedOnly) {
        query = query.where('isApproved', isEqualTo: true);
      }
      
      return query
          .orderBy('uploadedAt', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => GalleryImage.fromFirestore(doc))
              .toList());
    } catch (e) {
      throw 'Failed to stream event gallery: $e';
    }
  }

  // Get all gallery images for organizer (including unapproved)
  Stream<List<GalleryImage>> streamOrganizerEventGallery(String eventId) {
    return streamEventGallery(eventId, approvedOnly: false);
  }

  // Approve gallery image
  Future<void> approveImage(String imageId, String approvedBy) async {
    try {
      await _firestore.collection('gallery').doc(imageId).update({
        'isApproved': true,
        'approvedBy': approvedBy,
        'approvedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      throw 'Failed to approve image: $e';
    }
  }

  // Delete gallery image
  Future<void> deleteImage(String imageId) async {
    try {
      await _firestore.collection('gallery').doc(imageId).delete();
    } catch (e) {
      throw 'Failed to delete image: $e';
    }
  }

  // Update image caption
  Future<void> updateCaption(String imageId, String caption) async {
    try {
      await _firestore.collection('gallery').doc(imageId).update({
        'caption': caption,
      });
    } catch (e) {
      throw 'Failed to update caption: $e';
    }
  }

  // Get image count for event
  Future<int> getEventImageCount(String eventId) async {
    try {
      final snapshot = await _firestore
          .collection('gallery')
          .where('eventId', isEqualTo: eventId)
          .where('isApproved', isEqualTo: true)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      throw 'Failed to get image count: $e';
    }
  }
}
