import 'auth_service.dart';
import 'firebase_messaging_service.dart';

// Legacy helper names now route to local notifications.
Future<void> sendNotif(String title, String body, List<String> tokens) async {
  if (tokens.isNotEmpty) await FirebaseMessagingService.showDanger(title, body);
}

Future<List<String>> getMerchantFCMTokens(String userId) =>
    AuthService.getUserFCMTokens(userId);

Future<String?> getMerchantFCMToken(String userId) async {
  final systems = await getMerchantFCMTokens(userId);
  return systems.isEmpty ? null : systems.first;
}
