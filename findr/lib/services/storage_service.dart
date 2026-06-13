import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  /// Pick image from camera or gallery
  Future<File?> pickImage({required ImageSource source}) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 1080,
      maxHeight: 1080,
      imageQuality: 85,
    );
    if (pickedFile != null) {
      return File(pickedFile.path);
    }
    return null;
  }

  /// Upload item photo
  Future<String> uploadItemPhoto(String itemId, File file) async {
    final ref = _storage.ref().child('items/$itemId/photo.jpg');
    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  /// Upload user profile photo
  Future<String> uploadUserPhoto(String userId, File file) async {
    final ref = _storage.ref().child('users/$userId/profile.jpg');
    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  /// Upload voice note
  Future<String> uploadVoiceNote(String chatId, String messageId, File file) async {
    final ref = _storage.ref().child('chats/$chatId/$messageId.m4a');
    await ref.putFile(
      file, 
      SettableMetadata(contentType: 'audio/m4a')
    );
    return await ref.getDownloadURL();
  }

  /// Upload chat image or video
  Future<String> uploadChatMedia(String chatId, String messageId, File file, bool isVideo) async {
    final ext = isVideo ? 'mp4' : 'jpg';
    final contentType = isVideo ? 'video/mp4' : 'image/jpeg';
    final ref = _storage.ref().child('chats/$chatId/$messageId.$ext');
    await ref.putFile(
      file, 
      SettableMetadata(contentType: contentType)
    );
    return await ref.getDownloadURL();
  }

  /// Delete file from storage
  Future<void> deleteFile(String path) async {
    try {
      await _storage.ref().child(path).delete();
    } catch (e) {
      // File might not exist
    }
  }
}
