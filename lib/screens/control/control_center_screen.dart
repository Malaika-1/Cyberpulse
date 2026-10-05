import 'package:flutter/material.dart';

import 'rfid_nfc_control_screen.dart';
import 'ir_control_screen.dart';

class ControlCenterScreen extends StatelessWidget {
  final bool isStudentResearcher;

  const ControlCenterScreen({
    super.key,
    required this.isStudentResearcher,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final background = theme.scaffoldBackgroundColor;
    final card = colors.surface;
    final text = colors.onSurface;

    final muted = colors.onSurface.withValues(alpha: 0.62);

    final border = colors.onSurface.withValues(
      alpha: isDark ? 0.055 : 0.10,
    );

    final accent = colors.primary;
    final secondary = colors.secondary;

    final field = isDark
        ? const Color(0xFF151E31)
        : const Color(0xFFF0F4F5);

    final iconColor = isDark
        ? const Color(0xFF6F9BFF)
        : colors.primary;

    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        automaticallyImplyLeading: true,
        backgroundColor: background,
        elevation: 0,
        title: Text(
          'Control Center',
          style: TextStyle(
            color: text,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20,
          10,
          20,
          30,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AUTHORIZED DEVICE CONTROL',
              style: TextStyle(
                color: accent,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),

            const SizedBox(height: 7),

            Text(
              'Control Center',
              style: TextStyle(
                color: text,
                fontSize: 27,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 7),

            Text(
              'Manage authorized devices and safe demonstration features.',
              style: TextStyle(
                color: muted,
                fontSize: 11,
              ),
            ),

            const SizedBox(height: 25),

            // --------------------------------------------------
            // IR REMOTE
            // --------------------------------------------------
            _control(
              context,
              Icons.settings_remote_rounded,
              'IR Remote',
              'Use saved controls for authorized devices.',
              card,
              text,
              muted,
              border,
              secondary,
              field,
              iconColor,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => IrControlScreen(
                      isStudentResearcher:
                          isStudentResearcher,
                    ),
                  ),
                );
              },
            ),

            // --------------------------------------------------
            // RF CONTROL
            // --------------------------------------------------
            _control(
              context,
              Icons.cell_tower_rounded,
              'RF Control',
              'Control supported authorized devices.',
              card,
              text,
              muted,
              border,
              secondary,
              field,
              iconColor,
            ),

            // --------------------------------------------------
            // RFID / NFC CONTROL
            // --------------------------------------------------
            _control(
              context,
              Icons.contactless_rounded,
              'RFID/NFC Control',
              'Manage authorized RFID/NFC actions.',
              card,
              text,
              muted,
              border,
              secondary,
              field,
              iconColor,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RfidNfcControlScreen(
                      isStudentResearcher:
                          isStudentResearcher,
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            _safetyNotice(
              card: field,
              text: text,
              muted: muted,
              accent: accent,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CONTROL CARD
  // ============================================================

  Widget _control(
    BuildContext context,
    IconData icon,
    String title,
    String description,
    Color card,
    Color text,
    Color muted,
    Color border,
    Color secondary,
    Color field,
    Color iconColor, {
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),

      child: Material(
        color: Colors.transparent,

        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),

          child: Container(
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
                  width: 45,
                  height: 45,

                  decoration: BoxDecoration(
                    color: secondary.withValues(
                      alpha: 0.08,
                    ),
                    borderRadius:
                        BorderRadius.circular(13),
                  ),

                  child: Icon(
                    icon,
                    color: iconColor,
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
                          color: text,
                          fontSize: 13,
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        description,
                        style: TextStyle(
                          color: muted,
                          fontSize: 10,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                Icon(
                  Icons.chevron_right_rounded,
                  color: muted.withValues(
                    alpha: 0.7,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SAFETY NOTICE
  // ============================================================

  Widget _safetyNotice({
    required Color card,
    required Color text,
    required Color muted,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),

      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: accent.withValues(alpha: 0.08),
        ),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.shield_outlined,
            color: muted,
            size: 19,
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Text(
              'Control features are intended for devices you own or are explicitly authorized to operate.',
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