// File: api_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static String get baseUrl {
    const configured = String.fromEnvironment('API_BASE_URL');
    final url = configured.isNotEmpty ? configured :
        (!kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? 'http://10.0.2.2:8000/api/' : 'http://127.0.0.1:8000/api/');
    return url.endsWith('/') ? url : '$url/';
  }

  // Helper method to get system code
  static Future<String> getSystemCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("system_code") ?? "";
  }

  // Check network connection
  static Future<bool> hasNetworkConnection() async {
    final host = Uri.parse(baseUrl).host;
    if (['localhost', '127.0.0.1', '::1', '10.0.2.2'].contains(host)) return true;
    final connectivityResult = await Connectivity().checkConnectivity();
    return !connectivityResult.contains(ConnectivityResult.none);
  }

  // ✅ Verify system code
  static Future<bool> verifySystemCode(String systemCode) async {
    try {
      if (!await hasNetworkConnection()) {
        throw "No internet connection";
      }

      final response = await http.post(
        Uri.parse("${baseUrl}verify-system-code/"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode
        ({"code": systemCode //hna  .trim() zedt trim t3 decryption wla jsp
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseBody = jsonDecode(response.body);
        return responseBody["isValid"] ?? false;
      } else if (response.statusCode == 404) {
        return false;
      } else {
        throw "Server error";
      }
    } on SocketException {
      throw "No internet connection";
    } on TimeoutException {
      throw "Connection timeout";
    } catch (e) {
      if (kDebugMode) print("Exception: $e");
      throw "Verification failed";
    }
  }

  // ✅ Get sensor data (modified with clean error handling)
  static Future<Map<String, dynamic>> getSensorData(String systemCode) async {
  try {
    if (!await hasNetworkConnection()) {
      throw "No internet connection";
    }

    final response = await http.get(
      Uri.parse("${baseUrl}get-sensor-data/${Uri.encodeComponent(systemCode)}/"),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      return responseData['data'] ?? {};
    } else {
      throw "Server error";
    }
  } on SocketException {
    throw "No internet connection";
  } on TimeoutException {
    throw "Connection timeout";
  } catch (e) {
    if (kDebugMode) print("Error in getSensorData: $e");
    throw "Failed to load sensor data";
  }
}

  // ✅ Update devices status
  static Future<bool> updateDevices(String systemCode, bool waterPump, bool airFan) async {
    if (kDebugMode) {
    print("🚀 Sending device update request:");
  }
  if (kDebugMode) {
    print("   🔵 System Code: $systemCode");
    print("   💧 Water Pump: $waterPump");
    print("   🌬 Air Fan: $airFan");
  }
    try {
       
      if (!await hasNetworkConnection()) {
        throw "No internet connection";
      }

      final response = await http.post(
        Uri.parse("${baseUrl}update-devices/${Uri.encodeComponent(systemCode)}/"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "water_pump": waterPump,
          "air_fan": airFan,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) throw "Device update failed (${response.statusCode})";
      return true;
    } on SocketException {
      throw "No internet connection";
    } on TimeoutException {
      throw "Connection timeout";
    } catch (e) {
      if (kDebugMode) print("Error updating devices: $e");
      throw "Failed to update devices";
    }
  }

  // ✅ Get emergency numbers
  static Future<List<String>> getEmergencyNumbers(String systemCode) async {
    try {
      if (!await hasNetworkConnection()) {
        throw "No internet connection";
      }

      final response = await http.get(
        Uri.parse("${baseUrl}get-emergency-numbers/${Uri.encodeComponent(systemCode)}/"),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return List<String>.from(jsonDecode(response.body)["numbers"]);
      } else {
        throw "Server error";
      }
    } on SocketException {
      throw "No internet connection";
    } on TimeoutException {
      throw "Connection timeout";
    } catch (e) {
      if (kDebugMode) print("Error getting emergency numbers: $e");
      throw "Failed to load numbers";
    }
  }

   static Future<bool> addEmergencyNumbers(String systemCode, List<String> numbers) async {
    final response = await http.post(
      Uri.parse("${baseUrl}add-emergency-numbers/${Uri.encodeComponent(systemCode)}/"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"numbers": numbers}),
    ).timeout(const Duration(seconds: 10));

    return response.statusCode == 200;
  }

  // ✅ حذف رقم طوارئ
  static Future<bool> deleteEmergencyNumber(String systemCode, String number) async {
    final response = await http.post(
      Uri.parse("${baseUrl}delete-emergency-number/${Uri.encodeComponent(systemCode)}/"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"number": number}),
    ).timeout(const Duration(seconds: 10));

    return response.statusCode == 200;
  }

  // ✅ Get device status
  static Future<Map<String, dynamic>> getDeviceStatus(String systemCode) async {
    try {
      if (!await hasNetworkConnection()) {
        throw "No internet connection";
      }

      final response = await http.get(
        Uri.parse("${baseUrl}get-device-status/${Uri.encodeComponent(systemCode)}/"),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) ?? {};
      } else {
        throw "Server error";
      }
    } on SocketException {
      throw "No internet connection";
    } on TimeoutException {
      throw "Connection timeout";
    } catch (e) {
      if (kDebugMode) print("Error getting device status: $e");
      throw "Failed to load device status";
    }
  }

  // ✅ Get camera URL
 static Future<String?> fetchCameraIP(String systemCode) async {
  try {
    final response = await http.get(
      Uri.parse("${baseUrl}get-camera-ip/${Uri.encodeComponent(systemCode)}/"),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      return responseData['camera_ip'] as String?;
    } else {
      return null;
    }
  } catch (e) {
    if (kDebugMode) print("Error fetching camera IP: $e");
    return null;
  }
}




static Future<List<Map<String, dynamic>>> fetchAlertHistory(String systemCode) async {
  try {
    final response = await http.get(
      Uri.parse("${baseUrl}alert-history/${Uri.encodeComponent(systemCode)}/"),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    } else {
      throw "Server error";
    }
  } catch (e) {
    if (kDebugMode) print("Error fetching history: $e");
    rethrow;
  }
}

static Future<List<dynamic>> getAlertHistory(String systemCode) async {
  try {
    final response = await http.get(
      Uri.parse("${baseUrl}alert-history/${Uri.encodeComponent(systemCode)}/"),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw "Failed to load history";
    }
  } catch (e) {
    throw "Connection error: ${e.toString()}";
  }
}

static Future<bool> logAlert(String systemCode, String message) async {
  try {
    final response = await http.post(
      Uri.parse("${baseUrl}create-alert/${Uri.encodeComponent(systemCode)}/"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"message": message, "is_danger": true}),
    ).timeout(const Duration(seconds: 10));
    return response.statusCode == 201;
  } catch (e) {
    return false;
  }
}

  // ✅ Logout
  static Future<bool> logout() async {
    try {
      final response = await http.post(
        Uri.parse("${baseUrl}logout/"),
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) print("Error during logout: $e");
      return false;
    }
  }
}

Future<bool> createPayment(String systemCode, String planType, double amount) async {
  final response = await http.post(
    Uri.parse('${ApiService.baseUrl}create-payment/${Uri.encodeComponent(systemCode)}/'),
    headers: {"Content-Type": "application/json"},
    body: jsonEncode({"plan_type": planType, "amount": amount}),
  ).timeout(const Duration(seconds: 10));
  return response.statusCode == 201;
}

Future<List<dynamic>> getPayments(String systemCode) async {
  final response = await http.get(Uri.parse('${ApiService.baseUrl}get-payments/${Uri.encodeComponent(systemCode)}/')).timeout(const Duration(seconds: 10));
  if (response.statusCode == 200) {
    return jsonDecode(response.body);
  } else {
    return [];
  }
}
Future<void> submitSupportMessage(String kind, String email, String message) async {
  final response = await http.post(
    Uri.parse('${ApiService.baseUrl}support-messages/'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'kind': kind, 'email': email, 'message': message}),
  ).timeout(const Duration(seconds: 10));
  if (response.statusCode != 201) throw Exception('Message could not be saved (${response.statusCode})');
}
