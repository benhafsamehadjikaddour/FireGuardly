import 'firebase_messaging_service.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy show InputDecoration, OutlineInputBorder, Material;
import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:fireguardfrontend/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl_phone_field/intl_phone_field.dart';

class SettingsPage extends StatefulWidget {
  final String? systemCode;

  const SettingsPage({super.key, this.systemCode});

  @override
  SettingsPageState createState() => SettingsPageState();
}

class SettingsPageState extends State<SettingsPage> {
  final TextEditingController _numberController = TextEditingController();
  List<String> emergencyNumbers = [];
  String systemCode = "";
  List<dynamic> alertHistory = [];
  bool isLoadingHistory = false;
  int _currentIndex = 1; // Settings is active by default
  List<dynamic> userPayments = [];

  @override
  void initState() {
    super.initState();
    _loadSystemCode().then((_) {
      if (!mounted) return;
      if (systemCode.isNotEmpty) {
        _fetchAlertHistory();
        _fetchEmergencyNumbers();
        _fetchPayments(); // 🔄 Load user purchases
      }
    });
  }

  @override
  void dispose() {
    _numberController.dispose();
    super.dispose();
  }

  Widget emergencyIcon() => customIcon('emergency', size: 24);
  Widget sosIcon() => customIcon('sos', size: 24);
  Widget logoutIcon() => customIcon('logout', size: 24);
  
  Widget customIcon(String assetName, {double size = 24, Color? color}) {
    return Image.asset(
      'assets/icons/$assetName.png',
      width: size,
      height: size,
      color: color,
    );
  }

  Future<void> _fetchAlertHistory() async {
    if (systemCode.isEmpty) return;
    
    setState(() => isLoadingHistory = true);
    try {
      final history = await ApiService.getAlertHistory(systemCode);
      if (!mounted) return;
      setState(() {
        alertHistory = history;
        if (kDebugMode) {
          print("Loaded ${alertHistory.length} alerts");
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to load history: ${e.toString()}")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoadingHistory = false);
      }
    }
  }

  Future<void> _loadSystemCode() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      systemCode = widget.systemCode ?? prefs.getString("system_code") ?? "";
    });
  }

  Future<void> _fetchEmergencyNumbers() async {
    try {
    if (systemCode.isEmpty) return;
    final numbers = await ApiService.getEmergencyNumbers(systemCode);
    if (!mounted) return;
    setState(() {
      emergencyNumbers = numbers;
    });
      } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
} 

  Future<void> _addEmergencyNumber(String fullNumber) async {
    try {
    final response = await ApiService.addEmergencyNumbers(systemCode, [fullNumber]);
    if (!mounted) return;
    if (response) {
      setState(() {
        if (!emergencyNumbers.contains(fullNumber)) emergencyNumbers.add(fullNumber);
      });
      _numberController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("✅ Number added successfully!"),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Failed to add number.")));
    }
      } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
} 

  Future<void> _deleteEmergencyNumber(int index) async {
    try {
    final numberToDelete = emergencyNumbers[index];
    final response = await ApiService.deleteEmergencyNumber(systemCode, numberToDelete);
    if (!mounted) return;
    if (response) {
      setState(() {
        emergencyNumbers.remove(numberToDelete);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("✅ Number deleted successfully!"),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Failed to delete number.")));
    }
      } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
} 

// payment function
Future<void> _fetchPayments() async {
    try {
  if (systemCode.isEmpty) return;
  final payments = await getPayments(systemCode);
  if (!mounted) return;
  setState(() => userPayments = payments);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
} 

// Logout function
  Future<void> _logout() async {
    try {
      final _ = await ApiService.logout();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove("system_code");
      await FirebaseMessagingService.stopMonitoring();
      
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/login',
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Logout failed: ${e.toString()}")),
        );
      }
    }
  }

  void _showAddNumberDialog(bool isSOS) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        String enteredNumber = "";

        return AlertDialog(
          title: Text(isSOS ? "Add SOS Number".tr() : "Add Emergency Number".tr()),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isSOS)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    "Please add your country code with (+) like '+213'".tr(),
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                ),
              isSOS
                  ? TextField(
                      controller: _numberController,
                      keyboardType: TextInputType.phone,
                      maxLength: 15,
                      decoration: InputDecoration(
                        labelText: "Enter SOS Number with country code".tr(),
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        enteredNumber = value;
                      },
                    )
                  : legacy.Material(
                    color: Colors.transparent,
                    child: IntlPhoneField(
                      controller: _numberController,
                      decoration: legacy.InputDecoration(
                        labelText: "Phone Number".tr(),
                        border: const legacy.OutlineInputBorder(),
                      ),
                      initialCountryCode: 'DZ',
                      onChanged: (phone) {
                        enteredNumber = phone.completeNumber;
                      },
                      validator: (phone) {
                        if (phone == null || phone.completeNumber.isEmpty) {
                          return "Please enter a valid number".tr();
                        }
                        return null;
                      },
                    ),
                  ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text("Cancel".tr()),
            ),
            ElevatedButton(
              onPressed: () {
                if (enteredNumber.isNotEmpty) {
                  if (isSOS && !enteredNumber.startsWith('+')) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("Please include country code with +".tr()),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }
                  
                  _addEmergencyNumber(enteredNumber);
                  Navigator.of(context).pop();


                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Please enter a valid number".tr()),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: Text("Add".tr()),
            ),
          ],
        );
      },
    );
  }

  void _showAddedNumbersDialog() async {
    try {
      await _fetchEmergencyNumbers();
      if (!mounted) return;
      setState(() {});

      if (emergencyNumbers.isNotEmpty) {
        if (kDebugMode) {
          print("✅ Added numbers displayed");
        }
      } else {
        if (kDebugMode) {
          print("⚠️ Added numbers didn't display");
        }
      }

      ScrollController scrollController = ScrollController();

      Future.delayed(Duration.zero, () {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text("Added Emergency Numbers".tr()),
              content: emergencyNumbers.isEmpty
                  ? Text("No emergency numbers added".tr())
                  : SizedBox(
                      height: 300,
                      width: double.maxFinite,
                      child: Scrollbar(
                        controller: scrollController,
                        thumbVisibility: true,
                        child: ListView.builder(
                          controller: scrollController,
                          shrinkWrap: true,
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: emergencyNumbers.length,
                          itemBuilder: (context, index) {
                            return ListTile(
                              title: Text(emergencyNumbers[index]),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () async {
                                  await _deleteEmergencyNumber(index);
                                  if (!context.mounted) return;
                                  Navigator.of(context).pop();
                                  _showAddedNumbersDialog();
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text("Close".tr()),
                ),
              ],
            );
          },
        );
      });
    } catch (e) {
      if (kDebugMode) {
        print("❌ Error displaying numbers: $e");
      }
    }
  }

  Widget _buildHistoryList() {
    return ExpansionTile(
      initiallyExpanded: false,
      title: Row(
        children: [
          const Icon(Icons.history, color: Colors.orange),
          const SizedBox(width: 8),
          Text("${"Alert History".tr()} (${alertHistory.length})"),
          if (isLoadingHistory) 
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      children: [
        Container(
          constraints: const BoxConstraints(maxHeight: 300),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(8),
          ),
          child: alertHistory.isEmpty
              ? Center(child: Text("No alerts recorded".tr()))
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: alertHistory.length,
                  itemBuilder: (context, index) {
                    final alert = alertHistory[index];
                    return ListTile(
                      leading: Icon(
                        alert['is_danger'] ? Icons.warning : Icons.info,
                        color: alert['is_danger'] ? Colors.red : Colors.blue,
                      ),
                      title: Text(alert['message']),
                      subtitle: Text(
                        DateFormat('MMM dd, HH:mm').format(
                          DateTime.parse(alert['timestamp']),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      title: Text("Settings".tr(), style: const TextStyle(color: Colors.black)),
      backgroundColor: Colors.white,
      elevation: 0,
      iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _fetchAlertHistory();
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
                      Text("Need help or want to send feedback ?".tr()),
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
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          Text(
                            'Hello!'.tr(),
                            style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.black),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            "Smart Fire Detection System Settings".tr(),
                            style: const TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                          const SizedBox(height: 20),
// 💳 Button to go to the Payment Screen
ElevatedButton.icon(
  onPressed: () {
    Navigator.pushNamed(context, '/payment'); // Navigate to payment screen
  },
  icon: const Icon(Icons.payment),
  label: Text("Buy Plan / Subscription".tr()),
  style: ElevatedButton.styleFrom(
    backgroundColor: Colors.green[50],
    foregroundColor: Colors.green[800],
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
  ),
),

const SizedBox(height: 20),

// 📜 Show Purchased Plans if available
if (userPayments.isNotEmpty) ...[
  sectionTitle("Purchased Plans".tr()),
  const SizedBox(height: 10),
  Column(
    children: userPayments.map((plan) {
      final String type = plan['plan_type'] ?? '';
      final String expires = plan['expires_at'] ?? '';
      final String price = plan['amount']?.toString() ?? '0';

      final formatted = expires.isNotEmpty
          ? DateFormat('yyyy-MM-dd').format(DateTime.parse(expires))
          : 'Unknown';

      return ListTile(
        leading: const Icon(Icons.check_circle, color: Colors.green),
        title: Text("${translatePlanName(type)} – $price DA"),
        subtitle: Text("Valid until: $formatted"),
      );
    }).toList(),
  ),
  const SizedBox(height: 20),
],

                        ],
                      ),
                    ),
                    const Divider(),
                    const SizedBox(height: 10),
ListTile(
  leading: const Icon(Icons.language),
  title: Text('change_language'.tr()),
  trailing: DropdownButton<Locale>(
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
),
                    const SizedBox(height: 10),
                    sectionTitle("Contacts".tr()),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          onPressed: () => _showAddNumberDialog(false),
                          icon: Column(
                            children: [
                              emergencyIcon(),
                              const SizedBox(height: 4),
                              Text("Add Number".tr(), style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.blue[50],
                            padding: const EdgeInsets.all(16),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _showAddNumberDialog(true),
                          icon: Column(
                            children: [
                              sosIcon(),
                              const SizedBox(height: 4),
                              Text("Add SOS".tr(), style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.red[50],
                            padding: const EdgeInsets.all(16),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: _showAddedNumbersDialog,
                      child: Text("Show Added Numbers".tr()),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _fetchAlertHistory,
                      icon: const Icon(Icons.refresh),
                      label: Text("Refresh History".tr()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[50],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildHistoryList(),
                    const SizedBox(height: 20),
                    logoutButton(_logout),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    bottomNavigationBar: BottomNavigationBar(
  currentIndex: _currentIndex,
  onTap: (index) {
    setState(() => _currentIndex = index);
    if (index == 0) {
      Navigator.pushReplacementNamed(
        context,
        '/home', // This will switch to dashboard without a full refresh
      );
    }
    // No action needed for index 1 (settings)
  },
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
),
    );
  }

  Widget sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
          fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black),
    );
  }

  String translatePlanName(String type) {
    switch (type) {
      case 'basic':
        return "Basic".tr();
      case 'premium':
        return "Premium".tr();
      case 'pro':
        return "Pro".tr();
      default:
        return type.tr();
    }
  }

  Widget logoutButton(Function() onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: logoutIcon(),
      label: Text("Log out".tr()),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red[50],
        foregroundColor: Colors.red,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    );
  }
}