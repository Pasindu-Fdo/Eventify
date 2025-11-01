import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  // Pick image from gallery
  Future<XFile?> pickImageFromGallery() async {
    try {
      return await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
    } catch (e) {
      throw 'Failed to pick image: $e';
    }
  }

  // Pick image from camera
  Future<XFile?> pickImageFromCamera() async {
    try {
      return await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
    } catch (e) {
      throw 'Failed to capture image: $e';
    }
  }

  // Upload event banner
  Future<String> uploadEventBanner(XFile file, String eventId) async {
    try {
      final fileName = 'event_${eventId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('events/banners/$fileName');
      
      final fileBytes = await file.readAsBytes();
      final uploadTask = ref.putData(fileBytes);
      final snapshot = await uploadTask.whenComplete(() {});
      
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw 'Failed to upload event banner: $e';
    }
  }

  // Upload gallery image
  Future<String> uploadGalleryImage(XFile file, String eventId) async {
    try {
      final fileName = 'gallery_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('events/gallery/$eventId/$fileName');
      
      final fileBytes = await file.readAsBytes();
      final uploadTask = ref.putData(fileBytes);
      final snapshot = await uploadTask.whenComplete(() {});
      
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw 'Failed to upload gallery image: $e';
    }
  }

  // Upload user profile photo
  Future<String> uploadProfilePhoto(XFile file, String userId) async {
    try {
      final fileName = 'profile_$userId.jpg';
      final ref = _storage.ref().child('users/profiles/$fileName');
      
      final fileBytes = await file.readAsBytes();
      final uploadTask = ref.putData(fileBytes);
      final snapshot = await uploadTask.whenComplete(() {});
      
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw 'Failed to upload profile photo: $e';
    }
  }

  // Upload category icon
  Future<String> uploadCategoryIcon(File file, String categoryId) async {
    try {
      final fileName = 'category_$categoryId.png';
      final ref = _storage.ref().child('categories/$fileName');
      
      final uploadTask = ref.putFile(file);
      final snapshot = await uploadTask.whenComplete(() {});
      
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw 'Failed to upload category icon: $e';
    }
  }

  // Delete file from storage
  Future<void> deleteFile(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (e) {
      throw 'Failed to delete file: $e';
    }
  }

  // Get download URL
  Future<String> getDownloadURL(String path) async {
    try {
      final ref = _storage.ref().child(path);
      return await ref.getDownloadURL();
    } catch (e) {
      throw 'Failed to get download URL: $e';
    }
  }
}
