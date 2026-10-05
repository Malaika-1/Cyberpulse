import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class DevicePairingScreen extends StatefulWidget {
  const DevicePairingScreen({super.key});

  @override
  State<DevicePairingScreen> createState() =>
      _DevicePairingScreenState();
}

class _DevicePairingScreenState extends State<DevicePairingScreen> {
  // ============================================================
  // FIREBASE
  // ============================================================

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  // ============================================================
  // DEVICE
  // ============================================================

  static const String defaultDeviceId = 'esp32_CP_DEVICE';

  final TextEditingController _deviceIdController =
      TextEditingController(
    text: defaultDeviceId,
  );

  String? _deviceId;
  Map<dynamic, dynamic>? _deviceData;

  // ============================================================
  // STATE
  // ============================================================

  bool _loading = true;
  bool _saving = false;
  bool _connected = false;

  // ============================================================
  // FIREBASE LISTENER
  // ============================================================

  StreamSubscription<DatabaseEvent>? _deviceSubscription;

  // ============================================================
  // STATUS TIMER
  // ============================================================

  Timer? _statusTimer;

  static const int deviceOnlineTimeoutSeconds = 30;

  // ============================================================
  // THEME
  // ============================================================

  ThemeData get _theme => Theme.of(context);

  ColorScheme get _colors => _theme.colorScheme;

  bool get _isDark =>
      _theme.brightness == Brightness.dark;

  Color get _background =>
      _theme.scaffoldBackgroundColor;

  Color get _card =>
      _colors.surface;

  Color get _field => _isDark
      ? const Color(0xFF151E31)
      : const Color(0xFFF0F4F5);

  Color get _accent =>
      _colors.primary;

  Color get _secondary =>
      _colors.secondary;

  Color get _text =>
      _colors.onSurface;

  Color get _muted =>
      _colors.onSurface.withValues(alpha: 0.62);

  Color get _border =>
      _colors.onSurface.withValues(
        alpha: _isDark ? 0.055 : 0.10,
      );

  Color get _dividerColor =>
      _colors.onSurface.withValues(
        alpha: _isDark ? 0.045 : 0.08,
      );

  Color get _onlineColor => _isDark
      ? const Color(0xFF00FFD1)
      : const Color(0xFF00897B);

  Color get _offlineColor => _isDark
      ? const Color(0xFFFF647C)
      : const Color(0xFFD32F2F);

  Color get _danger => _isDark
      ? const Color(0xFFFF6B6B)
      : const Color(0xFFD32F2F);

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadDevice();

    _statusTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) {
        _updateConnectionFromLastSeen();

        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _deviceSubscription?.cancel();
    _statusTimer?.cancel();
    _deviceIdController.dispose();

    super.dispose();
  }

  // ============================================================
  // LOAD USER DEVICE
  // ============================================================

  Future<void> _loadDevice() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        if (!mounted) return;

        setState(() {
          _loading = false;
        });

        return;
      }

      final userSnapshot =
          await _database.ref('users/${user.uid}').get();

      final data = userSnapshot.value;

      String? savedDeviceId;

      if (data is Map) {
        savedDeviceId = data['deviceId']?.toString();
      }

      if (savedDeviceId != null &&
          savedDeviceId.isNotEmpty) {
        _deviceId = savedDeviceId;

        _deviceIdController.text = savedDeviceId;

        await _loadDeviceData(savedDeviceId);

        _listenToDevice(savedDeviceId);
      }
    } catch (e) {
      debugPrint('Device loading error: $e');
    }

    if (!mounted) return;

    setState(() {
      _loading = false;
    });
  }

  // ============================================================
  // LOAD DEVICE DATA
  // ============================================================

  Future<void> _loadDeviceData(
    String deviceId,
  ) async {
    try {
      final snapshot =
          await _database.ref('devices/$deviceId').get();

      if (!snapshot.exists) {
        if (!mounted) return;

        setState(() {
          _deviceData = null;
          _connected = false;
        });

        return;
      }

      final value = snapshot.value;

      if (value is Map) {
        _deviceData =
            Map<dynamic, dynamic>.from(value);

        _updateConnectionFromLastSeen();
      }
    } catch (e) {
      debugPrint('Device data error: $e');

      if (!mounted) return;

      setState(() {
        _connected = false;
      });
    }
  }

  // ============================================================
  // REAL-TIME DEVICE LISTENER
  // ============================================================

  void _listenToDevice(
    String deviceId,
  ) {
    _deviceSubscription?.cancel();

    final ref = _database.ref('devices/$deviceId');

    _deviceSubscription = ref.onValue.listen(
      (event) {
        if (!mounted) return;

        final snapshot = event.snapshot;

        if (!snapshot.exists) {
          setState(() {
            _deviceData = null;
            _connected = false;
          });

          return;
        }

        final value = snapshot.value;

        if (value is Map) {
          setState(() {
            _deviceData =
                Map<dynamic, dynamic>.from(value);

            _updateConnectionFromLastSeen();
          });
        }
      },
      onError: (error) {
        debugPrint(
          'Device listener error: $error',
        );

        if (!mounted) return;

        setState(() {
          _connected = false;
        });
      },
    );
  }

  // ============================================================
  // CONNECTION STATUS
  // ============================================================

  void _updateConnectionFromLastSeen() {
    final lastSeen =
        _parseTimestamp(_deviceData?['lastSeen']);

    if (lastSeen == null) {
      _connected = false;
      return;
    }

    final difference =
        DateTime.now().difference(lastSeen);

    if (difference.isNegative) {
      _connected = false;
      return;
    }

    _connected =
        difference.inSeconds <=
        deviceOnlineTimeoutSeconds;
  }

  // ============================================================
  // PAIR DEVICE
  // ============================================================

  Future<void> _pairDevice() async {
    final deviceId =
        _deviceIdController.text.trim();

    if (deviceId.isEmpty) {
      _showMessage(
        'Enter a device ID.',
        isError: true,
      );
      return;
    }

    final user = _auth.currentUser;

    if (user == null) {
      _showMessage(
        'Please sign in again.',
        isError: true,
      );
      return;
    }

    try {
      setState(() {
        _saving = true;
      });

      final deviceSnapshot =
          await _database.ref('devices/$deviceId').get();

      if (!deviceSnapshot.exists) {
        if (!mounted) return;

        setState(() {
          _saving = false;
        });

        _showMessage(
          'Device was not found in CyberPulse.',
          isError: true,
        );

        return;
      }

      final userDeviceRef =
          _database.ref(
        'users/${user.uid}/deviceId',
      );

      await userDeviceRef.set(deviceId);

      _deviceId = deviceId;

      await _loadDeviceData(deviceId);

      _listenToDevice(deviceId);

      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _showMessage(
        'CyberPulse device paired successfully.',
      );
    } on FirebaseException catch (e) {
      debugPrint(
        'Pairing Firebase error: '
        '${e.code} - ${e.message}',
      );

      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _showMessage(
        e.message ?? 'Unable to pair device.',
        isError: true,
      );
    } catch (e) {
      debugPrint('Pairing error: $e');

      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _showMessage(
        'Unable to pair device.',
        isError: true,
      );
    }
  }

  // ============================================================
  // UNPAIR DEVICE
  // ============================================================

  Future<void> _unpairDevice() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colors =
            Theme.of(dialogContext).colorScheme;

        return AlertDialog(
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Unpair Device?',
            style: TextStyle(
              color: colors.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'This will remove the device association from your CyberPulse account. It will not erase the device itself.',
            style: TextStyle(
              color: colors.onSurface.withValues(
                alpha: 0.62,
              ),
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: colors.onSurface.withValues(
                    alpha: 0.62,
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: Text(
                'Unpair',
                style: TextStyle(
                  color: _danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    final user = _auth.currentUser;

    if (user == null) return;

    try {
      setState(() {
        _saving = true;
      });

      await _database
          .ref('users/${user.uid}/deviceId')
          .remove();

      await _deviceSubscription?.cancel();

      _deviceSubscription = null;

      if (!mounted) return;

      setState(() {
        _saving = false;
        _deviceId = null;
        _deviceData = null;
        _connected = false;
        _deviceIdController.text = defaultDeviceId;
      });

      _showMessage('Device unpaired.');
    } catch (e) {
      debugPrint('Unpair error: $e');

      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _showMessage(
        'Unable to unpair device.',
        isError: true,
      );
    }
  }

  // ============================================================
  // REFRESH
  // ============================================================

  Future<void> _refresh() async {
    if (_deviceId == null) {
      await _loadDevice();
      return;
    }

    await _loadDeviceData(_deviceId!);

    if (!mounted) return;

    setState(() {});
  }

  // ============================================================
  // PARSE TIMESTAMP
  // ============================================================

  DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;

    if (value is int) {
      return _timestampFromNumber(value);
    }

    if (value is double) {
      return _timestampFromNumber(value.toInt());
    }

    final parsed = int.tryParse(
      value.toString(),
    );

    if (parsed != null) {
      return _timestampFromNumber(parsed);
    }

    return DateTime.tryParse(
      value.toString(),
    );
  }

  DateTime _timestampFromNumber(int value) {
    if (value < 1000000000000) {
      return DateTime.fromMillisecondsSinceEpoch(
        value * 1000,
      );
    }

    return DateTime.fromMillisecondsSinceEpoch(value);
  }

  // ============================================================
  // FORMAT LAST SEEN
  // ============================================================

  String _formatLastSeen(dynamic value) {
    final timestamp = _parseTimestamp(value);

    if (timestamp == null) {
      return 'Not available';
    }

    final difference =
        DateTime.now().difference(timestamp);

    if (difference.isNegative ||
        difference.inSeconds < 10) {
      return 'Just now';
    }

    if (difference.inSeconds < 60) {
      return '${difference.inSeconds}s ago';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    }

    return '${difference.inDays}d ago';
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: isError
                ? Colors.white
                : _text,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? (_isDark
                ? const Color(0xFF7F1D1D)
                : const Color(0xFFD32F2F))
            : _card,
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          if (_isDark) ...[
            Positioned(
              top: -100,
              right: -100,
              child: _glow(
                _secondary.withValues(alpha: 0.12),
                280,
              ),
            ),
            Positioned(
              bottom: -120,
              left: -120,
              child: _glow(
                _accent.withValues(alpha: 0.07),
                300,
              ),
            ),
          ],

          SafeArea(
            child: _loading
                ? Center(
                    child: CircularProgressIndicator(
                      color: _accent,
                    ),
                  )
                : RefreshIndicator(
                    color: _accent,
                    backgroundColor: _card,
                    onRefresh: _refresh,
                    child: CustomScrollView(
                      physics:
                          const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        SliverToBoxAdapter(
                          child: _header(context),
                        ),

                        SliverToBoxAdapter(
                          child: _connectionCard(),
                        ),

                        SliverToBoxAdapter(
                          child: _section(
                            title: 'DEVICE ID',
                            child: Padding(
                              padding:
                                  const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  TextField(
                                    controller:
                                        _deviceIdController,
                                    enabled: !_saving,
                                    style: TextStyle(
                                      color: _text,
                                      fontSize: 13,
                                    ),
                                    decoration:
                                        _inputDecoration(
                                      'esp32_CP_DEVICE',
                                      Icons.memory_outlined,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 50,
                                    child:
                                        ElevatedButton.icon(
                                      onPressed: _saving
                                          ? null
                                          : _pairDevice,
                                      icon: const Icon(
                                        Icons.link,
                                        size: 19,
                                      ),
                                      label: Text(
                                        _saving
                                            ? 'Pairing...'
                                            : _deviceId == null
                                                ? 'Pair Device'
                                                : 'Update Pairing',
                                        style: const TextStyle(
                                          fontWeight:
                                              FontWeight.w800,
                                        ),
                                      ),
                                      style:
                                          ElevatedButton.styleFrom(
                                        backgroundColor:
                                            _accent,
                                        foregroundColor:
                                            _isDark
                                                ? Colors.black
                                                : Colors.white,
                                        disabledBackgroundColor:
                                            _accent.withValues(
                                          alpha: 0.35,
                                        ),
                                        elevation: 0,
                                        shape:
                                            RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        if (_deviceId != null)
                          SliverToBoxAdapter(
                            child: _section(
                              title: 'DEVICE INFORMATION',
                              child: _deviceInformation(),
                            ),
                          ),

                        if (_deviceId != null)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(
                                22,
                                24,
                                22,
                                35,
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: OutlinedButton.icon(
                                  onPressed: _saving
                                      ? null
                                      : _unpairDevice,
                                  icon: const Icon(
                                    Icons.link_off,
                                    size: 19,
                                  ),
                                  label: const Text(
                                    'Unpair Device',
                                    style: TextStyle(
                                      fontWeight:
                                          FontWeight.w700,
                                    ),
                                  ),
                                  style:
                                      OutlinedButton.styleFrom(
                                    foregroundColor: _danger,
                                    side: BorderSide(
                                      color: _danger.withValues(
                                        alpha: 0.30,
                                      ),
                                    ),
                                    shape:
                                        RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(
                                        14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CONNECTION CARD
  // ============================================================

  Widget _connectionCard() {
    final lastSeen =
        _parseTimestamp(_deviceData?['lastSeen']);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        22,
        10,
        22,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: _connected
                ? _onlineColor.withValues(alpha: 0.18)
                : _border,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: _connected
                        ? _onlineColor.withValues(alpha: 0.09)
                        : _field,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _connected
                        ? Icons.wifi_rounded
                        : Icons.wifi_off_rounded,
                    color:
                        _connected ? _onlineColor : _muted,
                    size: 26,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        _deviceId == null
                            ? 'No Device Paired'
                            : _connected
                                ? 'Device Online'
                                : 'Device Offline',
                        style: TextStyle(
                          color: _text,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _deviceId == null
                            ? 'Connect your CyberPulse device to continue.'
                            : _connected
                                ? 'CyberPulse is currently connected to Firebase.'
                                : 'The device is paired but is not currently online.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _deviceId == null
                        ? _muted
                        : _connected
                            ? _onlineColor
                            : _offlineColor,
                    boxShadow: _connected
                        ? [
                            BoxShadow(
                              color: _onlineColor
                                  .withValues(alpha: 0.45),
                              blurRadius: 10,
                            ),
                          ]
                        : null,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: _field,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _miniStatus(
                      'STATUS',
                      _deviceId == null
                          ? 'NOT PAIRED'
                          : _connected
                              ? 'ONLINE'
                              : 'OFFLINE',
                      _deviceId == null
                          ? _muted
                          : _connected
                              ? _onlineColor
                              : _offlineColor,
                    ),
                  ),

                  _statusDivider(),

                  Expanded(
                    child: _miniStatus(
                      'CONNECTION',
                      _deviceData?['connection']
                              ?.toString() ??
                          'Unknown',
                      _text,
                    ),
                  ),

                  _statusDivider(),

                  Expanded(
                    child: _miniStatus(
                      'LAST SEEN',
                      lastSeen == null
                          ? 'N/A'
                          : _formatLastSeen(lastSeen),
                      _text,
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
  // MINI STATUS
  // ============================================================

  Widget _miniStatus(
    String title,
    String value,
    Color valueColor,
  ) {
    return Column(
      children: [
        Text(
          title,
          style: TextStyle(
            color: _muted,
            fontSize: 8,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: valueColor,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _statusDivider() {
    return Container(
      width: 1,
      height: 30,
      color: _dividerColor,
    );
  }

  // ============================================================
  // DEVICE INFORMATION
  // ============================================================

  Widget _deviceInformation() {
    final data = _deviceData ?? {};

    return Column(
      children: [
        _infoTile(
          Icons.memory_outlined,
          'Device ID',
          _deviceId ?? 'Unknown',
        ),
        _divider(),
        _infoTile(
          Icons.battery_std_outlined,
          'Battery',
          data['battery'] != null
              ? '${data['battery']}%'
              : 'Not available',
        ),
        _divider(),
        _infoTile(
          Icons.wifi_outlined,
          'Connection',
          data['connection']?.toString() ??
              'Not available',
        ),
        _divider(),
        _infoTile(
          Icons.system_update_outlined,
          'Firmware',
          data['firmware']?.toString() ??
              data['firmware_version']?.toString() ??
              'Not available',
        ),
        _divider(),
        _infoTile(
          _connected
              ? Icons.cloud_done_outlined
              : Icons.cloud_off_outlined,
          'Device Status',
          _deviceId == null
              ? 'Not paired'
              : _connected
                  ? 'Online'
                  : 'Offline',
        ),
        _divider(),
        _infoTile(
          Icons.access_time_outlined,
          'Last Seen',
          _formatLastSeen(
            data['lastSeen'],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // INFO TILE
  // ============================================================

  Widget _infoTile(
    IconData icon,
    String title,
    String value,
  ) {
    final bool isStatus =
        title == 'Device Status';

    final Color iconColor = isStatus
        ? (_connected
            ? _onlineColor
            : _offlineColor)
        : _accent;

    final Color valueColor = isStatus
        ? (_connected
            ? _onlineColor
            : _offlineColor)
        : _text;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 14,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _field,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 20,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: valueColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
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
  // SECTION
  // ============================================================

  Widget _section({
    required String title,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        22,
        24,
        22,
        0,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              title,
              style: TextStyle(
                color: _muted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 9),
          Container(
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(
                color: _border,
              ),
            ),
            child: child,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INPUT
  // ============================================================

  InputDecoration _inputDecoration(
    String hint,
    IconData icon,
  ) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: _muted,
        fontSize: 13,
      ),
      prefixIcon: Icon(
        icon,
        color: _muted,
        size: 20,
      ),
      filled: true,
      fillColor: _field,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: _border,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: _accent,
        ),
      ),
    );
  }

  // ============================================================
  // DIVIDER
  // ============================================================

  Widget _divider() {
    return Divider(
      height: 1,
      indent: 70,
      endIndent: 15,
      color: _dividerColor,
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        22,
        20,
        22,
        10,
      ),
      child: Row(
        children: [
          _backButton(context),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Device Pairing',
                  style: TextStyle(
                    color: _text,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Connect your CyberPulse device',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: _field,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _border,
              ),
            ),
            child: Icon(
              Icons.link,
              color: _accent,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BACK BUTTON
  // ============================================================

  Widget _backButton(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.pop(context),
      borderRadius: BorderRadius.circular(13),
      child: Container(
        width: 43,
        height: 43,
        decoration: BoxDecoration(
          color: _field,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: _border,
          ),
        ),
        child: Icon(
          Icons.arrow_back_ios_new,
          color: _text,
          size: 17,
        ),
      ),
    );
  }

  // ============================================================
  // GLOW
  // ============================================================

  Widget _glow(
    Color color,
    double size,
  ) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color,
            blurRadius: size * 0.45,
            spreadRadius: size * 0.08,
          ),
        ],
      ),
    );
  }
}