import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  /// Pick image from gallery
  Future<File?> pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      throw Exception('فشل في اختيار الصورة: $e');
    }
  }

  /// Pick image from camera
  Future<File?> pickImageFromCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      throw Exception('فشل في التقاط الصورة: $e');
    }
  }

  /// Upload driver photo to Firebase Storage
  Future<String> uploadDriverPhoto(String driverId, File imageFile) async {
    try {
      // Create a unique file name
      final String fileName = 'driver_${driverId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final Reference ref = _storage.ref().child('drivers').child(fileName);

      // Upload the file
      final UploadTask uploadTask = ref.putFile(imageFile);
      
      // Wait for upload to complete
      final TaskSnapshot snapshot = await uploadTask;
      
      // Get download URL
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      
      return downloadUrl;
    } catch (e) {
      throw Exception('فشل في رفع الصورة: $e');
    }
  }

  /// Delete driver photo from Firebase Storage
  Future<void> deleteDriverPhoto(String photoUrl) async {
    try {
      if (photoUrl.isEmpty) return;
      
      // Extract the file path from URL
      final Reference ref = _storage.refFromURL(photoUrl);
      
      // Delete the file
      await ref.delete();
    } catch (e) {
      // Ignore error if file doesn't exist
      // Error is silently ignored as file may not exist
    }
  }

  /// Show image picker dialog (Gallery or Camera)
  Future<File?> showImagePickerDialog() async {
    // This will be called from UI with actual dialog
    // For now, default to gallery
    return await pickImageFromGallery();
  }
}
