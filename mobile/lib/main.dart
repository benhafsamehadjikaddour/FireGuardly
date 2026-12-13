import 'package:fireguardfrontend/chart_screen.dart';
import 'package:fireguardfrontend/payment_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/easy_localization.dart';
// Flutter widgets and material_ui widgets use distinct localization types.
// ignore: deprecated_member_use
import 'package:flutter_localizations/flutter_localizations.dart' as flutter_l10n;

import 'Home.dart';
import 'firebase_messaging_service.dart';
import 'login_screen.dart';
import 'settings.dart';
import 'support_page.dart';
import 'feedback_page.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  // Enhanced error handling
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    if (kDebugMode) {
      print('Caught framework error: ${details.exception}\n${details.stack}');
    }
    // Consider adding crash analytics here
  };

  await setupNotificationChannel();
  await requestNotificationPermissions();
  await FirebaseMessagingService.initialize();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: const MyApp(),
    ),
  );
}

Future<void> setupNotificationChannel() async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      importance: Importance.max,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }
}

Future<void> requestNotificationPermissions() async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    final status = await Permission.notification.request();
    if (kDebugMode) {
      print('Notification permission status: ${status.toString()}');
    }
  }


}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
Widget build(BuildContext context) {
  return MaterialApp(
    theme: _buildAppTheme(context), // Pass context here
    debugShowCheckedModeBanner: false,
    localizationsDelegates: [
      ...context.localizationDelegates,
      ...GlobalMaterialLocalizations.delegates,
      // ignore: deprecated_member_use
      flutter_l10n.GlobalMaterialLocalizations.delegate,
      // ignore: deprecated_member_use
      flutter_l10n.GlobalCupertinoLocalizations.delegate,
      flutter_l10n.GlobalWidgetsLocalizations.delegate,
    ],
    supportedLocales: context.supportedLocales,
    locale: context.locale,
    initialRoute: '/splash',
    routes: {
      '/splash': (context) => const SplashScreen(),
      '/': (context) => _buildInitialRoute(),
      '/login': (context) => const LoginScreen(),
      '/home': (context) => const Home(),
      '/settings': (context) => _buildSettingsRoute(),
      '/support': (context) => const SupportPage(),
      '/feedback': (context) => const FeedbackPage(),
      '/charts': (context) => _buildChartRoute(),
      '/payment': (context) => const PaymentScreen(),

    },
  );
}

ThemeData _buildAppTheme(BuildContext context) {
  // Get base text theme based on language
  final baseTextTheme = (EasyLocalization.of(context)?.locale.languageCode == 'ar')
      ? ThemeData().textTheme.apply(fontFamily: 'Tajawal')
      : ThemeData().textTheme.apply(fontFamily: 'Poppins');

  return ThemeData(
    primarySwatch: Colors.blue,
    scaffoldBackgroundColor: Colors.white,
    textTheme: baseTextTheme.copyWith(
      // Override specific text styles
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        color: Colors.black,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      // Add other custom text styles as needed
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      elevation: 0,
      iconTheme: const IconThemeData(color: Colors.black),
      titleTextStyle: baseTextTheme.titleLarge?.copyWith(
        color: Colors.black,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      selectedItemColor: Color.fromARGB(255, 9, 12, 14),
      unselectedItemColor: Colors.grey,
    ),
  );
}

  Widget _buildInitialRoute() {
    return FutureBuilder<String>(
      future: MyApp.getSystemCodeFromPrefs(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text('error_loading_data'.tr(args: [snapshot.error.toString()])),
          )
          );
        }

        return snapshot.data?.isNotEmpty == true 
            ? const Home() 
            : const LoginScreen();
      },
    );
  }

  Widget _buildSettingsRoute() {
    return FutureBuilder<String>(
      future: MyApp.getSystemCodeFromPrefs(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return SettingsPage(
          systemCode: snapshot.data ?? "",
          key: ValueKey(snapshot.data), // Ensure rebuild when code changes
        );
      },
    );
  }

  Widget _buildChartRoute() {
    return FutureBuilder<String>(
      future: MyApp.getSystemCodeFromPrefs(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        
        if (snapshot.hasError || !(snapshot.hasData && snapshot.data!.isNotEmpty)) {
          return Scaffold(
            appBar: AppBar(title: Text('error'.tr())),
            body: Center(child: Text('invalid_system_code'.tr())),
          );
        }
        
        return ChartScreen(systemCode: snapshot.data!);
      },
    );
  }

  static Future<String> getSystemCodeFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString("system_code") ?? "";
    } catch (e) {
      if (kDebugMode) print('SharedPreferences error: $e');
      return "";
    }
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );

    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) Navigator.pushReplacementNamed(context, '/');
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 243, 94, 94),
      body: Center(
        child: FadeTransition(
          opacity: _animation,
          child: Image.asset('assets/logo.png'),
        ),
      ),
    );
  }
}
