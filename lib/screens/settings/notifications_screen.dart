import 'package:flutter/material.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState
    extends State<NotificationsScreen> {
  bool _deviceStatus = true;
  bool _lowBattery = true;
  bool _securityAlerts = true;
  bool _experimentAlerts = true;

  ThemeData get _theme => Theme.of(context);

  ColorScheme get _colors => _theme.colorScheme;

  Color get _background =>
      _theme.scaffoldBackgroundColor;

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

          _section(
            'ALERTS',
            [
              _switch(
                Icons.devices_outlined,
                'Device Status',
                'Receive important device connection updates.',
                _deviceStatus,
                (v) => setState(
                  () => _deviceStatus = v,
                ),
              ),

              _divider(),

              _switch(
                Icons.battery_alert_outlined,
                'Low Battery',
                'Notify when the paired device battery is low.',
                _lowBattery,
                (v) => setState(
                  () => _lowBattery = v,
                ),
              ),

              _divider(),

              _switch(
                Icons.security_outlined,
                'Security Alerts',
                'Receive important security-related notifications.',
                _securityAlerts,
                (v) => setState(
                  () => _securityAlerts = v,
                ),
              ),

              _divider(),

              _switch(
                Icons.science_outlined,
                'Experiment Alerts',
                'Receive research experiment notifications.',
                _experimentAlerts,
                (v) => setState(
                  () => _experimentAlerts = v,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius:
            BorderRadius.circular(22),
        border: Border.all(
          color: _accent.withValues(alpha: .12),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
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

  Widget _section(
    String title,
    List<Widget> children,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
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
            borderRadius:
                BorderRadius.circular(19),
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
      onChanged: onChanged,
    );
  }

  Widget _divider() {
    return Divider(
      height: 1,
      indent: 65,
      color: _dividerColor,
    );
  }
}