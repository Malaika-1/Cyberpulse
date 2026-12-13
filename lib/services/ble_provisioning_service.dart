
import 'dart:async';
import 'dart:convert';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class BleProvisioningService {
  // BLE device name
  static const String deviceName = 'CyberPulse';

  // BLE UUIDs - These must match ESP32 firmware.
  static final Guid serviceUuid = Guid(
    '12345678-1234-1234-1234-1234567890ab',
  );

  static final Guid credentialsUuid = Guid(
    '12345678-1234-1234-1234-1234567890ac',
  );

  static final Guid statusUuid = Guid(
    '12345678-1234-1234-1234-1234567890ad',
  );

  BluetoothDevice? _device;

  BluetoothCharacteristic? _credentialsCharacteristic;
  BluetoothCharacteristic? _statusCharacteristic;

  StreamSubscription<List<ScanResult>>? _scanSubscription;
  StreamSubscription<BluetoothConnectionState>?
      _connectionSubscription;
  StreamSubscription<List<int>>? _statusSubscription;

  final StreamController<List<ScanResult>>
      _scanResultsController =
      StreamController<List<ScanResult>>.broadcast();

  final StreamController<String> _statusController =
      StreamController<String>.broadcast();

  bool _isScanning = false;
  bool _isConnected = false;

  bool get isScanning => _isScanning;

  bool get isConnected => _isConnected;

  BluetoothDevice? get connectedDevice => _device;

  Stream<List<ScanResult>> get scanResults =>
      _scanResultsController.stream;

  Stream<String> get statusStream =>
      _statusController.stream;

  // Request Android Bluetooth permissions.
  Future<bool> requestPermissions() async {
    try {
      final scan = await Permission.bluetoothScan.request();
      final connect =
          await Permission.bluetoothConnect.request();

      if (!scan.isGranted || !connect.isGranted) {
        return false;
      }

      return true;
    } catch (e) {
      _statusController.add(
        'Permission error: $e',
      );
      return false;
    }
  }

  // Check whether Bluetooth is enabled.
  Future<bool> isBluetoothAvailable() async {
    try {
      return await FlutterBluePlus.isSupported;
    } catch (_) {
      return false;
    }
  }

  // Scan for CyberPulse ESP32.
  Future<void> startScan({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    if (_isScanning) return;

    final permissionGranted =
        await requestPermissions();

    if (!permissionGranted) {
      _statusController.add(
        'Bluetooth permissions not granted.',
      );
      return;
    }

    final supported = await isBluetoothAvailable();

    if (!supported) {
      _statusController.add(
        'Bluetooth is not supported on this device.',
      );
      return;
    }

    try {
      _isScanning = true;

      _statusController.add(
        'Searching for CyberPulse...',
      );

      await _scanSubscription?.cancel();

      _scanSubscription =
          FlutterBluePlus.onScanResults.listen(
        (results) {
          if (_scanResultsController.isClosed) return;

          final filteredResults = results.where((result) {
            final name = result.device.platformName
                .trim()
                .toLowerCase();

            return name == deviceName.toLowerCase() ||
                result.advertisementData.advName
                    .trim()
                    .toLowerCase() ==
                    deviceName.toLowerCase();
          }).toList();

          _scanResultsController.add(filteredResults);
        },
        onError: (error) {
          _statusController.add(
            'Scan error: $error',
          );
        },
      );

      await FlutterBluePlus.startScan(
        withServices: [serviceUuid],
        timeout: timeout,
      );

     await FlutterBluePlus.isScanning
    .firstWhere((scanning) => scanning == false);

      _isScanning = false;

      _statusController.add(
        'Bluetooth scan completed.',
      );
    } catch (e) {
      _isScanning = false;

      _statusController.add(
        'Unable to scan: $e',
      );
    }
  }

  // Stop scanning.
  Future<void> stopScan() async {
    try {
      if (await FlutterBluePlus.isScanning.first) {
  await FlutterBluePlus.stopScan();
}
    } catch (_) {}

    _isScanning = false;
  }

  // Connect to selected ESP32.
  Future<bool> connect(BluetoothDevice device) async {
    try {
      await stopScan();

      _statusController.add(
        'Connecting to CyberPulse...',
      );

      _device = device;

    await device.connect(
  license: License.nonprofit, // or License.free depending on your exact 2.3.x build
  timeout: const Duration(seconds: 15),
  autoConnect: false,
);
      _connectionSubscription?.cancel();

      _connectionSubscription =
          device.connectionState.listen((state) {
        _isConnected =
            state == BluetoothConnectionState.connected;

        if (state == BluetoothConnectionState.disconnected) {
          _credentialsCharacteristic = null;
          _statusCharacteristic = null;

          _statusController.add(
            'CyberPulse disconnected.',
          );
        }
      });

      final services =
          await device.discoverServices();

      final provisioningService = services.firstWhere(
        (service) => service.uuid == serviceUuid,
        orElse: () => throw Exception(
          'CyberPulse provisioning service not found.',
        ),
      );

      _credentialsCharacteristic =
          provisioningService.characteristics.firstWhere(
        (characteristic) =>
            characteristic.uuid == credentialsUuid,
        orElse: () => throw Exception(
          'Wi-Fi credentials characteristic not found.',
        ),
      );

      _statusCharacteristic =
          provisioningService.characteristics.firstWhere(
        (characteristic) =>
            characteristic.uuid == statusUuid,
        orElse: () => throw Exception(
          'Connection status characteristic not found.',
        ),
      );

      await _listenForStatus();

      _isConnected = true;

      _statusController.add(
        'Connected to CyberPulse.',
      );

      return true;
    } catch (e) {
      _isConnected = false;

      _statusController.add(
        'Connection failed: $e',
      );

      return false;
    }
  }

  // Listen for ESP32 Wi-Fi status updates.
  Future<void> _listenForStatus() async {
    final characteristic = _statusCharacteristic;

    if (characteristic == null) {
      throw Exception(
        'Status characteristic unavailable.',
      );
    }

    await _statusSubscription?.cancel();

    await characteristic.setNotifyValue(true);

    _statusSubscription =
        characteristic.onValueReceived.listen(
      (value) {
        if (value.isEmpty) return;

        final message = utf8.decode(
          value,
          allowMalformed: true,
        );

        _statusController.add(message);
      },
    );

    // Read current status if supported.
    if (characteristic.properties.read) {
      try {
        final value = await characteristic.read();

        if (value.isNotEmpty) {
          _statusController.add(
            utf8.decode(
              value,
              allowMalformed: true,
            ),
          );
        }
      } catch (_) {}
    }
  }

  // Send Wi-Fi credentials to ESP32.
  Future<bool> sendWiFiCredentials({
    required String ssid,
    required String password,
  }) async {
    if (!_isConnected ||
        _credentialsCharacteristic == null) {
      _statusController.add(
        'Connect to CyberPulse first.',
      );
      return false;
    }

    if (ssid.trim().isEmpty) {
      _statusController.add(
        'Wi-Fi name cannot be empty.',
      );
      return false;
    }

    try {
      final credentials = {
        'ssid': ssid.trim(),
        'password': password,
      };

      final message = utf8.encode(
        jsonEncode(credentials),
      );

      await _credentialsCharacteristic!.write(
        message,
        withoutResponse: false,
      );

      _statusController.add(
        'Wi-Fi credentials sent to CyberPulse.',
      );

      return true;
    } catch (e) {
      _statusController.add(
        'Failed to send credentials: $e',
      );

      return false;
    }
  }

  // Disconnect from ESP32.
  Future<void> disconnect() async {
    try {
      await _statusSubscription?.cancel();
      await _connectionSubscription?.cancel();

      if (_device != null) {
        await _device!.disconnect();
      }
    } catch (e) {
      _statusController.add(
        'Disconnect error: $e',
      );
    } finally {
      _device = null;
      _credentialsCharacteristic = null;
      _statusCharacteristic = null;
      _isConnected = false;

      _statusController.add(
        'Disconnected from CyberPulse.',
      );
    }
  }

  // Release resources.
  Future<void> dispose() async {
    await stopScan();

    await _scanSubscription?.cancel();
    await _statusSubscription?.cancel();
    await _connectionSubscription?.cancel();

    await _scanResultsController.close();
    await _statusController.close();
  }
}
