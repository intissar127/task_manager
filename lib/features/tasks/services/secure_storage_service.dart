import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const _keyUserId = 'userId';
  static const _keyUserEmail = 'user_email';
  //Sauvegarder les infos utiliateur apres login
  static Future<void> saveUserSession({
    required String userId,
    required String email,
  }) async {
    await _storage.write(key: _keyUserId, value: userId);
    await _storage.write(key: _keyUserEmail, value: email);
  }

  static Future<String?> getUserId() async {
    return await _storage.read(key: _keyUserId);
  }

  static Future<void> clearUserSession() async {
    await _storage.deleteAll();
  }
}
