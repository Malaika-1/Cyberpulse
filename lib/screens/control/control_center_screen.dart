
import 'package:flutter/material.dart';

import 'rfid_nfc_control_screen.dart';
import 'ir_control_screen.dart';
import 'rf_control_screen.dart';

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
    final border = colors.onSurface.withValues(
      alpha: isDark ? .055 : .10,
    );

    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        automaticallyImplyLeading: true,
        backgroundColor: background,
        elevation: 0,
        title: Text(
          'Control Center',
          style: TextStyle(
            color: colors.onSurface,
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
                color: colors.primary,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              'Control Center',
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 27,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 7),

            Text(
              isStudentResearcher
                  ? 'Manage and test saved wireless device controls.'
                  : 'Access your saved device controls.',
              style: TextStyle(
                color: colors.onSurface.withValues(alpha: .62),
                fontSize: 11,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 23),

            // ==================================================
            // INFRARED CONTROL
            // ==================================================

            _module(
              context,
              Icons.settings_remote_rounded,
              'IR Remote',
              'Use saved infrared controls for authorized devices.',
              border,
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

            // ==================================================
            // RF CONTROL
            // ==================================================

            _module(
              context,
              Icons.cell_tower_rounded,
              'RF Control',
              'Replay saved Sub-GHz signals for authorized devices.',
              border,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RfControlScreen(
                      isStudentResearcher:
                          isStudentResearcher,
                    ),
                  ),
                );
              },
            ),

            // ==================================================
            // RFID / NFC CONTROL
            // ==================================================

            _module(
              context,
              Icons.contactless_rounded,
              'RFID / NFC Control',
              'Manage supported RFID and NFC actions.',
              border,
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

            const SizedBox(height: 15),

            // ==================================================
            // SAFETY NOTICE
            // ==================================================

            _safetyNotice(context),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MODULE CARD - SAME DESIGN AS MONITOR
  // ============================================================

  Widget _module(
    BuildContext context,
    IconData icon,
    String title,
    String description,
    Color border, {
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              border: Border.all(
                color: border,
              ),
            ),
            child: Row(
              children: [
                // ------------------------------------------
                // ICON
                // ------------------------------------------

                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(
                      alpha: .06,
                    ),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    icon,
                    color: colors.primary,
                  ),
                ),

                const SizedBox(width: 13),

                // ------------------------------------------
                // TITLE AND DESCRIPTION
                // ------------------------------------------

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        description,
                        style: TextStyle(
                          color: colors.onSurface.withValues(
                            alpha: .62,
                          ),
                          fontSize: 10,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                // ------------------------------------------
                // ARROW
                // ------------------------------------------

                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.onSurface.withValues(
                    alpha: .38,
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

  Widget _safetyNotice(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF151E31)
            : const Color(0xFFF0F4F5),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: colors.primary.withValues(alpha: .08),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            color: colors.primary,
            size: 19,
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Text(
              'Control features are intended for devices you own or are explicitly authorized to operate.',
              style: TextStyle(
                color: colors.onSurface.withValues(alpha: .62),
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
