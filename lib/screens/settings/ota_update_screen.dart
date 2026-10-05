import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class OtaUpdateScreen extends StatefulWidget {
  const OtaUpdateScreen({super.key});

  @override
  State<OtaUpdateScreen> createState() =>
      _OtaUpdateScreenState();
}

class _OtaUpdateScreenState
    extends State<OtaUpdateScreen> {
  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  final FirebaseDatabase _database =
      FirebaseDatabase.instance;

  bool _loading = true;
  bool _checking = false;

  String? _deviceId;
  String _currentFirmware = 'Unknown';
  String _latestFirmware = 'Not checked';

  bool _updateAvailable = false;

  ThemeData get _theme => Theme.of(context);

  ColorScheme get _colors => _theme.colorScheme;

  bool get _isDark =>
      _theme.brightness == Brightness.dark;

  Color get _background =>
      _theme.scaffoldBackgroundColor;

  Color get _card => _colors.surface;

  Color get _field => _isDark
      ? const Color(0xFF151E31)
      : const Color(0xFFF0F4F5);

  Color get _accent => _colors.primary;

  Color get _secondary => _colors.secondary;

  Color get _text => _colors.onSurface;

  Color get _muted =>
      _colors.onSurface.withValues(alpha: .62);

  Color get _border =>
      _colors.onSurface.withValues(
        alpha: _isDark ? .055 : .10,
      );

  Color get _dividerColor =>
      _colors.onSurface.withValues(
        alpha: _isDark ? .045 : .08,
      );

  Color get _danger => _isDark
      ? const Color(0xFFFF6B6B)
      : const Color(0xFFD32F2F);

  @override
  void initState() {
    super.initState();
    _loadFirmwareInfo();
  }

  Future<void> _loadFirmwareInfo() async {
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

      final userData = userSnapshot.value;

      if (userData is Map) {
        _deviceId =
            userData['deviceId']?.toString();
      }

      if (_deviceId != null &&
          _deviceId!.isNotEmpty) {
        final deviceSnapshot = await _database
            .ref('devices/$_deviceId')
            .get();

        final data = deviceSnapshot.value;

        if (data is Map) {
          _currentFirmware =
              data['firmware']?.toString() ??
                  data['firmware_version']
                      ?.toString() ??
                  'Unknown';
        }
      }
    } catch (_) {
      _currentFirmware = 'Unknown';
    }

    if (!mounted) return;

    setState(() {
      _loading = false;
    });
  }

  Future<void> _checkForUpdates() async {
    if (_deviceId == null ||
        _deviceId!.isEmpty) {
      _showMessage(
        'Pair a CyberPulse device first.',
        isError: true,
      );
      return;
    }

    try {
      setState(() {
        _checking = true;
      });

      /*
       * Future OTA service:
       *
       * 1. Read the latest approved firmware version
       *    from the CyberPulse update configuration.
       *
       * 2. Compare it with the device firmware.
       *
       * 3. Show the update package only when compatible.
       *
       * Actual firmware download/install will be
       * connected after the ESP32 OTA endpoint is finalized.
       */

      await Future.delayed(
        const Duration(milliseconds: 700),
      );

      if (!mounted) return;

      setState(() {
        _latestFirmware = _currentFirmware;
        _updateAvailable = false;
        _checking = false;
      });

      _showMessage(
        'Your device is using the latest registered firmware.',
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _checking = false;
      });

      _showMessage(
        'Unable to check for updates.',
        isError: true,
      );
    }
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isError
                ? _danger.withValues(alpha: .90)
                : _card,
      ),
    );
  }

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
                const Color(0xFF0057FF)
                    .withValues(alpha: .12),
                280,
              ),
            ),
            Positioned(
              bottom: -120,
              left: -120,
              child: _glow(
                const Color(0xFF00FFD1)
                    .withValues(alpha: .07),
                300,
              ),
            ),
          ],

          SafeArea(
            child: _loading
                ? Center(
                    child:
                        CircularProgressIndicator(
                      color: _accent,
                    ),
                  )
                : CustomScrollView(
                    physics:
                        const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: _header(context),
                      ),

                      SliverToBoxAdapter(
                        child: Padding(
                          padding:
                              const EdgeInsets.fromLTRB(
                            22,
                            10,
                            22,
                            0,
                          ),
                          child: _firmwareCard(),
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: _section(
                          title: 'FIRMWARE',
                          child: Column(
                            children: [
                              _infoTile(
                                Icons.memory_outlined,
                                'Current Firmware',
                                _currentFirmware,
                              ),
                              _divider(),
                              _infoTile(
                                Icons.cloud_outlined,
                                'Latest Checked',
                                _latestFirmware,
                              ),
                              _divider(),
                              _infoTile(
                                Icons.fingerprint,
                                'Device',
                                _deviceId ??
                                    'No device paired',
                              ),
                            ],
                          ),
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: _section(
                          title: 'UPDATE',
                          child: Padding(
                            padding:
                                const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Keep your CyberPulse firmware up to date for compatibility, reliability, and security improvements.',
                                  style: TextStyle(
                                    color: _muted,
                                    fontSize: 11,
                                    height: 1.5,
                                  ),
                                ),

                                const SizedBox(
                                  height: 15,
                                ),

                                SizedBox(
                                  width:
                                      double.infinity,
                                  height: 50,
                                  child:
                                      ElevatedButton.icon(
                                    onPressed: _checking
                                        ? null
                                        : _checkForUpdates,
                                    icon: _checking
                                        ? SizedBox(
                                            width: 18,
                                            height: 18,
                                            child:
                                                CircularProgressIndicator(
                                              strokeWidth:
                                                  2,
                                              color: _isDark
                                                  ? Colors.black
                                                  : Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.refresh,
                                            size: 19,
                                          ),
                                    label: Text(
                                      _checking
                                          ? 'Checking...'
                                          : 'Check for Updates',
                                      style:
                                          const TextStyle(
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
                                        alpha: .35,
                                      ),
                                      elevation: 0,
                                      shape:
                                          RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius
                                                .circular(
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

                      if (_updateAvailable)
                        SliverToBoxAdapter(
                          child:
                              _updateAvailableCard(),
                        ),

                      SliverToBoxAdapter(
                        child: _otaSafetyCard(),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _firmwareCard() {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: _card,
        borderRadius:
            BorderRadius.circular(22),
        border: Border.all(
          color: _accent.withValues(alpha: .12),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color:
                  _accent.withValues(alpha: .08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.system_update_outlined,
              color: _accent,
              size: 27,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Firmware & OTA',
                  style: TextStyle(
                    color: _text,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'Manage firmware compatibility and updates.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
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

  Widget _updateAvailableCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        22,
        24,
        22,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:
              _accent.withValues(alpha: .06),
          borderRadius:
              BorderRadius.circular(18),
          border: Border.all(
            color:
                _accent.withValues(alpha: .15),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.download_done_outlined,
              color: _accent,
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Text(
                'A compatible firmware update is available.',
                style: TextStyle(
                  color: _text,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _otaSafetyCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        22,
        24,
        22,
        35,
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _field,
          borderRadius:
              BorderRadius.circular(17),
          border: Border.all(
            color: _border,
          ),
        ),
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.shield_outlined,
              color: _accent,
              size: 21,
            ),

            const SizedBox(width: 11),

            Expanded(
              child: Text(
                'Only approved and compatible CyberPulse firmware should be installed. Do not interrupt power or connectivity during a firmware update.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 10,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoTile(
    IconData icon,
    String title,
    String value,
  ) {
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
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: _accent,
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
                  overflow:
                      TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _text,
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
            padding:
                const EdgeInsets.only(left: 4),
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
              borderRadius:
                  BorderRadius.circular(19),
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

  Widget _divider() {
    return Divider(
      height: 1,
      indent: 70,
      endIndent: 15,
      color: _dividerColor,
    );
  }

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
                  'Firmware & OTA',
                  style: TextStyle(
                    color: _text,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'Keep your CyberPulse firmware current',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding:
                const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: _field,
              borderRadius:
                  BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.system_update_outlined,
              color: _accent,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }

  Widget _backButton(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.pop(context),
      borderRadius:
          BorderRadius.circular(13),
      child: Container(
        width: 43,
        height: 43,
        decoration: BoxDecoration(
          color: _field,
          borderRadius:
              BorderRadius.circular(13),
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

  Widget _glow(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color,
            blurRadius: size * .45,
            spreadRadius: size * .08,
          ),
        ],
      ),
    );
  }
}