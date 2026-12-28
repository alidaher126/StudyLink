import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionService {
  static const storage = FlutterSecureStorage();

  static const String sessionKey = 'studylink_token';

  static Future<void> saveToken(String token) async {
    await storage.write(
      key: sessionKey,
      value: token,
    );
  }

  static Future<String?> getToken() async {
    return await storage.read(
      key: sessionKey,
    );
  }

  static Future<void> clearToken() async {
    await storage.delete(
      key: sessionKey,
    );
  }
}