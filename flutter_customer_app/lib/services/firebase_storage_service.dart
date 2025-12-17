import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:path/path.dart';

class FirebaseStorageService {
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  // Upload movie image and return download URL
  static Future<String> uploadMovieImage(File imageFile) async {
    try {
      // Create unique filename
      String fileName =
          'movie_${DateTime.now().millisecondsSinceEpoch}${extension(imageFile.path)}';

      // Reference to storage location
      Reference storageRef = _storage.ref().child('movie_images/$fileName');

      // Upload file
      UploadTask uploadTask = storageRef.putFile(imageFile);

      // Wait for upload to complete
      TaskSnapshot snapshot = await uploadTask;

      // Get download URL
      String downloadUrl = await snapshot.ref.getDownloadURL();

      return downloadUrl;
    } catch (e) {
      print('Error uploading image: $e');
      rethrow;
    }
  }

  // Delete movie image from storage
  static Future<void> deleteMovieImage(String imageUrl) async {
    try {
      // Extract file path from URL
      final ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      print('Error deleting image: $e');
      // Don't rethrow as this might be called during movie deletion
      // and we don't want to prevent movie deletion if image deletion fails
    }
  }
}
