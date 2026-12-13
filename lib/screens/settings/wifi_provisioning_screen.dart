import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../services/ble_provisioning_service.dart';

class WifiProvisioningScreen extends StatefulWidget {
  const WifiProvisioningScreen({super.key});

  @override
  State<WifiProvisioningScreen> createState() =>
      _WifiProvisioningScreenState();
}

class _WifiProvisioningScreenState
    extends State<WifiProvisioningScreen> {
  static const String _targetDeviceId = 'esp32_CP_DEVICE';
  static const String _targetDeviceName = 'CyberPulse ESP32';

  final BleProvisioningService _bleService =
      BleProvisioningService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  final TextEditingController _ssidController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final Map<String, ScanResult> _devices = {};

  StreamSubscription<List<ScanResult>>? _scanSubscription;
  StreamSubscription<String>? _statusSubscription;
  StreamSubscription<DatabaseEvent>? _pairingSubscription;

  bool _isPaired = false;
  bool _scanning = false;
  bool _connecting = false;
  bool _sending = false;
  bool _connected = false;
  bool _hidePassword = true;

  String _status = 'Connect to your CyberPulse device.';
  String? _connectedDeviceName;

  // ============================================================
  // THEME
  // ============================================================

  ThemeData get _theme => Theme.of(context);

  ColorScheme get _colors => _theme.colorScheme;

  bool get _isDark =>
      _theme.brightness == Brightness.dark;

  Color get _accent => _colors.primary;

  Color get _cardColor => _isDark
      ? const Color(0xFF101827)
      : _colors.surface;

  Color get _borderColor =>
      _colors.onSurface.withValues(
        alpha: _isDark ? 0.09 : 0.12,
      );

  Color get _muted =>
      _colors.onSurface.withValues(alpha: 0.60);

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _listenToPairing();
    _listenToBleEvents();
  }

  bool _parseIsPaired(dynamic raw) {
    if (raw == null) return false;

    if (raw is String) {
      final trimmed = raw.trim();
      return trimmed == _targetDeviceId ||
          trimmed == _targetDeviceName;
    }

    if (raw is Map) {
      final map = Map<dynamic, dynamic>.from(raw);
      final hasDeviceIdKey = map.containsKey('deviceId');
      final id = map['deviceId']?.toString().trim() ?? '';

      if (hasDeviceIdKey) {
        return id == _targetDeviceId || id == _targetDeviceName;
      }

      return map.isNotEmpty;
    }

    return false;
  }

  void _listenToPairing() {
    final user = _auth.currentUser;
    if (user == null) {
      if (mounted) {
        setState(() {
          _isPaired = false;
          _status =
              'Device is unpaired. Pair CyberPulse before configuring Wi-Fi.';
        });
      }
      return;
    }

    _pairingSubscription?.cancel();
    _pairingSubscription = _database
        .ref('users/${user.uid}/device')
        .onValue
        .listen(
      (event) {
        if (!mounted) return;

        final nextPaired = _parseIsPaired(event.snapshot.value);
        if (nextPaired != _isPaired) {
          setState(() {
            _isPaired = nextPaired;
            if (!_isPaired) {
              _sending = false;
              _status =
                  'Device is unpaired. Pair CyberPulse before configuring Wi-Fi.';
            } else if (!_connected && !_scanning && !_connecting) {
              _status = 'Connect to your CyberPulse device.';
            }
          });
        }
      },
      onError: (error) {
        debugPrint('Wi-Fi Provisioning pairing listener error: $error');
        if (!mounted) return;
        setState(() {
          _isPaired = false;
          _sending = false;
          _status =
              'Device is unpaired. Pair CyberPulse before configuring Wi-Fi.';
        });
      },
    );
  }

  void _listenToBleEvents() {
    _scanSubscription =
        _bleService.scanResults.listen((results) {
      if (!mounted) return;

      setState(() {
        for (final result in results) {
          _devices[result.device.remoteId.str] = result;
        }
      });
    });

    _statusSubscription =
        _bleService.statusStream.listen((message) {
      if (!mounted) return;

      setState(() {
        _status = message;

        if (message.toLowerCase().contains('connected')) {
          _connected = true;
        }

        if (message.toLowerCase().contains('disconnected')) {
          _connected = false;
          _connectedDeviceName = null;
        }
      });
    });
  }

  // ============================================================
  // SCAN FOR ESP32
  // ============================================================

  Future<void> _scanDevices() async {
    if (!_isPaired) {
      _showMessage(
        'Device is unpaired. Pair CyberPulse before provisioning Wi-Fi.',
      );
      return;
    }

    if (_scanning || _connecting) return;

    setState(() {
      _scanning = true;
      _devices.clear();
      _status = 'Searching for CyberPulse...';
    });

    try {
      await _bleService.startScan(
        timeout: const Duration(seconds: 10),
      );

      if (!mounted) return;

      setState(() {
        _scanning = _bleService.isScanning;

        if (_devices.isEmpty) {
          _status = 'No CyberPulse device found.';
        } else {
          _status =
              '${_devices.length} device(s) found.';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'Scanning failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _scanning = false;
        });
      }
    }
  }

  // ============================================================
  // CONNECT TO ESP32
  // ============================================================

  Future<void> _connectToDevice(
    BluetoothDevice device,
  ) async {
    if (!_isPaired) {
      _showMessage(
        'Device is unpaired. Pair CyberPulse before connecting.',
      );
      return;
    }

    if (_connecting) return;

    setState(() {
      _connecting = true;
      _status = 'Connecting to CyberPulse...';
    });

    try {
      final success =
          await _bleService.connect(device);

      if (!mounted) return;

      setState(() {
        _connected = success;

        if (success) {
          _connectedDeviceName =
              device.platformName.isNotEmpty
                  ? device.platformName
                  : _targetDeviceName;

          _status = 'Connected to CyberPulse.';
        } else {
          _status = 'Connection failed.';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _connected = false;
        _status = 'Connection error: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _connecting = false;
        });
      }
    }
  }

  // ============================================================
  // DISCONNECT
  // ============================================================

  Future<void> _disconnectDevice() async {
    await _bleService.disconnect();

    if (!mounted) return;

    setState(() {
      _connected = false;
      _connectedDeviceName = null;
      _status = 'Disconnected from CyberPulse.';
    });
  }

  // ============================================================
  // SEND WIFI CREDENTIALS
  // ============================================================

  Future<void> _sendCredentials() async {
    final ssid = _ssidController.text.trim();
    final password = _passwordController.text;

    if (!_isPaired) {
      _showMessage(
        'Device is unpaired. Pair CyberPulse before sending Wi-Fi credentials.',
      );
      return;
    }

    if (!_connected) {
      _showMessage('Connect to CyberPulse first.');
      return;
    }

    if (ssid.isEmpty) {
      _showMessage('Please enter a Wi-Fi network name.');
      return;
    }

    setState(() {
      _sending = true;
      _status = 'Sending Wi-Fi credentials...';
    });

    try {
      final success =
          await _bleService.sendWiFiCredentials(
        ssid: ssid,
        password: password,
      );

      if (!mounted) return;

      if (success) {
        setState(() {
          _status =
              'Credentials sent. Waiting for ESP32...';
        });

        _showMessage(
          'Wi-Fi credentials sent to CyberPulse.',
        );
      } else {
        _showMessage(
          'Unable to send Wi-Fi credentials.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = 'Sending failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ============================================================
  // DEVICE NAME
  // ============================================================

  String _getDeviceName(ScanResult result) {
    final platformName =
        result.device.platformName.trim();

    if (platformName.isNotEmpty) {
      return platformName;
    }

    final advertisedName =
        result.advertisementData.advName.trim();

    return advertisedName.isNotEmpty
        ? advertisedName
        : _targetDeviceName;
  }

  // ============================================================
  // BUILD SECTION
  // ============================================================

  Widget _sectionTitle(
    String title,
    IconData icon,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          color: _accent,
          size: 20,
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildConnectionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  !_isPaired
                      ? Icons.link_off_rounded
                      : Icons.bluetooth_rounded,
                  color: _accent,
                  size: 27,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isPaired ? _targetDeviceName : 'No Device Paired',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      !_isPaired
                          ? 'Pair CyberPulse to configure Wi-Fi'
                          : _connected
                              ? _connectedDeviceName ??
                                  'Connected'
                              : 'Bluetooth provisioning',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: (!_isPaired
                          ? Colors.orange
                          : _connected
                              ? Colors.green
                              : Colors.orange)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  !_isPaired
                      ? 'Unpaired'
                      : _connected
                          ? 'BLE Connected'
                          : 'BLE Idle',
                  style: TextStyle(
                    color: !_isPaired
                        ? Colors.orange
                        : _connected
                            ? Colors.green
                            : Colors.orange,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            _status,
            style: TextStyle(
              color: _muted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          if (_connected)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _disconnectDevice,
                icon: const Icon(Icons.bluetooth_disabled),
                label: const Text('Disconnect'),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (!_isPaired || _scanning || _connecting)
                    ? null
                    : _scanDevices,
                icon: _scanning
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(
                        !_isPaired
                            ? Icons.lock_outline_rounded
                            : Icons.bluetooth_searching,
                      ),
                label: Text(
                  !_isPaired
                      ? 'Device Unpaired'
                      : _scanning
                          ? 'Scanning...'
                          : 'Scan for CyberPulse',
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // DISCOVERED DEVICES
  // ============================================================

  Widget _buildDeviceList() {
    if (_devices.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Available Devices',
          Icons.devices_rounded,
        ),
        const SizedBox(height: 12),
        ..._devices.values.map((result) {
          final device = result.device;
          final name = _getDeviceName(result);

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _borderColor),
            ),
            child: ListTile(
              leading: Icon(
                Icons.memory_rounded,
                color: _accent,
                size: 28,
              ),
              title: Text(
                name,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Signal strength: ${result.rssi} dBm',
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                ),
              ),
              trailing: _connecting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: _accent,
                    ),
              onTap: (!_isPaired || _connected || _connecting)
                  ? null
                  : () => _connectToDevice(device),
            ),
          );
        }),
      ],
    );
  }

  // ============================================================
  // WIFI FORM
  // ============================================================

  Widget _buildWifiForm() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Wi-Fi Credentials',
            Icons.wifi_rounded,
          ),
          const SizedBox(height: 8),
          Text(
            'Enter the network details that your ESP32 should use.',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),

          // SSID
          TextField(
            controller: _ssidController,
            enabled: _isPaired && _connected && !_sending,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Wi-Fi Network Name',
              hintText: 'Enter SSID',
              prefixIcon: const Icon(Icons.wifi),
              filled: true,
              fillColor: _theme.scaffoldBackgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),

          const SizedBox(height: 15),

          // PASSWORD
          TextField(
            controller: _passwordController,
            enabled: _isPaired && _connected && !_sending,
            obscureText: _hidePassword,
            decoration: InputDecoration(
              labelText: 'Wi-Fi Password',
              hintText: 'Enter password',
              prefixIcon: const Icon(Icons.lock_outline),
              filled: true,
              fillColor: _theme.scaffoldBackgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    _hidePassword = !_hidePassword;
                  });
                },
                icon: Icon(
                  _hidePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed:
                  (!_isPaired || !_connected || _sending)
                      ? null
                      : _sendCredentials,
              icon: _sending
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Icon(
                      !_isPaired
                          ? Icons.lock_outline_rounded
                          : Icons.send_rounded,
                    ),
              label: Text(
                !_isPaired
                    ? 'Device Unpaired'
                    : _sending
                        ? 'Sending...'
                        : 'Configure ESP32 Wi-Fi',
              ),
            ),
          ),

          const SizedBox(height: 10),

          Text(
            'Leave the password empty for an open Wi-Fi network.',
            style: TextStyle(
              color: _muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Wi-Fi Configuration',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
        backgroundColor: _theme.scaffoldBackgroundColor,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // HEADER
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _accent.withValues(alpha: 0.20),
                    _accent.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.router_rounded,
                    color: _accent,
                    size: 35,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Configure Device Network',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Connect to your CyberPulse ESP32 using Bluetooth and configure its Wi-Fi connection.',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // BLUETOOTH
            _sectionTitle(
              'Bluetooth Connection',
              Icons.bluetooth_rounded,
            ),
            const SizedBox(height: 12),

            _buildConnectionCard(),

            const SizedBox(height: 22),

            // DEVICES
            _buildDeviceList(),

            if (_devices.isNotEmpty)
              const SizedBox(height: 12),

            // WIFI FORM
            _buildWifiForm(),

            const SizedBox(height: 20),

            // SECURITY NOTE
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.orange.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: Colors.orange,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'BLE provisioning is under development. Use test network credentials until secure provisioning and authentication are implemented in the ESP32 firmware.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _scanSubscription?.cancel();
    _statusSubscription?.cancel();
    _pairingSubscription?.cancel();

    _ssidController.dispose();
    _passwordController.dispose();

    _bleService.dispose();

    super.dispose();
  }
}