import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../../services/device_pairing_guard.dart';
import '../../services/device_user_service.dart';

class IrControlScreen extends StatefulWidget {
  final bool isStudentResearcher;

  const IrControlScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  State<IrControlScreen> createState() => _IrControlScreenState();
}

class _IrControlScreenState extends State<IrControlScreen> {
  // ============================================================
  // CONSTANTS
  // ============================================================

  static const String deviceId = 'esp32_CP_DEVICE';

  // ============================================================
  // FIREBASE
  // ============================================================

  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  DatabaseReference get _deviceRef =>
      _database.ref().child('devices').child(deviceId);

  DatabaseReference? get _irAppliancesRef {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _database.ref('users/$uid/ir/appliances');
  }

  DatabaseReference? get _irCommandRef {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    return _database.ref('users/$uid/ir/$deviceId/command');
  }

  DatabaseReference? get _irResultRef {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    return _database.ref('users/$uid/ir/$deviceId/result');
  }

  DatabaseReference? get _pairedDeviceRef {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    return _database.ref('users/$uid/device');
  }

  Stream<DatabaseEvent>? _deviceStatusStream;
  StreamSubscription<DatabaseEvent>? _pairingSubscription;

  // ============================================================
  // STATE
  // ============================================================

  IrAppliance? _selectedAppliance;
  IrButton? _selectedButton;

  bool _isDevicePaired = false;
  bool _isCheckingPairing = true;

  bool _isSending = false;

  String _statusText = 'Ready';
  bool _statusSuccess = false;

  StreamSubscription<DatabaseEvent>? _resultSubscription;

  Timer? _commandTimeout;

  String? _activeRequestId;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _deviceStatusStream = _deviceRef.onValue;

    _listenForPairing();
    _startResultListener();
  }

  // ============================================================
  // PAIRING LISTENER
  // ============================================================

  void _listenForPairing() {
    final ref = _pairedDeviceRef;
    if (ref == null) {
      _isCheckingPairing = false;
      _isDevicePaired = false;
      _statusText = 'Device not paired';
      return;
    }

    _pairingSubscription = ref.onValue.listen((event) {
      if (!mounted) return;
      final raw = event.snapshot.value;
      String? pairedId;

      if (raw is Map) {
        pairedId = raw['deviceId']?.toString().trim();
      } else if (raw is String) {
        pairedId = raw.trim();
      }

      final paired = pairedId != null && pairedId.isNotEmpty;
      setState(() {
        _isCheckingPairing = false;
        _isDevicePaired = paired;
        if (!paired && !_isSending) {
          _statusText = 'Device not paired. Pair CyberPulse to replay IR buttons.';
          _statusSuccess = false;
        } else if (paired && _statusText.startsWith('Device not paired')) {
          _statusText = 'Ready';
        }
      });
    }, onError: (_) {
      if (!mounted) return;
      setState(() {
        _isCheckingPairing = false;
        _isDevicePaired = false;
      });
    });
  }


List<Widget> _importantButtonInfoRows(
    IrButton button,
    Color text,
    Color muted,
  ) {
    return [
      _infoRow(
        'Protocol',
        button.protocol.isEmpty ? 'IR' : button.protocol,
        text,
        muted,
      ),
      if (widget.isStudentResearcher) ...[
        if (button.captureType.isNotEmpty)
          _infoRow(
            'Capture Type',
            button.captureType,
            text,
            muted,
          ),
        if (button.bits.isNotEmpty)
          _infoRow(
            'Bits',
            button.bits,
            text,
            muted,
          ),
        if (button.value.isNotEmpty)
          _infoRow(
            'Value',
            button.value,
            text,
            muted,
          ),
      ],
    ];
  }
  // ============================================================
  // RESULT LISTENER
  // ============================================================

  void _startResultListener() {
    final resultRef = _irResultRef;

    if (resultRef == null) return;

    _resultSubscription = resultRef.onValue.listen((event) {
      final value = event.snapshot.value;

      if (value == null || value is! Map) {
        return;
      }

      final data = Map<dynamic, dynamic>.from(value);

      final requestId = data['requestId']?.toString();

      if (requestId == null ||
          requestId.isEmpty ||
          requestId != _activeRequestId) {
        return;
      }

      _commandTimeout?.cancel();

      final success = data['success'] == true;

      final message = data['message']?.toString();

      final status = data['status']?.toString();

      if (!mounted) {
        return;
      }

      setState(() {
        _isSending = false;

        _statusSuccess = success;

        if (success) {
          _statusText = message?.isNotEmpty == true
              ? message!
              : 'IR command replayed successfully.';
        } else {
          _statusText = message?.isNotEmpty == true
              ? message!
              : status?.isNotEmpty == true
                  ? status!
                  : 'CyberPulse could not replay the IR command.';
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'IR command replayed successfully.'
                : 'IR replay failed.',
          ),
        ),
      );

      _activeRequestId = null;
    });
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _commandTimeout?.cancel();
    _resultSubscription?.cancel();
    _pairingSubscription?.cancel();

    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final isDark = theme.brightness == Brightness.dark;
    final background = theme.scaffoldBackgroundColor;
    final card = colors.surface;
    final text = colors.onSurface;
    final muted = colors.onSurface.withValues(alpha: 0.62);
    final accent = colors.primary;

    final border = colors.onSurface.withValues(
      alpha: isDark ? 0.055 : 0.10,
    );

    final field = isDark
        ? const Color(0xFF151E31)
        : const Color(0xFFF0F4F5);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        title: Text(
          'IR Control',
          style: TextStyle(
            color: text,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      // ONE DEVICE STATUS LISTENER FOR THE WHOLE SCREEN
      body: StreamBuilder<DatabaseEvent>(
        stream: _deviceStatusStream,
        builder: (context, deviceSnapshot) {
          final deviceStatus = _getDeviceStatus(deviceSnapshot);

          // Appliance listener remains separate because it
          // listens to a different Firebase path.
          return StreamBuilder<DatabaseEvent>(
            stream: _irAppliancesRef?.onValue ??
                const Stream<DatabaseEvent>.empty(),
            builder: (context, snapshot) {
              final appliances = _parseAppliances(snapshot);

              _synchronizeSelection(appliances);

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'INFRARED CONTROL',
                      style: TextStyle(
                        color: accent,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),

                    const SizedBox(height: 7),

                    Text(
                      'IR Control',
                      style: TextStyle(
                        color: text,
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 7),

                    Text(
                      'Replay saved IR buttons for authorized devices.',
                      style: TextStyle(
                        color: muted,
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 23),

                    // DEVICE STATUS — NO NESTED LISTENER
                    _deviceStatusCard(
                      isOnline: deviceStatus.isOnline,
                      isLoading: deviceStatus.isLoading,
                      card: card,
                      text: text,
                      muted: muted,
                      accent: accent,
                      border: border,
                    ),

                    const SizedBox(height: 22),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'SAVED IR DEVICES',
                            style: TextStyle(
                              color: muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        Text(
                          '${appliances.length} device'
                          '${appliances.length == 1 ? '' : 's'}',
                          style: TextStyle(
                            color: muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 11),

                    if (appliances.isEmpty)
                      _emptyState(
                        card: card,
                        text: text,
                        muted: muted,
                      ),

                    if (appliances.isNotEmpty)
                      ...appliances.map(
                        (appliance) => _applianceTile(
                          appliance,
                          isDeviceOnline: deviceStatus.isOnline,
                          isDeviceLoading: deviceStatus.isLoading,
                          card: card,
                          field: field,
                          text: text,
                          muted: muted,
                          accent: accent,
                          border: border,
                        ),
                      ),

                    const SizedBox(height: 20),

                    _commandStatus(
                      card: card,
                      text: text,
                      muted: muted,
                      border: border,
                    ),

                    const SizedBox(height: 16),

                    _safetyNotice(
                      field: field,
                      muted: muted,
                      accent: accent,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ============================================================
  // PARSE APPLIANCES
  // ============================================================

  List<IrAppliance> _parseAppliances(
    AsyncSnapshot<DatabaseEvent> snapshot,
  ) {
    if (snapshot.hasError) {
      return [];
    }

    final value = snapshot.data?.snapshot.value;

    if (value == null || value is! Map) {
      return [];
    }

    final data = Map<dynamic, dynamic>.from(value);

    final appliancesMap = Map<dynamic, dynamic>.from(data);

    final result = <IrAppliance>[];

    appliancesMap.forEach(
      (applianceKey, applianceValue) {
        if (applianceValue is! Map) {
          return;
        }

        final applianceData = Map<dynamic, dynamic>.from(
          applianceValue,
        );

        // IMPORTANT:
        // Firebase child key is the real appliance ID.
        final applianceId = applianceKey.toString();

        final applianceName = applianceData['name']?.toString() ??
            applianceData['deviceName']?.toString() ??
            applianceId;

        final applianceType =
            applianceData['type']?.toString() ?? 'Device';

        final buttonsValue = applianceData['buttons'];

        final buttons = <IrButton>[];

        if (buttonsValue is Map) {
          final buttonMap = Map<dynamic, dynamic>.from(
            buttonsValue,
          );

          buttonMap.forEach(
            (buttonKey, buttonValue) {
              if (buttonValue is! Map) {
                return;
              }

              final buttonData = Map<dynamic, dynamic>.from(
                buttonValue,
              );

              buttons.add(
                IrButton.fromMap(
                  buttonKey.toString(),
                  buttonData,
                ),
              );
            },
          );
        }

        result.add(
          IrAppliance(
            id: applianceId,
            name: applianceName,
            type: applianceType,
            buttons: buttons,
          ),
        );
      },
    );

    return result;
  }

  // ============================================================
  // SYNCHRONIZE SELECTION
  // ============================================================

  void _synchronizeSelection(
    List<IrAppliance> appliances,
  ) {
    if (_selectedAppliance == null) {
      return;
    }

    final matches = appliances.where(
      (item) => item.id == _selectedAppliance!.id,
    );

    if (matches.isEmpty) {
      _selectedAppliance = null;
      _selectedButton = null;
      return;
    }

    final updated = matches.first;

    _selectedAppliance = updated;

    if (_selectedButton != null) {
      final buttonMatches = updated.buttons.where(
        (item) => item.id == _selectedButton!.id,
      );

      if (buttonMatches.isNotEmpty) {
        _selectedButton = buttonMatches.first;
      } else {
        _selectedButton = null;
      }
    }
  }

  // ============================================================
  // DEVICE STATUS
  // ============================================================

  _DeviceStatus _getDeviceStatus(
    AsyncSnapshot<DatabaseEvent> snapshot,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const _DeviceStatus(
        isOnline: false,
        isLoading: true,
      );
    }

    if (snapshot.hasError) {
      return const _DeviceStatus(
        isOnline: false,
        isLoading: false,
      );
    }

    final value = snapshot.data?.snapshot.value;

    if (value == null || value is! Map) {
      return const _DeviceStatus(
        isOnline: false,
        isLoading: false,
      );
    }

    final data = Map<dynamic, dynamic>.from(value);

    final lastSeen = _toInt(
      data['lastSeen'],
    );

    if (lastSeen <= 0) {
      return const _DeviceStatus(
        isOnline: false,
        isLoading: false,
      );
    }

    final lastSeenMs =
        lastSeen < 1000000000000 ? lastSeen * 1000 : lastSeen;

    final now = DateTime.now().millisecondsSinceEpoch;

    final difference = now - lastSeenMs;

    final online = difference >= 0 && difference <= 30000;

    return _DeviceStatus(
      isOnline: online,
      isLoading: false,
    );
  }

  // ============================================================
  // INTEGER CONVERSION
  // ============================================================

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is double) {
      return value.toInt();
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  // ============================================================
  // DEVICE STATUS CARD
  // ============================================================

  Widget _deviceStatusCard({
    required bool isOnline,
    required bool isLoading,
    required Color card,
    required Color text,
    required Color muted,
    required Color accent,
    required Color border,
  }) {
    final statusColor = (!_isDevicePaired && !_isCheckingPairing)
        ? Colors.red
        : isLoading
            ? Colors.orange
            : isOnline
                ? Colors.green
                : Colors.red;

    final statusText = (_isCheckingPairing || isLoading)
        ? 'Checking...'
        : !_isDevicePaired
            ? 'Unpaired'
            : isOnline
                ? 'Online'
                : 'Offline';

    final subtitle = (!_isDevicePaired && !_isCheckingPairing)
        ? 'Device not paired — pair to enable IR replay'
        : 'IR controller';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: accent.withValues(
                alpha: 0.09,
              ),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.settings_remote_rounded,
              color: accent,
              size: 24,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CyberPulse ESP32',
                  style: TextStyle(
                    color: text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  subtitle,
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: statusColor.withValues(
                alpha: 0.10,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),

                const SizedBox(width: 5),

                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // APPLIANCE TILE
  // ============================================================

  Widget _applianceTile(
    IrAppliance appliance, {
    required bool isDeviceOnline,
    required bool isDeviceLoading,
    required Color card,
    required Color field,
    required Color text,
    required Color muted,
    required Color accent,
    required Color border,
  }) {
    final selected = _selectedAppliance?.id == appliance.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: selected ? accent.withValues(alpha: 0.06) : card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? accent.withValues(alpha: 0.35) : border,
          width: selected ? 1.3 : 1,
        ),
      ),
      child: Column(
        children: [
          // ==========================================
          // APPLIANCE HEADER
          // ==========================================

          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                setState(() {
                  if (selected) {
                    _selectedAppliance = null;
                    _selectedButton = null;
                    _statusText = 'Ready';
                  } else {
                    _selectedAppliance = appliance;
                    _selectedButton = null;
                    _statusText = '${appliance.name} selected.';
                  }

                  _statusSuccess = false;
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Row(
                  children: [
                    Container(
                      width: 43,
                      height: 43,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.tv_rounded,
                        color: accent,
                        size: 21,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appliance.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: text,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            '${appliance.type} • '
                            '${appliance.buttons.length} button'
                            '${appliance.buttons.length == 1 ? '' : 's'}',
                            style: TextStyle(
                              color: muted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Icon(
                      selected
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: selected ? accent : muted,
                      size: 23,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ==========================================
          // EXPANDED APPLIANCE CONTENT
          // ==========================================

          if (selected) ...[
            Divider(
              height: 1,
              color: border,
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(
                14,
                13,
                14,
                5,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SAVED BUTTONS',
                    style: TextStyle(
                      color: muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (appliance.buttons.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: field,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'No saved IR buttons are available for this device.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 10,
                        ),
                      ),
                    ),

                  // ==================================
                  // DEVICE STATUS + BUTTONS
                  // ==================================

                  if (appliance.buttons.isNotEmpty)
                    Column(
                      children: [
                        if (!_isCheckingPairing && !_isDevicePaired)
                          _unpairedWarning(text),

                        if (_isCheckingPairing || isDeviceLoading)
                          _checkingDevice(text, muted),

                        if (!_isCheckingPairing &&
                            _isDevicePaired &&
                            !isDeviceLoading &&
                            !isDeviceOnline)
                          _offlineWarning(text),

                        const SizedBox(height: 8),

                        ...appliance.buttons.map(
                          (button) => _irButtonTile(
                            context,
                            appliance,
                            button,
                            isDeviceOnline: isDeviceOnline,
                            isDeviceLoading: isDeviceLoading,
                            field: field,
                            text: text,
                            muted: muted,
                            accent: accent,
                            border: border,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // SELECTED APPLIANCE SECTION
  // ============================================================

  Widget _selectedApplianceSection(
    BuildContext context, {
    required Color card,
    required Color field,
    required Color text,
    required Color muted,
    required Color accent,
    required Color border,
  }) {
    final appliance = _selectedAppliance!;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: accent.withValues(
            alpha: 0.20,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ------------------------------------------------------
          // HEADER
          // ------------------------------------------------------

          Row(
            children: [
              Icon(
                Icons.settings_remote_rounded,
                color: accent,
                size: 19,
              ),

              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  appliance.name,
                  style: TextStyle(
                    color: text,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              IconButton(
                onPressed: () {
                  setState(() {
                    _selectedAppliance = null;

                    _selectedButton = null;

                    _statusText = 'Ready';

                    _statusSuccess = false;
                  });
                },
                icon: Icon(
                  Icons.close_rounded,
                  color: muted,
                  size: 19,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            'Select a saved button to replay its IR signal.',
            style: TextStyle(
              color: muted,
              fontSize: 10,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 14),

          // ------------------------------------------------------
          // NO BUTTONS
          // ------------------------------------------------------

          if (appliance.buttons.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: field,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'No saved IR buttons are available for this device.',
                style: TextStyle(
                  color: muted,
                  fontSize: 10,
                ),
              ),
            ),

          // ------------------------------------------------------
          // BUTTONS
          // ------------------------------------------------------

          if (appliance.buttons.isNotEmpty)
            StreamBuilder<DatabaseEvent>(
              stream: _deviceStatusStream,
              builder: (
                context,
                deviceSnapshot,
              ) {
                final deviceStatus = _getDeviceStatus(deviceSnapshot);

                return Column(
                  children: [
                    if (!_isCheckingPairing && !_isDevicePaired)
                      _unpairedWarning(text),

                    if (_isCheckingPairing || deviceStatus.isLoading)
                      _checkingDevice(text, muted),

                    if (!_isCheckingPairing &&
                        _isDevicePaired &&
                        !deviceStatus.isLoading &&
                        !deviceStatus.isOnline)
                      _offlineWarning(text),

                    const SizedBox(height: 8),

                    ...appliance.buttons.map(
                      (button) => _irButtonTile(
                        context,
                        appliance,
                        button,
                        isDeviceOnline: deviceStatus.isOnline,
                        isDeviceLoading: deviceStatus.isLoading,
                        field: field,
                        text: text,
                        muted: muted,
                        accent: accent,
                        border: border,
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  // ============================================================
  // IR BUTTON TILE
  // ============================================================

  Widget _irButtonTile(
    BuildContext context,
    IrAppliance appliance,
    IrButton button, {
    required bool isDeviceOnline,
    required bool isDeviceLoading,
    required Color field,
    required Color text,
    required Color muted,
    required Color accent,
    required Color border,
  }) {
    final selected = _selectedButton?.id == button.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: field,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? accent.withValues(alpha: 0.35) : border,
        ),
      ),
      child: Column(
        children: [
          // BUTTON ROW
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 9,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.smart_button_rounded,
                  color: accent,
                  size: 21,
                ),
                const SizedBox(width: 10),

                Expanded(
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedButton = selected ? null : button;

                        _statusText =
                            selected ? 'Ready' : '${button.name} selected.';

                        _statusSuccess = false;
                      });
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          button.name,
                          style: TextStyle(
                            color: text,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          button.protocol.isEmpty ? 'IR signal' : button.protocol,
                          style: TextStyle(
                            color: muted,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    setState(() {
                      _selectedButton = selected ? null : button;

                      _statusText =
                          selected ? 'Ready' : '${button.name} selected.';

                      _statusSuccess = false;
                    });
                  },
                  icon: Icon(
                    selected
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: muted,
                  ),
                ),

                SizedBox(
                  height: 35,
                  child: FilledButton.icon(
                    onPressed: (_isSending ||
                            _isCheckingPairing ||
                            !_isDevicePaired ||
                            isDeviceLoading ||
                            !isDeviceOnline)
                        ? null
                        : () => _replaySelectedButton(
                              context,
                              applianceOverride: appliance,
                              buttonOverride: button,
                            ),
                    icon: Icon(
                      (_isCheckingPairing || isDeviceLoading)
                          ? Icons.hourglass_empty_rounded
                          : Icons.play_arrow_rounded,
                      size: 17,
                    ),
                    label: Text(
                      (_isCheckingPairing || isDeviceLoading)
                          ? 'Checking'
                          : !_isDevicePaired
                              ? 'Unpaired'
                              : !isDeviceOnline
                                  ? 'Offline'
                                  : _isSending
                                      ? 'Sending'
                                      : 'Replay',
                      style: const TextStyle(fontSize: 10),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor:
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.black
                              : Colors.white,
                      disabledBackgroundColor:
                          Colors.grey.withValues(alpha: 0.18),
                      disabledForegroundColor: muted,
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // EXPANDED BUTTON INFORMATION
          if (selected) ...[
            Divider(
              height: 1,
              color: border,
            ),

            Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                children: [
                 ..._importantButtonInfoRows(button, text, muted),
                  
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // SELECTED BUTTON SECTION
  // ============================================================

  Widget _selectedButtonSection(
    BuildContext context, {
    required Color field,
    required Color text,
    required Color muted,
    required Color accent,
    required Color border,
  }) {
    final button = _selectedButton!;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: field,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: accent.withValues(
            alpha: 0.20,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.play_circle_outline_rounded,
                color: accent,
                size: 19,
              ),

              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  button.name,
                  style: TextStyle(
                    color: text,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

         ..._importantButtonInfoRows(button, text, muted),

          const SizedBox(height: 13),

          // ------------------------------------------------------
          // DEVICE STATUS
          // ------------------------------------------------------

          StreamBuilder<DatabaseEvent>(
            stream: _deviceStatusStream,
            builder: (
              context,
              deviceSnapshot,
            ) {
              final status = _getDeviceStatus(
                deviceSnapshot,
              );

              return Column(
                children: [
                  if (!_isCheckingPairing && !_isDevicePaired)
                    _unpairedWarning(text),

                  if (_isCheckingPairing || status.isLoading)
                    _checkingDevice(
                      text,
                      muted,
                    ),

                  if (!_isCheckingPairing &&
                      _isDevicePaired &&
                      !status.isLoading &&
                      !status.isOnline)
                    _offlineWarning(
                      text,
                    ),

                  const SizedBox(height: 10),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: (_isSending ||
                              _isCheckingPairing ||
                              !_isDevicePaired ||
                              status.isLoading ||
                              !status.isOnline)
                          ? null
                          : () => _replaySelectedButton(
                                context,
                              ),
                      icon: _isSending
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.play_arrow_rounded,
                            ),
                      label: Text(
                        _isSending
                            ? 'Replaying...'
                            : (_isCheckingPairing || status.isLoading)
                                ? 'Checking Device...'
                                : !_isDevicePaired
                                    ? 'Device Unpaired'
                                    : status.isOnline
                                        ? 'Replay ${button.name}'
                                        : 'Device Offline',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor:
                            Theme.of(context).brightness == Brightness.dark
                                ? Colors.black
                                : Colors.white,
                        disabledBackgroundColor: status.isOnline
                            ? accent.withValues(
                                alpha: 0.45,
                              )
                            : muted.withValues(
                                alpha: 0.16,
                              ),
                        disabledForegroundColor: muted,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // REPLAY IR BUTTON
  // ============================================================
Future<void> _replaySelectedButton(
  BuildContext context, {
  IrAppliance? applianceOverride,
  IrButton? buttonOverride,
}) async {
  final pairedDeviceId = await DevicePairingGuard.ensurePaired(
    context,
    actionLabel: 'replay IR buttons',
  );
  if (pairedDeviceId == null || !mounted) return;

  final button = buttonOverride ?? _selectedButton;
  final appliance = applianceOverride ?? _selectedAppliance;

  if (button == null || appliance == null || _isSending) {
    return;
  }

  final commandRef = _irCommandRef;
  if (commandRef == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('User is not authenticated.')),
    );
    return;
  }

  final messenger = ScaffoldMessenger.of(context);
  final requestId = 'ir_${DateTime.now().millisecondsSinceEpoch}';

  _commandTimeout?.cancel();
  setState(() {
    _isSending = true;
    _activeRequestId = requestId;
    _statusText = 'Sending ${button.name} IR command...';
    _statusSuccess = false;
  });

  _commandTimeout = Timer(
    const Duration(seconds: 12),
    () {
      if (!mounted || _activeRequestId != requestId) {
        return;
      }

      setState(() {
        _isSending = false;
        _statusSuccess = false;
        _statusText = 'CyberPulse did not return an IR replay result.';
        _activeRequestId = null;
      });
    },
  );

  try {
    final uid = _auth.currentUser?.uid;
    await DeviceUserService.setActiveUser();

    await commandRef.set({
      'requested': true,
      'requestId': requestId,
      if (uid != null) 'uid': uid,
      'action': 'replay',
      'applianceId': appliance.id,
      'applianceName': appliance.name,
      'buttonId': button.id,
      'buttonName': button.name,
      'captureId': button.captureId,
      'protocol': button.protocol,
      'protocolId': button.protocolId,
      'bits': button.bits,
      'value': button.value,
      'module': 'IR',
      'source': 'Flutter',
      'timestamp': ServerValue.timestamp,
    });

    if (!mounted || _activeRequestId != requestId) {
      return;
    }

    setState(() {
      _statusText = '${button.name} replay command sent to CyberPulse.';
      _statusSuccess = false;
    });

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '${button.name} replay command sent. Waiting for CyberPulse...',
        ),
      ),
    );
  } catch (_) {
    _commandTimeout?.cancel();
    if (!mounted) {
      return;
    }

    setState(() {
      _isSending = false;
      _statusText = 'Failed to send IR replay command.';
      _statusSuccess = false;
      if (_activeRequestId == requestId) {
        _activeRequestId = null;
      }
    });

    messenger.showSnackBar(
      const SnackBar(
        content: Text('Could not send the IR replay command.'),
      ),
    );
  }
}
  // ============================================================
  // INFO ROW
  // ============================================================

  Widget _infoRow(
    String label,
    String value,
    Color text,
    Color muted,
  ) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 7,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(
                color: muted,
                fontSize: 10,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: TextStyle(
                color: text,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CHECKING DEVICE
  // ============================================================

  Widget _checkingDevice(
    Color text,
    Color muted,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(
          alpha: 0.08,
        ),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 15,
            height: 15,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.orange,
            ),
          ),

          const SizedBox(width: 9),

          Text(
            'Checking CyberPulse device status...',
            style: TextStyle(
              color: text,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // UNPAIRED WARNING
  // ============================================================

  Widget _unpairedWarning(
    Color text,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.red.withValues(
          alpha: 0.07,
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: Colors.red.withValues(
            alpha: 0.15,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.link_off_rounded,
            color: Colors.red,
            size: 18,
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Text(
              'CyberPulse ESP32 is not paired. Pair your device before replaying an IR button.',
              style: TextStyle(
                color: text,
                fontSize: 10,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // OFFLINE WARNING
  // ============================================================

  Widget _offlineWarning(
    Color text,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.red.withValues(
          alpha: 0.07,
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: Colors.red.withValues(
            alpha: 0.15,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            color: Colors.red,
            size: 18,
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Text(
              'CyberPulse ESP32 is offline. Connect the device before replaying an IR button.',
              style: TextStyle(
                color: text,
                fontSize: 10,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // COMMAND STATUS
  // ============================================================

  Widget _commandStatus({
    required Color card,
    required Color text,
    required Color muted,
    required Color border,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: _statusSuccess
              ? Colors.green.withValues(
                  alpha: 0.25,
                )
              : border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _statusSuccess
                ? Icons.check_circle_outline_rounded
                : Icons.info_outline_rounded,
            color: _statusSuccess ? Colors.green : muted,
            size: 20,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Command Status',
                  style: TextStyle(
                    color: text,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  _statusText,
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _emptyState({
    required Color card,
    required Color text,
    required Color muted,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 28,
      ),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Column(
        children: [
          Icon(
            Icons.settings_remote_rounded,
            size: 40,
            color: muted,
          ),

          const SizedBox(height: 12),

          Text(
            'No Saved IR Devices',
            style: TextStyle(
              color: text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            'Capture and save an IR button before using it from Control Center.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: muted,
              fontSize: 10,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SAFETY
  // ============================================================

  Widget _safetyNotice({
    required Color field,
    required Color muted,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: field,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: accent.withValues(
            alpha: 0.08,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            color: muted,
            size: 19,
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Text(
              'Use IR replay only with devices you own or are explicitly authorized to operate.',
              style: TextStyle(
                color: muted,
                fontSize: 10,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================================================================
// IR APPLIANCE MODEL
// ==================================================================

class IrAppliance {
  final String id;
  final String name;
  final String type;
  final List<IrButton> buttons;

  const IrAppliance({
    required this.id,
    required this.name,
    required this.type,
    required this.buttons,
  });
}

// ==================================================================
// IR BUTTON MODEL
// ==================================================================

class IrButton {
  final String id;
  final String name;

  final String captureId;
  final String captureType;

  final String protocol;
  final String protocolId;

  final String bits;
  final String value;

  final String capturedAt;

  const IrButton({
    required this.id,
    required this.name,
    required this.captureId,
    required this.captureType,
    required this.protocol,
    required this.protocolId,
    required this.bits,
    required this.value,
    required this.capturedAt,
  });

  // ============================================================
  // FROM FIREBASE
  // ============================================================

  factory IrButton.fromMap(
    String key,
    Map<dynamic, dynamic> data,
  ) {
    return IrButton(
      id: key,
      name: data['name']?.toString() ??
          data['buttonName']?.toString() ??
          key,
      captureId: data['captureId']?.toString() ??
          data['id']?.toString() ??
          key,
      captureType: data['captureType']?.toString() ?? 'IR',
      protocol: data['protocol']?.toString() ?? '',
      protocolId: data['protocolId']?.toString() ?? '',
      bits: data['bits']?.toString() ?? '',
      value: data['value']?.toString() ?? data['hex']?.toString() ?? '',
      capturedAt: data['capturedAt']?.toString() ?? '',
    );
  }
}

// ==================================================================
// DEVICE STATUS MODEL
// ==================================================================

class _DeviceStatus {
  final bool isOnline;
  final bool isLoading;

  const _DeviceStatus({
    required this.isOnline,
    required this.isLoading,
  });
}