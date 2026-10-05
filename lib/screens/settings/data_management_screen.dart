import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class DataManagementScreen extends StatefulWidget {
  const DataManagementScreen({super.key});

  @override
  State<DataManagementScreen> createState() =>
      _DataManagementScreenState();
}

class _DataManagementScreenState
    extends State<DataManagementScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  bool _saving = false;

  // ============================================================
  // THEME
  // ============================================================

  ThemeData get _theme => Theme.of(context);

  Color get _background => _theme.scaffoldBackgroundColor;

  Color get _card => _theme.colorScheme.surface;

  Color get _accent => _theme.colorScheme.primary;

  Color get _text => _theme.colorScheme.onSurface;

  Color get _muted =>
      _theme.colorScheme.onSurface.withValues(alpha: 0.62);

  bool get _isDark =>
      _theme.brightness == Brightness.dark;

  Color get _field => _isDark
      ? const Color(0xFF151E31)
      : const Color(0xFFF0F4F5);

  Color get _border =>
      _text.withValues(alpha: _isDark ? 0.055 : 0.10);

  Color get _dividerColor =>
      _text.withValues(alpha: _isDark ? 0.045 : 0.08);

  Color get _danger => _isDark
      ? const Color(0xFFFF6B6B)
      : const Color(0xFFD32F2F);

  // ============================================================
  // CONFIRMATION DIALOG
  // ============================================================

  Future<bool> _confirm(
    String title,
    String message,
  ) async {
    final colors = _theme.colorScheme;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: colors.surface,
          title: Text(
            title,
            style: TextStyle(
              color: colors.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            message,
            style: TextStyle(
              color: colors.onSurface.withValues(alpha: 0.62),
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
                  color: colors.onSurface.withValues(alpha: 0.62),
                ),
              ),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: Text(
                'Continue',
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

    return result == true;
  }

  // ============================================================
  // CLEAR ACTIVITY
  // ============================================================

  Future<void> _clearActivity() async {
    final user = _auth.currentUser;

    if (user == null) return;

    final confirmed = await _confirm(
      'Clear Activity?',
      'Saved activity and user-scoped logs will be removed. This action cannot be undone.',
    );

    if (!confirmed) return;

    try {
      setState(() => _saving = true);

      await _database
          .ref('users/${user.uid}/activityLogs')
          .remove();

      if (!mounted) return;

      setState(() => _saving = false);

      _message('Activity data cleared.');
    } catch (_) {
      if (!mounted) return;

      setState(() => _saving = false);

      _message(
        'Unable to clear activity data.',
        error: true,
      );
    }
  }

  // ============================================================
  // CLEAR SAVED SIGNALS
  // ============================================================

  Future<void> _clearSavedSignals() async {
    final user = _auth.currentUser;

    if (user == null) return;

    final confirmed = await _confirm(
      'Clear Saved Signals?',
      'All user-scoped saved signal records will be removed.',
    );

    if (!confirmed) return;

    try {
      setState(() => _saving = true);

      await _database
          .ref('users/${user.uid}/signals')
          .remove();

      if (!mounted) return;

      setState(() => _saving = false);

      _message('Saved signal data cleared.');
    } catch (_) {
      if (!mounted) return;

      setState(() => _saving = false);

      _message(
        'Unable to clear saved signals.',
        error: true,
      );
    }
  }

  // ============================================================
  // SNACKBAR
  // ============================================================

  void _message(
    String text, {
    bool error = false,
  }) {
    final colors = _theme.colorScheme;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          text,
          style: TextStyle(
            color: error
                ? Colors.white
                : colors.onSurface,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error
            ? (_isDark
                ? const Color(0xFF7F1D1D)
                : const Color(0xFFD32F2F))
            : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        showCloseIcon: true,
        closeIconColor: error
            ? Colors.white
            : colors.onSurface,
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
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Data Management',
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
            'SAVED DATA',
            [
              _action(
                Icons.history_outlined,
                'Clear Activity Logs',
                'Remove saved activity history from your account.',
                _clearActivity,
              ),
              _divider(),
              _action(
                Icons.waves_outlined,
                'Clear Saved Signals',
                'Remove saved signal records from your account.',
                _clearSavedSignals,
              ),
            ],
          ),

          const SizedBox(height: 22),

          // INFORMATION CARD
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _field,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: _border,
              ),
            ),
            child: Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  color: _accent,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    'Data deletion here affects your user-scoped CyberPulse data. It does not delete the physical device or Firebase Authentication account.',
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

          const SizedBox(height: 22),

          // DELETE ACCOUNT
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _saving
                  ? null
                  : () {
                      _message(
                        'Account deletion should be implemented through a re-authenticated account-deletion flow.',
                      );
                    },
              icon: const Icon(
                Icons.delete_forever_outlined,
              ),
              label: const Text(
                'Delete Account',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _danger,
                side: BorderSide(
                  color: _danger.withValues(alpha: 0.30),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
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
          color: _accent.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.storage_outlined,
            color: _accent,
            size: 30,
          ),
          const SizedBox(height: 13),
          Text(
            'Manage Your Data',
            style: TextStyle(
              color: _text,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Review and remove saved CyberPulse information associated with your account.',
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

  // ============================================================
  // SECTION
  // ============================================================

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
  // ACTION TILE
  // ============================================================

  Widget _action(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 5,
      ),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _field,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          color: _accent,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: _text,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          subtitle,
          style: TextStyle(
            color: _muted,
            fontSize: 10,
          ),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: _muted,
      ),
      onTap: _saving ? null : onTap,
    );
  }

  // ============================================================
  // DIVIDER
  // ============================================================

  Widget _divider() {
    return Divider(
      height: 1,
      indent: 70,
      color: _dividerColor,
    );
  }
}