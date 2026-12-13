// ignore_for_file: file_names
import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:fireguardfrontend/main.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';
import 'package:lottie/lottie.dart';
import 'firebase_messaging_service.dart';
import 'package:url_launcher/url_launcher.dart';

class Home extends StatelessWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context) {
    return const HomeScreen(); // Remove MaterialApp wrapper
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  bool isConnected = true;
  bool dangerDetected = false;
  bool waterPumpOn = false;
  bool airFanOn = false;
  double temperature = 0.0;
  bool smokeDetected = false;
  bool fireDetected = false;
  bool gasDetected = false;
  int smokeValue = 0;
  int gasValue = 0;
  bool isLoading = true;
  bool hasError = false;
  String errorMessage = '';
  double dangerTemperatureThreshold = 45.0;
  Timer? refreshTimer;
  DateTime? lastNotifTime;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    loadInitialData();
    getSystemCode().then((code) {
      if (mounted) FirebaseMessagingService.startMonitoring(code);
    });
    _startAutoRefresh();
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    super.dispose();
  }

  void _startAutoRefresh() {
    refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        _refreshData();
      }
    });
  }

  bool _refreshing = false;

  Future<void> _refreshData() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
    final systemCode = await getSystemCode();
    if (systemCode.isNotEmpty) {
      await Future.wait([
        _fetchSensorData(systemCode),
        _fetchDeviceStatus(systemCode),
      ]);
    }
    } finally {
      _refreshing = false;
    }
  }

  Future<void> loadInitialData() async {
    setState(() {
      isLoading = true;
      hasError = false;
    });

    final connected = await ApiService.hasNetworkConnection();
    if (!mounted) return;
    if (!connected) {
      setState(() {
        hasError = true;
        errorMessage = 'No internet connection'.tr();
        isLoading = false;
      });
      return;
    }

    final systemCode = await getSystemCode();
    
    if (systemCode.isNotEmpty) {
      try {
        await Future.wait([
          _fetchSensorData(systemCode),
          _fetchDeviceStatus(systemCode),
        ]);
      } catch (e) {
        if (!mounted) return;
        setState(() {
          hasError = true;
          errorMessage = 'Server error: ${e.toString()}'.tr();
        });
        if (kDebugMode) {
          print("Error loading initial data: $e");
        }
      }
    }
    
    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _fetchSensorData(String systemCode) async {
    try {
      final data = await ApiService.getSensorData(systemCode);
      if (!mounted) return;
      setState(() {
        temperature = (data['temperature'] as num?)?.toDouble() ?? 0.0;
        hasError = false;
        smokeValue = data['smoke_value'] ?? 0;
        gasValue = data['gas_value'] ?? 0;
        fireDetected = data['fire'] ?? false;
        smokeDetected = 1200 < smokeValue && smokeValue <= 3000;
        gasDetected = gasValue > 1200;
        dangerDetected = smokeDetected || fireDetected || gasDetected || temperature >= dangerTemperatureThreshold;
      });

      if (dangerDetected) {
        if (lastNotifTime == null || DateTime.now().difference(lastNotifTime!) > const Duration(seconds: 10)) {
          await FirebaseMessagingService.showDanger(
            "🚨 Danger Detected!".tr(), "Check your App NOW !".tr());
          lastNotifTime = DateTime.now();
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        hasError = true;
        errorMessage = e.toString();
      });
    }
  }

  Future<void> _fetchDeviceStatus(String systemCode) async {
    if (systemCode.isEmpty) return;

    try {
      final data = await ApiService.getDeviceStatus(systemCode);
      if (!mounted) return;
      setState(() {
        waterPumpOn = data['water_pump'] ?? false;
        airFanOn = data['air_fan'] ?? false;
      });
    } catch (e) {
      if (kDebugMode) print("Error fetching device status: $e");
    }
  }

  Future<void> navigateToSettings(BuildContext context) async {
  final systemCode = await MyApp.getSystemCodeFromPrefs();
  if (!context.mounted) return;
  Navigator.pushNamedAndRemoveUntil(
    context,
    '/settings',
    (route) => false,
    arguments: {'systemCode': systemCode},
  );
}

  Future<String> getSystemCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("system_code") ?? "";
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
              onPressed: loadInitialData,
              child: const Text('Retry').tr(),
            ),
          ],
        ),
      ),
    );
  }

  Widget customIcon(String assetName, {double size = 40, Color? color}) {
    return Image.asset(
      'assets/icons/$assetName.png',
      width: size,
      height: size,
      color: color,
      errorBuilder: (context, error, stackTrace) => const Icon(Icons.error),
    );
  }

  Widget _buildSensorCircle(
    String iconName,
    String title,
    String value,
    bool isDanger, {
    bool showValue = true,
  }) {
    return Container(
      width: 120,
      height: 120,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isDanger ? Colors.red[50] : Colors.green[50],
        borderRadius: BorderRadius.circular(60),
        border: Border.all(
          color: isDanger ? Colors.red : Colors.green,
          width: 2,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          customIcon(iconName),
          const SizedBox(height: 4),
          Text(
            title.tr(),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          if (showValue) Text(value, style: const TextStyle(fontSize: 12)),
          Text(
            isDanger ? "Detected".tr() : "None".tr(),
            style: TextStyle(
              fontSize: 15,
              color: isDanger ? Colors.red : Colors.green,
            ),
          ),
        ],
      ),
    );
  }

  Widget controlButton(
    String title, 
    bool isOn, 
    Widget icon, 
    VoidCallback? onPressed, {
    bool fireDetected = false,
  }) {
    final isDisabled = onPressed == null;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDisabled ? Colors.grey : Colors.black,
              width: 2,
            ),
          ),
          child: Column(
            children: [
              icon,
              const SizedBox(height: 5),
              Text(
                title.tr(),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDisabled ? Colors.grey : Colors.black,
                ),
              ),
              Switch(
                value: isOn,
                onChanged: isDisabled ? null : (value) => onPressed(),
                activeThumbColor: Colors.green,
                inactiveTrackColor: Colors.red[200],
              ),
            ],
          ),
        ),
        if (isDisabled && title == "Air Fan".tr() && fireDetected)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              "Disabled during fire".tr(),
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget navButton(String title, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, size: 40, color: Colors.black),
          const SizedBox(height: 5),
          Text(
            title.tr(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (hasError) {
      return _buildErrorScreen();
    }
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.grey[200],
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text("FireGuardly"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              loadInitialData();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Refreshing data...".tr())),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: "Support & Feedback".tr(),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text("Support & Feedback".tr()),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("Need help or want to send feedback?".tr()),
                      const SizedBox(height: 10),
                    ],
                  ),
                  actions: [
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pushNamed(context, '/support');
                      },
                      icon: const Icon(Icons.support_agent),
                      label: const Text("Support").tr(),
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
                      label: const Text("Feedback").tr(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 68, 255, 93),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "Hello!".tr(),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              Text(
                "Smart fire detection System Dashboard".tr(),
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 10),
              
              // Main Circle with Sensors
              Center(
                child: SizedBox(
                  width: 340,
                  height: 340,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Main Circle
                      Container(
                        padding: const EdgeInsets.all(25),
                        decoration: BoxDecoration(
                          color: dangerDetected ? Colors.red[50] : Colors.green[50],
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: dangerDetected ? Colors.red : Colors.green,
                            width: 3,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 10,
                              offset: Offset(4, 4),
                        )],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              dangerDetected ? Icons.warning : Icons.check_circle,
                              color: dangerDetected ? Colors.red : Colors.green,
                              size: 100,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              dangerDetected ? "DANGER DETECTED!".tr() : "NO DANGER DETECTED".tr(),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: dangerDetected ? Colors.red : Colors.green,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),

                      // Sensor Circles
                      Positioned(
                        top: 0,
                        left: 0,
                        child: _buildSensorCircle(
                          'temp',
                          'TEMP',
                          temperature.toStringAsFixed(1),
                          temperature >= dangerTemperatureThreshold,
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: _buildSensorCircle(
                          'smoke',
                          'SMOKE',
                          "${smokeValue}ppm",
                          smokeDetected,
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        child: _buildSensorCircle(
                          'fire',
                          'FIRE',
                          '',
                          fireDetected,
                          showValue: false,
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: _buildSensorCircle(
                          'gas',
                          'GAS',
                          "${gasValue}ppm",
                          gasDetected,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Control Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  controlButton(
                    'Water Sprinkler', 
                    waterPumpOn, 
                    customIcon('waterpump2'),
                    () async { 
                      try {
                        final systemCode = await getSystemCode();
                        if (!mounted) return;
                        if (systemCode.isNotEmpty) {
                          setState(() => waterPumpOn = !waterPumpOn);
                          await ApiService.updateDevices(systemCode, waterPumpOn, airFanOn);
                        }
                      } catch (e) {
                        if (!mounted) return;
                        setState(() {
                          waterPumpOn = !waterPumpOn;
                          hasError = true;
                          errorMessage = "Failed to update pump: ${e.toString()}".tr();
                        });
                      }
                    },
                  ),
                  controlButton(
                    "Air Fan", 
                    airFanOn, 
                    customIcon('airfan'),
                    fireDetected ? null : () async {
                      try {
                        final systemCode = await getSystemCode();
                        if (!mounted) return;
                        if (systemCode.isEmpty) return;
                        
                        setState(() => airFanOn = !airFanOn);
                        await ApiService.updateDevices(systemCode, waterPumpOn, airFanOn);
                      } catch (e) {
                        if (!mounted) return;
                        setState(() {
                          hasError = true;
                          errorMessage = "Failed to update fan: ${e.toString()}".tr();
                        });
                        setState(() => airFanOn = !airFanOn);
                      }
                    },
                    fireDetected: fireDetected,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Additional Buttons
              ElevatedButton.icon(
                icon: const Icon(Icons.show_chart, color: Colors.black),
                label: Text(
  "View Charts".tr(),
  style: const TextStyle(fontWeight: FontWeight.bold),
),
                onPressed: () async {
                  final systemCode = await getSystemCode();
                  if (context.mounted && systemCode.isNotEmpty) {
                    Navigator.pushNamed(context, '/charts');
                  }
                },
              ),
              const SizedBox(height: 10),
              // Camera View Button
              ElevatedButton.icon(
                onPressed: () async {
  final systemCode = await getSystemCode();
  final ip = await ApiService.fetchCameraIP(systemCode);
  if (!context.mounted) return;

  if (ip != null) {
    final cameraUrl = 'http://$ip';
    final uri = Uri.parse(cameraUrl);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not open camera. Check network or URL!")),
      );
    }
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("No camera IP found for this system")),
    );
  }
},
                icon: customIcon('camera', size: 24),
                label: Text("Camera View".tr(), style: const TextStyle(fontWeight: FontWeight.bold),
              ),
          )],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
  items: [
    BottomNavigationBarItem(
      icon: const Icon(Icons.dashboard),
      label: 'Dashboard'.tr(),
    ),
    BottomNavigationBarItem(
      icon: const Icon(Icons.settings),
      label: 'Settings'.tr(),
    ),
  ],
  currentIndex: _currentIndex,
  selectedItemColor: const Color.fromARGB(255, 9, 12, 14),
  onTap: (index) {
    setState(() => _currentIndex = index);
    if (index == 0) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/home',
        (route) => false,
      );
    } else if (index == 1) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/settings',
        (route) => false,
      );
    }
  },
),
    );
  }
}

class ChartsPage extends StatelessWidget {
  const ChartsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Sensor Charts").tr()),
      body: Center(child: const Text("Charts will be displayed here").tr()),
    );
  }
}