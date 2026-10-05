import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class DeviceSettingsScreen extends StatefulWidget {
  const DeviceSettingsScreen({super.key});

  @override
  State<DeviceSettingsScreen> createState() =>
      _DeviceSettingsScreenState();
}

class _DeviceSettingsScreenState
    extends State<DeviceSettingsScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database =
      FirebaseDatabase.instance;

  final TextEditingController _nameController =
      TextEditingController();

  String? _deviceId;

  bool _loading = true;
  bool _saving = false;

  bool _autoReconnect = true;
  bool _saveActivity = true;
  bool _lowBatteryAlerts = true;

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
    _loadSettings();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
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
        final settingsSnapshot = await _database
            .ref(
              'users/${user.uid}/deviceSettings/$_deviceId',
            )
            .get();

        final settings =
            settingsSnapshot.value;

        if (settings is Map) {
          _nameController.text =
              settings['name']?.toString() ??
                  'CyberPulse Device';

          _autoReconnect =
              settings['autoReconnect'] != false;

          _saveActivity =
              settings['saveActivity'] != false;

          _lowBatteryAlerts =
              settings['lowBatteryAlerts'] != false;
        } else {
          _nameController.text =
              'CyberPulse Device';
        }
      } else {
        _nameController.text =
            'CyberPulse Device';
      }
    } catch (_) {
      _nameController.text =
          'CyberPulse Device';
    }

    if (!mounted) return;

    setState(() {
      _loading = false;
    });
  }

  Future<void> _saveSettings() async {
    final user = _auth.currentUser;

    if (user == null ||
        _deviceId == null ||
        _deviceId!.isEmpty) {
      _showMessage(
        'Pair a device before changing device settings.',
        isError: true,
      );
      return;
    }

    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _showMessage(
        'Enter a device name.',
        isError: true,
      );
      return;
    }

    try {
      setState(() {
        _saving = true;
      });

      await _database
          .ref(
            'users/${user.uid}/deviceSettings/$_deviceId',
          )
          .set({
        'name': name,
        'autoReconnect': _autoReconnect,
        'saveActivity': _saveActivity,
        'lowBatteryAlerts': _lowBatteryAlerts,
        'updatedAt': ServerValue.timestamp,
      });

      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _showMessage(
        'Device settings saved.',
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _showMessage(
        'Unable to save device settings.',
        isError: true,
      );
    }
  }

  Future<void> _resetSettings() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dialogTheme = Theme.of(dialogContext);
        final dialogColors =
            dialogTheme.colorScheme;

        final dialogIsDark =
            dialogTheme.brightness ==
                Brightness.dark;

        final dialogField = dialogIsDark
            ? const Color(0xFF151E31)
            : const Color(0xFFF0F4F5);

        return AlertDialog(
          backgroundColor: dialogColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Reset Settings?',
            style: TextStyle(
              color: dialogColors.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'This will reset your CyberPulse app-side device preferences to their defaults.',
            style: TextStyle(
              color: dialogColors.onSurface
                  .withValues(alpha: .62),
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
                  color: dialogColors.onSurface
                      .withValues(alpha: .62),
                ),
              ),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: Text(
                'Reset',
                style: TextStyle(
                  color: dialogIsDark
                      ? const Color(0xFFFF6B6B)
                      : const Color(0xFFD32F2F),
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() {
      _nameController.text =
          'CyberPulse Device';
      _autoReconnect = true;
      _saveActivity = true;
      _lowBatteryAlerts = true;
    });

    await _saveSettings();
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
            isError ? _danger.withValues(alpha: .90) : _card,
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
                    child: CircularProgressIndicator(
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
                        child: _section(
                          title: 'DEVICE IDENTITY',
                          child: _identitySection(),
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: _section(
                          title: 'CONNECTION',
                          child: Column(
                            children: [
                              _switchTile(
                                icon:
                                    Icons.sync_outlined,
                                title:
                                    'Automatic Reconnect',
                                subtitle:
                                    'Reconnect when the device becomes available.',
                                value:
                                    _autoReconnect,
                                onChanged: (value) {
                                  setState(() {
                                    _autoReconnect =
                                        value;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: _section(
                          title: 'ACTIVITY',
                          child: Column(
                            children: [
                              _switchTile(
                                icon:
                                    Icons.history_outlined,
                                title:
                                    'Save Activity',
                                subtitle:
                                    'Keep device activity available in your logs.',
                                value:
                                    _saveActivity,
                                onChanged: (value) {
                                  setState(() {
                                    _saveActivity =
                                        value;
                                  });
                                },
                              ),

                              _divider(),

                              _switchTile(
                                icon:
                                    Icons.battery_alert_outlined,
                                title:
                                    'Low Battery Alerts',
                                subtitle:
                                    'Notify you when the device battery is low.',
                                value:
                                    _lowBatteryAlerts,
                                onChanged: (value) {
                                  setState(() {
                                    _lowBatteryAlerts =
                                        value;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: Padding(
                          padding:
                              const EdgeInsets.fromLTRB(
                            22,
                            25,
                            22,
                            12,
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            height: 51,
                            child: ElevatedButton(
                              onPressed: _saving
                                  ? null
                                  : _saveSettings,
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
                                      BorderRadius.circular(
                                    15,
                                  ),
                                ),
                              ),
                              child: _saving
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child:
                                          CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: _isDark
                                            ? Colors.black
                                            : Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Save Settings',
                                      style: TextStyle(
                                        fontWeight:
                                            FontWeight.w800,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: Padding(
                          padding:
                              const EdgeInsets.fromLTRB(
                            22,
                            4,
                            22,
                            35,
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            height: 49,
                            child: OutlinedButton(
                              onPressed:
                                  _saving
                                      ? null
                                      : _resetSettings,
                              style:
                                  OutlinedButton.styleFrom(
                                foregroundColor:
                                    _danger,
                                side: BorderSide(
                                  color: _danger
                                      .withValues(
                                    alpha: .30,
                                  ),
                                ),
                                shape:
                                    RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(
                                    15,
                                  ),
                                ),
                              ),
                              child: const Text(
                                'Reset Device Preferences',
                                style: TextStyle(
                                  fontWeight:
                                      FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _identitySection() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _nameController,
            style: TextStyle(
              color: _text,
              fontSize: 13,
            ),
            decoration: _inputDecoration(
              'CyberPulse Device',
              Icons.label_outline,
            ),
          ),

          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: _field,
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.fingerprint,
                  color: _muted,
                  size: 18,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    _deviceId ??
                        'No device paired',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 13,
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
                    color: _text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  subtitle,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: _accent,
            activeTrackColor:
                _accent.withValues(alpha: .25),
            inactiveThumbColor: _muted,
            inactiveTrackColor: _field,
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
        borderRadius:
            BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(14),
        borderSide: BorderSide(
          color: _border,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(14),
        borderSide: BorderSide(
          color: _accent,
        ),
      ),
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
                  'Device Settings',
                  style: TextStyle(
                    color: _text,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'Configure your CyberPulse device',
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
              Icons.settings_input_component_outlined,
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