import 'package:material_ui/material_ui.dart';
import 'package:lottie/lottie.dart'; // Add this to pubspec.yaml
import 'package:easy_localization/easy_localization.dart';
class ErrorScreen extends StatelessWidget {
  final VoidCallback onRetry;
  final String errorMessage;

  const ErrorScreen({
    super.key,
    required this.onRetry,
    this.errorMessage = "Server Error or No Network Connection",
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              'assets/nocnx.json', // Add your Lottie file
              width: 200,
              height: 200,
              fit: BoxFit.cover,
            ),
            const SizedBox(height: 20),
            Text(
              errorMessage.tr(),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: onRetry,
              child: Text("Retry".tr()),
            ),
          ],
        ),
      ),
    );
  }
}