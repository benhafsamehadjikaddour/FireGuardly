import 'firebase_messaging_service.dart';
import 'api_service.dart';

class AuthService {
  // Legacy callers select a local system instead of registering an FCM token.
  static Future<void> saveFCMToken(String userId) =>
      FirebaseMessagingService.startMonitoring(userId);

  static Future<List<String>> getUserFCMTokens(String userId) async {
    final code = await ApiService.getSystemCode();
    return code == userId && code.isNotEmpty ? [code] : [];
  }
}
