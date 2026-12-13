import 'dart:convert';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BluetoothHelper {
  static Future<List<BluetoothDevice>> scanAndConnectToDevice() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final info = await DeviceInfoPlugin().androidInfo;
      final permissions = info.version.sdkInt >= 31
          ? [Permission.bluetoothScan, Permission.bluetoothConnect]
          : [Permission.locationWhenInUse];
      final statuses = await permissions.request();
      if (statuses.values.any((status) => !status.isGranted)) {
        throw Exception('Bluetooth permissions denied');
      }
    }
    final foundDevices = <String, BluetoothDevice>{};
    final subscription = FlutterBluePlus.scanResults.listen((results) {
      for (final result in results) {
        if (result.device.platformName.contains('FireSystem')) {
          foundDevices[result.device.remoteId.str] = result.device;
        }
      }
    });
    try {
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 5));
      await FlutterBluePlus.isScanning.where((scanning) => !scanning).first;
      return foundDevices.values.toList();
    } finally {
      await FlutterBluePlus.stopScan();
      await subscription.cancel();
    }
  }

  static Future<void> sendWifiCredentials(
    BluetoothDevice device,
    String ssid,
    String password,
  ) async {
    await device.connect();

    try {
    List<BluetoothService> services = await device.discoverServices();
    for (var service in services) {
      for (var characteristic in service.characteristics) {
        if (characteristic.properties.write) {
          final payload = jsonEncode({'ssid': ssid, 'pass': password});
          await characteristic.write(utf8.encode(payload));
        }
      }
    }

    } finally {
      await device.disconnect();
    }
  }
}
