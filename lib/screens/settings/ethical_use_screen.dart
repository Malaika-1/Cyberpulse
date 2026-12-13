import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class EthicalUseScreen extends StatefulWidget {
  const EthicalUseScreen({super.key});

  @override
  State<EthicalUseScreen> createState() => _EthicalUseScreenState();
}

class _EthicalUseScreenState extends State<EthicalUseScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database =
      FirebaseDatabase.instance;

  bool _loading = true;
  bool _saving = false;
  bool _accepted = false;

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
    _loadConsent();
  }

  Future<void> _loadConsent() async {
    try {
      final user = _auth.currentUser;

      if (user != null) {
        final snapshot = await _database
            .ref('users/${user.uid}/ethicalUse')
            .get();

        final value = snapshot.value;

        if (value is Map) {
          _accepted = value['accepted'] == true;
        }
      }
    } catch (_) {}

    if (!mounted) return;

    setState(() {
      _loading = false;
    });
  }

  Future<void> _saveConsent(bool value) async {
    final user = _auth.currentUser;

    if (user == null) return;

    try {
      setState(() {
        _saving = true;
        _accepted = value;
      });

      await _database
          .ref('users/${user.uid}/ethicalUse')
          .set({
        'accepted': value,
        'updatedAt': ServerValue.timestamp,
      });

      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _message(
        value
            ? 'Ethical-use commitment saved.'
            : 'Ethical-use commitment disabled.',
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _accepted = !value;
      });

      _message(
        'Unable to update ethical-use settings.',
        error: true,
      );
    }
  }

  void _message(
    String text, {
    bool error = false,
  }) {
    final bgColor = error ? _danger : _colors.inverseSurface;
    final fgColor = error ? Colors.white : _colors.onInverseSurface;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            text,
            style: TextStyle(
              color: fgColor,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: bgColor,
        ),
      );
  }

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
          'Ethical Use',
          style: TextStyle(
            color: _text,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(
                color: _accent,
              ),
            )
          : ListView(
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
                  'CYBERPULSE PRINCIPLES',
                  Column(
                    children: [
                      _principle(
                        Icons.school_outlined,
                        'Learn responsibly',
                        'Use CyberPulse to understand wireless technologies and cybersecurity concepts.',
                      ),
                      _divider(),
                      _principle(
                        Icons.verified_user_outlined,
                        'Use authorized devices',
                        'Only interact with devices, signals, and systems you own or have explicit permission to test.',
                      ),
                      _divider(),
                      _principle(
                        Icons.lock_outline,
                        'Respect privacy',
                        'Do not collect, store, or share information belonging to other people without authorization.',
                      ),
                      _divider(),
                      _principle(
                        Icons.warning_amber_outlined,
                        'Avoid harmful activity',
                        'Do not use CyberPulse for unauthorized access, disruption, credential theft, or malicious activity.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                _agreementCard(),
              ],
            ),
    );
  }

  Widget _agreementCard() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 16,
      ),
      decoration: BoxDecoration(
        color: _field,
        borderRadius:
            BorderRadius.circular(18),
        border: Border.all(
          color: _accent.withValues(alpha: .16),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.shield_outlined,
            color: _accent,
            size: 24,
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Text(
              'I understand and agree to use CyberPulse only for educational, authorized, and responsible purposes.',
              style: TextStyle(
                color: _text,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 1.45,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Switch(
            value: _accepted,
            onChanged:
                _saving ? null : _saveConsent,
            activeThumbColor: _accent,
            activeTrackColor:
                _accent.withValues(alpha: .28),
            inactiveThumbColor: _muted,
            inactiveTrackColor:
                _card.withValues(alpha: .70),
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
            Icons.security,
            color: _accent,
            size: 30,
          ),

          const SizedBox(height: 13),

          Text(
            'Responsible Wireless Research',
            style: TextStyle(
              color: _text,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'CyberPulse is designed to make wireless signal learning practical while keeping responsible and authorized use at the center of the experience.',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _principle(
    IconData icon,
    String title,
    String description,
  ) {
    return Padding(
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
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

                const SizedBox(height: 5),

                Text(
                  description,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(
    String title,
    Widget child,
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
          child: child,
        ),
      ],
    );
  }

  Widget _divider() {
    return Divider(
      height: 1,
      indent: 70,
      color: _dividerColor,
    );
  }
}