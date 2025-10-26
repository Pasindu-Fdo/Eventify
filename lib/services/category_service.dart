import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category_model.dart';

class CategoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Create category (Admin only)
  Future<String> createCategory(CategoryModel category) async {
    try {
      final docRef = await _firestore
          .collection('categories')
          .add(category.toFirestore());
      return docRef.id;
    } catch (e) {
      throw 'Failed to create category: $e';
    }
  }

  // Update category
  Future<void> updateCategory(
      String categoryId, Map<String, dynamic> data) async {
    try {
      data['updatedAt'] = Timestamp.fromDate(DateTime.now());
      await _firestore.collection('categories').doc(categoryId).update(data);
    } catch (e) {
      throw 'Failed to update category: $e';
    }
  }

  // Delete category
  Future<void> deleteCategory(String categoryId) async {
    try {
      await _firestore.collection('categories').doc(categoryId).delete();
    } catch (e) {
      throw 'Failed to delete category: $e';
    }
  }

  // Get category by ID
  Future<CategoryModel?> getCategoryById(String categoryId) async {
    try {
      final doc =
          await _firestore.collection('categories').doc(categoryId).get();
      if (doc.exists) {
        return CategoryModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw 'Failed to get category: $e';
    }
  }

  // Stream all active categories
  Stream<List<CategoryModel>> streamActiveCategories() {
    return _firestore
        .collection('categories')
        .where('isActive', isEqualTo: true)
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CategoryModel.fromFirestore(doc))
            .toList());
  }

  // Stream all categories (Admin)
  Stream<List<CategoryModel>> streamAllCategories() {
    return _firestore
        .collection('categories')
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CategoryModel.fromFirestore(doc))
            .toList());
  }

  // Toggle category status
  Future<void> toggleCategoryStatus(String categoryId, bool isActive) async {
    try {
      await _firestore.collection('categories').doc(categoryId).update({
        'isActive': isActive,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      throw 'Failed to toggle category status: $e';
    }
  }

  // Increment event count
  Future<void> incrementEventCount(String categoryId) async {
    try {
      await _firestore.collection('categories').doc(categoryId).update({
        'eventCount': FieldValue.increment(1),
      });
    } catch (e) {
      throw 'Failed to increment event count: $e';
    }
  }

  // Decrement event count
  Future<void> decrementEventCount(String categoryId) async {
    try {
      await _firestore.collection('categories').doc(categoryId).update({
        'eventCount': FieldValue.increment(-1),
      });
    } catch (e) {
      throw 'Failed to decrement event count: $e';
    }
  }

  // Get popular categories
  Future<List<CategoryModel>> getPopularCategories({int limit = 5}) async {
    try {
      final snapshot = await _firestore
          .collection('categories')
          .where('isActive', isEqualTo: true)
          .orderBy('eventCount', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => CategoryModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw 'Failed to get popular categories: $e';
    }
  }
}
