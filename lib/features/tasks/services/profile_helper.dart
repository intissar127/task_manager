import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

class ProfileHelper {
  final ImagePicker _picker = ImagePicker();

  /// STATIC HELPER: Converts a file directly to Base64 without opening the picker or saving to db.
  /// Perfect for registration flows!
  static Future<String?> convertFileToBase64(File? file) async {
    if (file == null) return null;
    try {
      List<int> imageBytes = await file.readAsBytes();
      return base64Encode(imageBytes);
    } catch (e) {
      print("Error converting file to Base64: $e");
      return null;
    }
  }

  /// INSTANCE METHOD: Picks a brand new image and updates an existing user document.
  /// Perfect for a Profile/Settings screen!
  Future<void> pickAndSaveProfileImage(String userId) async {
    try {
      // 1. Pick the image from gallery and compress it aggressively
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 35, // Keep quality low to minimize text size
        maxWidth: 250, // Small dimension is perfect for profile circles
      );

      if (pickedFile == null) return;

      // 2. Read the image bytes and convert them to a Base64 text string
      File file = File(pickedFile.path);
      String? base64String = await convertFileToBase64(file);

      if (base64String == null) return;

      // 3. Update that text string directly into Firestore!
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'photoUrl': base64String, // Keeps the key name matching your schema
      });

      print("Profile picture saved successfully to Firestore!");
    } catch (e) {
      print("Error saving image: $e");
    }
  }
}
