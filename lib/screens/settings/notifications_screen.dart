
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState
    extends State<NotificationsScreen> {

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  bool _deviceStatus = true;
  bool _lowBattery = true;
  bool _securityAlerts = true;
  bool _experimentAlerts = true;

  bool _loadingSettings = true;

  // ============================================================
  // THEME
  // ============================================================

  ThemeData get _theme => Theme.of(context);

  ColorScheme get _colors => _theme.colorScheme;

  Color get _background => _theme.scaffoldBackgroundColor;

  Color get _card => _colors.surface;

  Color get _field =>
      _theme.brightness == Brightness.dark
          ? const Color(0xFF151E31)
          : const Color(0xFFF0F4F5);

  Color get _accent => _colors.primary;

  Color get _text => _colors.onSurface;

  Color get _muted =>
      _colors.onSurface.withValues(alpha: .62);

  Color get _border =>
      _colors.onSurface.withValues(
        alpha: _theme.brightness == Brightness.dark
            ? .055
            : .10,
      );

  Color get _dividerColor =>
      _colors.onSurface.withValues(
        alpha: _theme.brightness == Brightness.dark
            ? .045
            : .08,
      );

  // ============================================================
  // FIREBASE REFERENCE
  // ============================================================

  DatabaseReference get _settingsRef {
    final uid = _auth.currentUser!.uid;

    return _database
        .ref('users/$uid/notificationSettings');
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  // ============================================================
  // LOAD SETTINGS
  // ============================================================

  Future<void> _loadSettings() async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        if (mounted) {
          setState(() {
            _loadingSettings = false;
          });
        }
        return;
      }

      final snapshot = await _settingsRef.get();

      if (!mounted) return;

      if (snapshot.value is Map) {
        final data = Map<dynamic, dynamic>.from(
          snapshot.value as Map,
        );

        setState(() {
          _deviceStatus =
              _readBool(data['deviceStatus'], true);

          _lowBattery =
              _readBool(data['lowBattery'], true);

          _securityAlerts =
              _readBool(data['securityAlerts'], true);

          _experimentAlerts =
              _readBool(data['experimentAlerts'], true);

          _loadingSettings = false;
        });
      } else {
        setState(() {
          _loadingSettings = false;
        });

        // Save default preferences for a new user.
        await _settingsRef.set({
          'deviceStatus': true,
          'lowBattery': true,
          'securityAlerts': true,
          'experimentAlerts': true,
        });
      }
    } catch (error) {
      debugPrint('Notification settings load error: $error');

      if (!mounted) return;

      setState(() {
        _loadingSettings = false;
      });

      _showMessage('Unable to load notification settings.');
    }
  }

  bool _readBool(dynamic value, bool defaultValue) {
    if (value is bool) return value;

    if (value is String) {
      return value.toLowerCase() == 'true';
    }

    return defaultValue;
  }

  // ============================================================
  // UPDATE AND SAVE SETTINGS
  // ============================================================

  Future<void> _saveSetting(
    String key,
    bool value,
  ) async {

    if (_auth.currentUser == null) {
      _showMessage('Please log in first.');
      return;
    }

    bool previousValue;

    switch (key) {
      case 'deviceStatus':
        previousValue = _deviceStatus;
        setState(() => _deviceStatus = value);
        break;

      case 'lowBattery':
        previousValue = _lowBattery;
        setState(() => _lowBattery = value);
        break;

      case 'securityAlerts':
        previousValue = _securityAlerts;
        setState(() => _securityAlerts = value);
        break;

      case 'experimentAlerts':
        previousValue = _experimentAlerts;
        setState(() => _experimentAlerts = value);
        break;

      default:
        return;
    }

    try {
      await _settingsRef.child(key).set(value);

      if (!mounted) return;

      _showMessage(
        '$key ${value ? 'enabled' : 'disabled'}.',
      );

    } catch (error) {
      debugPrint('Notification setting save error: $error');

      if (!mounted) return;

      // Restore previous value if Firebase save fails.
      setState(() {
        switch (key) {
          case 'deviceStatus':
            _deviceStatus = previousValue;
            break;

          case 'lowBattery':
            _lowBattery = previousValue;
            break;

          case 'securityAlerts':
            _securityAlerts = previousValue;
            break;

          case 'experimentAlerts':
            _experimentAlerts = previousValue;
            break;
        }
      });

      _showMessage('Could not save setting. Please try again.');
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
          duration: const Duration(seconds: 2),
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

      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _text,
        elevation: 0,

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),

        title: Text(
          'Notifications',
          style: TextStyle(
            color: _text,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          22,
          10,
          22,
          35,
        ),

        children: [
          _hero(),

          const SizedBox(height: 22),

          if (_loadingSettings)
            Padding(
              padding: const EdgeInsets.all(35),
              child: Center(
                child: CircularProgressIndicator(
                  color: _accent,
                ),
              ),
            )
          else
            _section(
              'ALERTS',
              [
                _switch(
                  Icons.devices_outlined,
                  'Device Status',
                  'Receive important device connection updates.',
                  _deviceStatus,
                  (v) => _saveSetting('deviceStatus', v),
                ),

                _divider(),

                _switch(
                  Icons.battery_alert_outlined,
                  'Low Battery',
                  'Notify when the paired device battery is low.',
                  _lowBattery,
                  (v) => _saveSetting('lowBattery', v),
                ),

                _divider(),

                _switch(
                  Icons.security_outlined,
                  'Security Alerts',
                  'Receive important security-related notifications.',
                  _securityAlerts,
                  (v) => _saveSetting('securityAlerts', v),
                ),

                _divider(),

                _switch(
                  Icons.science_outlined,
                  'Experiment Alerts',
                  'Receive research experiment notifications.',
                  _experimentAlerts,
                  (v) => _saveSetting('experimentAlerts', v),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ============================================================
  // HERO
  // ============================================================

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(22),

        border: Border.all(
          color: _accent.withValues(alpha: .12),
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.notifications_none_outlined,
            color: _accent,
            size: 30,
          ),

          const SizedBox(height: 13),

          Text(
            'Notification Preferences',
            style: TextStyle(
              color: _text,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Choose which CyberPulse events should notify you.',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECTION
  // ============================================================

  Widget _section(
    String title,
    List<Widget> children,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: _muted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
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

          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // SWITCH
  // ============================================================

  Widget _switch(
    IconData icon,
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return SwitchListTile(
      activeThumbColor: _accent,

      activeTrackColor:
          _accent.withValues(alpha: .25),

      inactiveThumbColor: _muted,

      inactiveTrackColor: _field,

      secondary: Icon(
        icon,
        color: _accent,
      ),

      title: Text(
        title,
        style: TextStyle(
          color: _text,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),

      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: _muted,
          fontSize: 10,
        ),
      ),

      value: value,
      onChanged: _loadingSettings ? null : onChanged,
    );
  }

  // ============================================================
  // DIVIDER
  // ============================================================

  Widget _divider() {
    return Divider(
      height: 1,
      indent: 65,
      color: _dividerColor,
    );
  }
}
