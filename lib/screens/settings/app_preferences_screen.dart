import 'package:flutter/material.dart';

import '../../services/app_preferences_service.dart';
import '../../services/haptic_service.dart';

class AppPreferencesScreen extends StatefulWidget {
  const AppPreferencesScreen({super.key});

  @override
  State<AppPreferencesScreen> createState() =>
      _AppPreferencesScreenState();
}

class _AppPreferencesScreenState
    extends State<AppPreferencesScreen> {
  final preferences = AppPreferencesService.instance;
  final haptic = HapticService.instance;

  @override
  void initState() {
    super.initState();
    preferences.addListener(_onPreferencesChanged);
  }

  @override
  void dispose() {
    preferences.removeListener(_onPreferencesChanged);
    super.dispose();
  }

  void _onPreferencesChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _changeDarkMode(bool value) async {
    await preferences.setDarkMode(value);
    await haptic.selectionClick();
  }

  Future<void> _changeHapticFeedback(bool value) async {
    await preferences.setHapticFeedback(value);

    if (value) {
      await haptic.mediumImpact();
    }
  }

  Future<void> _changeCompactMode(bool value) async {
    await preferences.setCompactMode(value);
    await haptic.selectionClick();
  }

  Future<void> _resetPreferences() async {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Reset Preferences'),
          content: const Text(
            'This will restore all app preferences to their default values.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await preferences.resetToDefaults();
      await haptic.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final bool isDark =
        theme.brightness == Brightness.dark;

    final background = theme.scaffoldBackgroundColor;
    final card = colors.surface;
    final text = colors.onSurface;
    final muted = colors.onSurface.withValues(alpha: 0.62);
    final accent = colors.primary;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        title: const Text(
          'App Preferences',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // HEADER
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: isDark
                      ? const [
                          Color.fromARGB(255, 47, 117, 106),
                          Color.fromARGB(255, 17, 70, 65),
                        ]
                      : [
                          accent,
                          colors.secondary,
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      isDark
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Customize CyberPulse',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Control appearance and interaction settings.',
                          style: TextStyle(
                            color: Colors.white
                                .withValues(alpha: 0.82),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // APPEARANCE
            _sectionTitle(
              context,
              'Appearance',
              Icons.palette_outlined,
            ),

            const SizedBox(height: 10),

            _settingCard(
              context,
              card: card,
              icon: isDark
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_rounded,
              iconColor: accent,
              title: 'Dark Mode',
              subtitle: isDark
                  ? 'Dark theme is currently enabled'
                  : 'Light theme is currently enabled',
              trailing: Switch.adaptive(
                value: preferences.darkMode,
                activeColor: accent,
                onChanged: _changeDarkMode,
              ),
            ),

            const SizedBox(height: 12),

            _settingCard(
              context,
              card: card,
              icon: Icons.view_compact_outlined,
              iconColor: accent,
              title: 'Compact Mode',
              subtitle: preferences.compactMode
                  ? 'Use smaller spacing and compact layouts'
                  : 'Use standard spacing and layouts',
              trailing: Switch.adaptive(
                value: preferences.compactMode,
                activeColor: accent,
                onChanged: _changeCompactMode,
              ),
            ),

            const SizedBox(height: 22),

            // INTERACTION
            _sectionTitle(
              context,
              'Interaction',
              Icons.touch_app_outlined,
            ),

            const SizedBox(height: 10),

            _settingCard(
              context,
              card: card,
              icon: Icons.vibration_rounded,
              iconColor: accent,
              title: 'Haptic Feedback',
              subtitle: preferences.hapticFeedback
                  ? 'Touch feedback is enabled'
                  : 'Touch feedback is disabled',
              trailing: Switch.adaptive(
                value: preferences.hapticFeedback,
                activeColor: accent,
                onChanged: _changeHapticFeedback,
              ),
            ),

            const SizedBox(height: 22),

            // CURRENT SETTINGS
            _sectionTitle(
              context,
              'Current Settings',
              Icons.tune_rounded,
            ),

            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: colors.onSurface.withValues(
                    alpha: isDark ? 0.08 : 0.10,
                  ),
                ),
              ),
              child: Column(
                children: [
                  _infoRow(
                    context,
                    icon: isDark
                        ? Icons.dark_mode_outlined
                        : Icons.light_mode_outlined,
                    title: 'Theme',
                    value: isDark ? 'Dark' : 'Light',
                  ),
                  const SizedBox(height: 14),
                  _divider(context),
                  const SizedBox(height: 14),
                  _infoRow(
                    context,
                    icon: Icons.vibration_outlined,
                    title: 'Haptic Feedback',
                    value: preferences.hapticFeedback
                        ? 'Enabled'
                        : 'Disabled',
                  ),
                  const SizedBox(height: 14),
                  _divider(context),
                  const SizedBox(height: 14),
                  _infoRow(
                    context,
                    icon: Icons.view_compact_outlined,
                    title: 'Compact Mode',
                    value: preferences.compactMode
                        ? 'Enabled'
                        : 'Disabled',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // RESET
            OutlinedButton.icon(
              onPressed: _resetPreferences,
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('Reset to Defaults'),
              style: OutlinedButton.styleFrom(
                foregroundColor: text,
                side: BorderSide(
                  color: colors.onSurface.withValues(alpha: 0.18),
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),

            const SizedBox(height: 12),

            Text(
              'Default settings: Dark Mode ON • Haptic Feedback ON • Compact Mode OFF',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(
    BuildContext context,
    String title,
    IconData icon,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(
          icon,
          size: 19,
          color: colors.primary,
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _settingCard(
    BuildContext context, {
    required Color card,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.onSurface.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 22,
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
                    color: colors.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: colors.onSurface.withValues(
                      alpha: 0.60,
                    ),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }

  Widget _infoRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(
          icon,
          color: colors.primary,
          size: 21,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: colors.onSurface.withValues(alpha: 0.60),
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _divider(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Divider(
      height: 1,
      color: colors.onSurface.withValues(alpha: 0.08),
    );
  }
}