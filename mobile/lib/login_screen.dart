import 'dart:ui';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart'; // تأكد من استيراد ApiService
import 'package:lottie/lottie.dart';
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  LoginScreenState createState() => LoginScreenState();
}

class LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> formstate = GlobalKey();
  final TextEditingController _codeController = TextEditingController(); // تحكم في حقل الكود
  bool code = true;
  bool hasError = false;
  String errorMessage = '';
  bool isLoading = false;
  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }
Widget _buildErrorScreen() {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              'assets/nocnx.json',
              width: 200,
              height: 200,
            ),
            const SizedBox(height: 20),
            Text(
              errorMessage,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.red,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                setState(() => hasError = false);
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
     if (hasError) {
      return _buildErrorScreen();
    }
    
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    return MaterialApp(
      home: Scaffold(
        body: Stack(
          children: [
            // Image broooooo
            Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/aa.jpg'),
                  fit: BoxFit.cover,
                ),
              ),
            ),

            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.3),
                ),
              ),
            ),

            // ybda body
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Form(
                  key: formstate,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo
                      Image.asset(
                        'assets/logo.png',
                        height: 111,
                        width: 450,
                      ),

                      const SizedBox(height: 20),

                      TextFormField(
                        controller: _codeController, // ربط TextEditingController
                        obscureText: code,
                        decoration: InputDecoration(
                          labelText: "Code".tr(),
                          errorStyle: const TextStyle(color: Colors.red),
                          prefixIcon: const Icon(Icons.lock, color: Colors.white),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25.0),
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              code ? Icons.visibility : Icons.visibility_off,
                              color: Colors.white,
                            ),
                            onPressed: () {
                              setState(() {
                                code = !code;
                              });
                            },
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.2),
                        ),
                        style: const TextStyle(color: Colors.white),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez entrer votre Code'.tr();
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 30),

                      // Bouton de Connexion
                      MaterialButton(
  onPressed: () async {
    if (formstate.currentState!.validate()) {
      setState(() {
        isLoading = true;
        hasError = false;
      });
      
      try {
        final code = _codeController.text.trim();
        if (kDebugMode) {
          print('Attempting to verify code: $code'); // Debug print
        }

        final isValid = await ApiService.verifySystemCode(code);
        if (kDebugMode) {
          print('Verification result: $isValid'); // Debug print
        }

        if (isValid) {
          // Save system code
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString("system_code", code);

          if (kDebugMode) {
            print('System code saved successfully'); // Debug print
          }

          if (context.mounted) {
            Navigator.pushNamedAndRemoveUntil(
              context, 
              '/home',
              (route) => false,
            );
          }
        } else {
          throw Exception('Invalid system code'); // More specific error
        }
      } catch (e) {
        if (kDebugMode) {
          print('Login error: $e'); // Debug print
        }
        if (!mounted) return;
        setState(() {
          hasError = true;
          errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      } finally {
        if (mounted) setState(() => isLoading = false);
      }
    }
  },
                        color: const Color.fromARGB(255, 239, 84, 84),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 50, vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
  child: Text(
    "connexion".tr(),
    style: const TextStyle(fontSize: 18, color: Colors.white),
  ),
),
const SizedBox(height: 20),
Row(
  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
  children: [
    ElevatedButton.icon(
      onPressed: () {
        Navigator.pushNamed(context, '/support');
      },
      icon: const Icon(Icons.support_agent),
      label: Text("Support".tr()),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blueAccent,
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
      ),
    ),
    ElevatedButton.icon(
      onPressed: () {
        Navigator.pushNamed(context, '/feedback');
      },
      icon: const Icon(Icons.feedback),
      label: Text("Feedback".tr()),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color.fromARGB(
          255,
          68,
          255,
          93,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
      ),
    ),
  ],
),
const SizedBox(height: 20),
Row(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
    const Icon(Icons.language, color: Colors.orangeAccent),
    const SizedBox(width: 8),
    DropdownButton<Locale>(
      value: context.locale,
      dropdownColor: Colors.white,
      icon: const Icon(Icons.arrow_drop_down, color: Colors.orangeAccent),
      underline: Container(),
      items: const [
        DropdownMenuItem(
          value: Locale('en'),
          child: Text('English'),
        ),
        DropdownMenuItem(
          value: Locale('ar'),
          child: Text('العربية'),
        ),
      ],
      onChanged: (locale) {
        if (locale != null) {
          context.setLocale(locale);
        }
      },
    ),
  ],
),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}